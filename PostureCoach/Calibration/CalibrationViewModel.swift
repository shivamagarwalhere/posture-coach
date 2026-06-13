import Combine
import CoreGraphics
import Foundation

enum CalibrationStep: String {
    case setup
    case standing
    case squats
    case complete
}

@MainActor
final class CalibrationViewModel: ObservableObject {
    @Published var step: CalibrationStep = .setup
    @Published var currentFrame: PoseFrame?
    @Published var statusText = "Set your phone to a side view, then stand fully in frame."
    @Published var completedCalibration: SquatCalibration?
    @Published var errorMessage: String?
    @Published var squatSamplesCompleted = 0

    let cameraService = CameraService()

    private struct Sample {
        var hipY: Double
        var kneeAngle: Double
        var torsoLean: Double
        var heel: CGPoint
        var footIndex: CGPoint
        var torsoLength: Double
        var depth: Double
    }

    private let poseProvider: PoseProvider
    private let smoother = PoseSmoother()
    private let normalizer = PoseNormalizer()
    private var standingStartedAtMs: Int?
    private var standingSamples: [Sample] = []
    private var bottomSamples: [Sample] = []
    private var currentBottomSample: Sample?
    private var insideBottom = false
    private var standingBaseline: Sample?
    private var wasActiveBeforeBackground = false

    init(poseProvider: PoseProvider = MediaPipePoseProvider()) {
        self.poseProvider = poseProvider
        configureCallbacks()
    }

    func begin() {
        step = .standing
        statusText = "Stand still for 3 seconds."
        standingStartedAtMs = nil
        standingSamples.removeAll()
        bottomSamples.removeAll()
        currentBottomSample = nil
        insideBottom = false
        completedCalibration = nil
        errorMessage = nil
        squatSamplesCompleted = 0
        smoother.reset()

        do {
            try poseProvider.start()
            cameraService.start()
        } catch {
            errorMessage = error.localizedDescription
            cameraService.start()
        }
    }

    func useDefaults() {
        completedCalibration = .conservativeDefault
        step = .complete
        statusText = "Default squat calibration is ready."
    }

    func shutdown() {
        cameraService.stop()
        poseProvider.stop()
    }

    func pauseForBackground() {
        wasActiveBeforeBackground = step == .standing || step == .squats
        if wasActiveBeforeBackground {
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
            errorMessage = error.localizedDescription
            cameraService.start()
        }
    }

    private func configureCallbacks() {
        let poseProvider = poseProvider
        cameraService.onSampleBuffer = { sampleBuffer, timestampMs in
            poseProvider.process(sampleBuffer: sampleBuffer, timestampMs: timestampMs)
        }

        poseProvider.onFrame = { [weak self] frame in
            Task { @MainActor in
                self?.handlePoseFrame(frame)
            }
        }

        poseProvider.onError = { [weak self] error in
            Task { @MainActor in
                self?.errorMessage = error.localizedDescription
            }
        }
    }

    private func handlePoseFrame(_ frame: PoseFrame) {
        let smoothed = smoother.smooth(normalizer.normalize(frame))
        let sample = makeSample(from: smoothed)

        currentFrame = smoothed
        guard let sample else {
            statusText = "Move fully into frame."
            return
        }
        observe(sample: sample, timestampMs: smoothed.timestampMs)
    }

    private func observe(sample: Sample, timestampMs: Int) {
        switch step {
        case .setup:
            break

        case .standing:
            if standingStartedAtMs == nil {
                standingStartedAtMs = timestampMs
            }
            standingSamples.append(sample)
            let elapsedMs = timestampMs - (standingStartedAtMs ?? timestampMs)
            statusText = "Hold still: \(max(0, 3 - elapsedMs / 1_000))"

            if elapsedMs >= 3_000 {
                guard let baseline = average(standingSamples) else {
                    statusText = "Stand fully in frame and try again."
                    standingSamples.removeAll()
                    standingStartedAtMs = nil
                    return
                }
                standingBaseline = baseline
                step = .squats
                statusText = "Perform 2 slow bodyweight squats."
            }

        case .squats:
            observeSquatSample(sample)
            if bottomSamples.count >= 2, let baseline = standingBaseline {
                let bottom = average(bottomSamples) ?? bottomSamples[0]
                completedCalibration = SquatCalibration(
                    createdAt: Date(),
                    isDefault: false,
                    standingHipY: baseline.hipY,
                    standingKneeAngle: baseline.kneeAngle,
                    standingTorsoLean: baseline.torsoLean,
                    standingFootHeel: baseline.heel,
                    standingFootIndex: baseline.footIndex,
                    torsoLength: max(baseline.torsoLength, 0.001),
                    comfortableBottomDepth: bottom.depth,
                    comfortableBottomTorsoLean: bottom.torsoLean,
                    appVersion: AppBuildInfo.appVersion,
                    rulesVersion: RulesVersion.current
                )
                step = .complete
                statusText = "Calibration complete."
            }

        case .complete:
            break
        }
    }

    private func observeSquatSample(_ sample: Sample) {
        guard let baseline = standingBaseline else { return }
        let bottomThreshold = baseline.kneeAngle - 45
        let exitThreshold = baseline.kneeAngle - 20

        if sample.kneeAngle < bottomThreshold {
            insideBottom = true
            if let current = currentBottomSample {
                currentBottomSample = sample.depth > current.depth ? sample : current
            } else {
                currentBottomSample = sample
            }
        } else if insideBottom && sample.kneeAngle > exitThreshold {
            insideBottom = false
            if let currentBottomSample {
                bottomSamples.append(currentBottomSample)
                squatSamplesCompleted = bottomSamples.count
            }
            currentBottomSample = nil
        }

        statusText = "Slow squats captured: \(min(bottomSamples.count, 2)) / 2"
    }

    private func makeSample(from frame: PoseFrame) -> Sample? {
        guard let side = bestSide(in: frame) else { return nil }
        let torsoLength = max(PoseMath.distance(side.shoulder.cgPoint, side.hip.cgPoint), 0.001)
        let kneeAngle = PoseMath.angleDegrees(a: side.hip.cgPoint, b: side.knee.cgPoint, c: side.ankle.cgPoint)
        let torsoLean = PoseMath.vectorAngleToVertical(from: side.hip.cgPoint, to: side.shoulder.cgPoint)
        let depth = (side.hip.y - side.knee.y) / torsoLength
        return Sample(
            hipY: side.hip.y,
            kneeAngle: kneeAngle,
            torsoLean: torsoLean,
            heel: side.heel.cgPoint,
            footIndex: side.footIndex.cgPoint,
            torsoLength: torsoLength,
            depth: depth
        )
    }

    private struct Side {
        let shoulder: PosePoint
        let hip: PosePoint
        let knee: PosePoint
        let ankle: PosePoint
        let heel: PosePoint
        let footIndex: PosePoint

        var confidence: Double {
            [shoulder, hip, knee, ankle, heel, footIndex].map(\.confidence).reduce(0, +) / 6
        }
    }

    private func bestSide(in frame: PoseFrame) -> Side? {
        let left = side(
            frame,
            shoulder: .leftShoulder,
            hip: .leftHip,
            knee: .leftKnee,
            ankle: .leftAnkle,
            heel: .leftHeel,
            footIndex: .leftFootIndex
        )
        let right = side(
            frame,
            shoulder: .rightShoulder,
            hip: .rightHip,
            knee: .rightKnee,
            ankle: .rightAnkle,
            heel: .rightHeel,
            footIndex: .rightFootIndex
        )
        return [left, right]
            .compactMap { $0 }
            .filter { $0.confidence >= 0.45 }
            .max { $0.confidence < $1.confidence }
    }

    private func side(
        _ frame: PoseFrame,
        shoulder: BodyLandmark,
        hip: BodyLandmark,
        knee: BodyLandmark,
        ankle: BodyLandmark,
        heel: BodyLandmark,
        footIndex: BodyLandmark
    ) -> Side? {
        guard
            let shoulder = frame.point(shoulder),
            let hip = frame.point(hip),
            let knee = frame.point(knee),
            let ankle = frame.point(ankle),
            let heel = frame.point(heel),
            let footIndex = frame.point(footIndex)
        else { return nil }

        return Side(shoulder: shoulder, hip: hip, knee: knee, ankle: ankle, heel: heel, footIndex: footIndex)
    }

    private func average(_ samples: [Sample]) -> Sample? {
        guard !samples.isEmpty else { return nil }
        let count = Double(samples.count)
        let cgCount = CGFloat(samples.count)
        return Sample(
            hipY: samples.map(\.hipY).reduce(0, +) / count,
            kneeAngle: samples.map(\.kneeAngle).reduce(0, +) / count,
            torsoLean: samples.map(\.torsoLean).reduce(0, +) / count,
            heel: CGPoint(
                x: samples.map(\.heel.x).reduce(0, +) / cgCount,
                y: samples.map(\.heel.y).reduce(0, +) / cgCount
            ),
            footIndex: CGPoint(
                x: samples.map(\.footIndex.x).reduce(0, +) / cgCount,
                y: samples.map(\.footIndex.y).reduce(0, +) / cgCount
            ),
            torsoLength: samples.map(\.torsoLength).reduce(0, +) / count,
            depth: samples.map(\.depth).reduce(0, +) / count
        )
    }
}
