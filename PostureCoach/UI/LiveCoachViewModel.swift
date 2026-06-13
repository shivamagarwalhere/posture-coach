import Combine
import Foundation

@MainActor
final class LiveCoachViewModel: ObservableObject {
    @Published var currentFrame: PoseFrame?
    @Published var analysis: ExerciseAnalysisResult
    @Published var activeCue: FeedbackCue?
    @Published var modelErrorMessage: String?
    @Published var isSessionActive = false
    @Published var poseFPS: Double = 0
    @Published var inferenceLatencyMs: Double = 0
    @Published var performanceSnapshot = PerformanceSnapshot(
        cameraFPS: 0,
        poseFPS: 0,
        averageInferenceLatencyMs: 0,
        p50InferenceLatencyMs: 0,
        p95InferenceLatencyMs: 0,
        droppedFrames: 0,
        invalidPoseFrames: 0,
        lowConfidenceLandmarkCount: 0,
        thermalState: .nominal
    )
    @Published var performanceMessage: String?
    @Published var modelStatusText = "Model not checked"
    var hapticsEnabled = false {
        didSet {
            feedbackPresenter.hapticsEnabled = hapticsEnabled
        }
    }

    let cameraService = CameraService()
    let exerciseDefinition: ExerciseDefinition
    let viewMode: CameraViewMode

    private let poseProvider: PoseProvider
    private let smoother = PoseSmoother()
    private var normalizer = PoseNormalizer()
    private var analyzer: any ExerciseAnalyzer
    private var calibration: ExerciseCalibrationSnapshot
    private var cueCounts: [String: Int] = [:]
    private var tempoSamples: [Double] = []
    private var poseFrameCounter = 0
    private var fpsWindowStartedAt = Date()
    private let performanceMonitor = LocalPerformanceMonitor()
    private var sessionStartedAt: Date?
    private var wasActiveBeforeBackground = false
    private let feedbackPresenter = FeedbackPresenter()

    init(
        exerciseDefinition: ExerciseDefinition = ExerciseRegistry.definition(for: ExerciseID.squat)!,
        viewMode: CameraViewMode = .side,
        poseProvider: PoseProvider = MediaPipePoseProvider(),
        calibration: ExerciseCalibrationSnapshot? = nil
    ) {
        self.exerciseDefinition = exerciseDefinition
        self.viewMode = viewMode
        self.poseProvider = poseProvider
        self.calibration = calibration ?? DefaultThresholdsProvider.defaultCalibration(exerciseId: exerciseDefinition.id, viewMode: viewMode)
        self.analyzer = ExerciseAnalyzerFactory.makeAnalyzer(exerciseId: exerciseDefinition.id, viewMode: viewMode, calibration: self.calibration) ?? UnsupportedExerciseAnalyzer(exerciseId: exerciseDefinition.id, viewMode: viewMode)
        self.analysis = ExerciseAnalysisResult(exerciseId: exerciseDefinition.id, exercise: exerciseDefinition.displayName, viewMode: viewMode, phase: .idle, repCount: 0, metrics: [:], cues: [], debugValues: [:], analyzerHealth: .ready)
        configureCallbacks()
    }

    func applyCalibration(_ calibration: ExerciseCalibrationSnapshot) {
        self.calibration = calibration
        analyzer = ExerciseAnalyzerFactory.makeAnalyzer(exerciseId: exerciseDefinition.id, viewMode: viewMode, calibration: calibration) ?? UnsupportedExerciseAnalyzer(exerciseId: exerciseDefinition.id, viewMode: viewMode)
    }

    func startSession() {
        modelErrorMessage = nil
        cueCounts.removeAll()
        tempoSamples.removeAll()
        performanceMonitor.reset()
        smoother.reset()
        analyzer.reset()
        isSessionActive = true
        sessionStartedAt = Date()
        updateModelStatusText()
        LocalSignpostLogger.sessionStarted()

        do {
            try poseProvider.start()
            cameraService.start()
        } catch {
            modelErrorMessage = error.localizedDescription
            cameraService.start()
        }
    }

    func stopSession() -> LocalSessionSummary? {
        guard let startedAt = sessionStartedAt else {
            cameraService.stop()
            poseProvider.stop()
            isSessionActive = false
            activeCue = nil
            return nil
        }

        let endedAt = Date()
        cameraService.stop()
        poseProvider.stop()
        LocalSignpostLogger.sessionEnded()
        isSessionActive = false
        activeCue = nil
        let duration = endedAt.timeIntervalSince(startedAt)
        sessionStartedAt = nil

        return LocalSessionSummary(
            date: endedAt,
            startedAt: startedAt,
            endedAt: endedAt,
            exerciseId: exerciseDefinition.id,
            exercise: exerciseDefinition.displayName,
            viewMode: viewMode,
            repCount: analysis.holdDurationMs == nil ? analysis.repCount : nil,
            holdDurationMs: analysis.holdDurationMs,
            cueCounts: cueCounts,
            averageTempoSeconds: averageTempo,
            durationSeconds: duration,
            calibrationSource: calibration.source,
            rulesVersion: RulesVersion.current,
            modelVersion: calibration.modelVersion,
            appVersion: AppBuildInfo.appVersion
        )
    }

    func shutdown() {
        cameraService.stop()
        poseProvider.stop()
        isSessionActive = false
        sessionStartedAt = nil
    }

    #if DEBUG
    func processReplayFrameForTesting(_ frame: PoseFrame) {
        poseProvider.onFrame?(frame)
    }

    func markSessionStartedForTesting(at date: Date = Date()) {
        sessionStartedAt = date
        isSessionActive = true
    }
    #endif

    func pauseForBackground() {
        wasActiveBeforeBackground = isSessionActive
        if isSessionActive {
            cameraService.stop()
            poseProvider.stop()
        }
    }

    func resumeAfterForeground() {
        guard wasActiveBeforeBackground else { return }
        wasActiveBeforeBackground = false
        do {
            try poseProvider.start()
            cameraService.start()
        } catch {
            modelErrorMessage = error.localizedDescription
            cameraService.start()
        }
    }

    private var averageTempo: Double? {
        guard !tempoSamples.isEmpty else { return nil }
        return tempoSamples.reduce(0, +) / Double(tempoSamples.count)
    }

    private func configureCallbacks() {
        let poseProvider = poseProvider
        let performanceMonitor = performanceMonitor

        cameraService.onSampleBuffer = { sampleBuffer, timestampMs in
            performanceMonitor.recordCameraFrame()
            poseProvider.process(sampleBuffer: sampleBuffer, timestampMs: timestampMs)
        }

        poseProvider.onFrame = { [weak self] frame in
            Task { @MainActor in
                self?.handlePoseFrame(frame)
            }
        }

        poseProvider.onError = { [weak self] error in
            Task { @MainActor in
                self?.modelErrorMessage = error.localizedDescription
            }
        }

        poseProvider.onStats = { [weak self] stats in
            if stats.lastDropReason != nil {
                performanceMonitor.recordDroppedFrame()
            }
            Task { @MainActor in
                self?.refreshPerformanceSnapshot()
            }
        }
    }

    // Analyzer work is intentionally synchronous and lightweight for the MVP.
    // Camera capture and MediaPipe inference callbacks only enqueue this MainActor hop.
    private func handlePoseFrame(_ frame: PoseFrame) {
        let normalized = normalizer.normalize(frame)
        let smoothed = smoother.smooth(normalized)
        let analyzerSignpost = LocalSignpostLogger.beginAnalyzer()
        var result = analyzer.analyze(frame: smoothed)
        LocalSignpostLogger.endAnalyzer(analyzerSignpost)

        if !isSessionActive {
            result = ExerciseAnalysisResult(
                exerciseId: result.exerciseId,
                exercise: result.exercise,
                viewMode: result.viewMode,
                phase: result.phase,
                repCount: analysis.repCount,
                holdDurationMs: analysis.holdDurationMs,
                metrics: result.metrics,
                cues: [],
                debugValues: result.debugValues,
                analyzerHealth: result.analyzerHealth,
                confidenceSummary: result.confidenceSummary,
                recommendedUserAction: result.recommendedUserAction
            )
        }

        let lowConfidenceCount = smoothed.points.values.filter { $0.confidence < 0.45 }.count
        if !smoothed.isValid || !result.cues.filter({ $0.id == "move-into-frame" }).isEmpty {
            performanceMonitor.recordInvalidPose(lowConfidenceCount: lowConfidenceCount)
        }
        performanceMonitor.recordPoseFrame(latencyMs: smoothed.inferenceLatencyMs)

        LocalSignpostLogger.uiUpdate()
        currentFrame = smoothed
        analysis = result
        activeCue = result.cues.first
        feedbackPresenter.present(result.cues.first)
        if let cue = result.cues.first {
            cueCounts[cue.message, default: 0] += 1
        }
        if result.phase == .completed,
           let descent = result.metrics["descentDuration"],
           let ascent = result.metrics["ascentDuration"],
           descent > 0,
           ascent > 0 {
            tempoSamples.append(descent + ascent)
        }
        if let latency = smoothed.inferenceLatencyMs {
            inferenceLatencyMs = latency
        }
        updateFPS()
        refreshPerformanceSnapshot()
    }

    private func updateFPS() {
        poseFrameCounter += 1
        let elapsed = Date().timeIntervalSince(fpsWindowStartedAt)
        guard elapsed >= 1 else { return }

        poseFPS = Double(poseFrameCounter) / elapsed
        poseFrameCounter = 0
        fpsWindowStartedAt = Date()
    }

    private func refreshPerformanceSnapshot() {
        let snapshot = performanceMonitor.snapshot()
        performanceSnapshot = snapshot
        poseFPS = snapshot.poseFPS
        inferenceLatencyMs = snapshot.averageInferenceLatencyMs

        if snapshot.thermalState == .serious || snapshot.thermalState == .critical {
            poseProvider.setTargetFPS(10)
            performanceMessage = "Performance reduced to keep your device responsive."
        } else {
            poseProvider.setTargetFPS(15)
            performanceMessage = nil
        }
    }

    private func updateModelStatusText() {
        let status = ModelManifestLoader.status()
        if status.isPresent {
            modelStatusText = "Model \(status.manifest.modelVersion), hash \(status.hashStatus)"
        } else {
            modelStatusText = "Model missing: \(status.manifest.modelFileName)"
        }
    }
}
