import SwiftData
import SwiftUI

struct LiveCoachView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \ExerciseCalibration.updatedAt, order: .reverse) private var calibrations: [ExerciseCalibration]
    @AppStorage("showDebugMetrics") private var showDebugMetrics = false
    @AppStorage("hapticsEnabled") private var hapticsEnabled = false
    @StateObject private var viewModel = LiveCoachViewModel()
    @State private var presentedSummary: LocalSessionSummary?

    init(exercise: ExerciseDefinition = ExerciseRegistry.definition(for: ExerciseID.squat)!, viewMode: CameraViewMode = .side) {
        _viewModel = StateObject(wrappedValue: LiveCoachViewModel(exerciseDefinition: exercise, viewMode: viewMode))
    }

    var body: some View {
        ZStack {
            CameraPreviewView(session: viewModel.cameraService.session)
                .ignoresSafeArea()

            SkeletonOverlayView(frame: viewModel.currentFrame)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                topMetrics
                    .padding(.horizontal, 16)
                    .padding(.top, 12)

                if showDebugMetrics {
                    debugMetrics
                        .padding(.horizontal, 16)
                }

                Spacer()

                if let message = viewModel.performanceMessage {
                    banner(message: message, severity: .info)
                } else if let cameraMessage = viewModel.cameraService.sessionState.message,
                          viewModel.cameraService.sessionState != .running,
                          viewModel.isSessionActive {
                    banner(message: cameraMessage, severity: .warning)
                } else if let message = viewModel.modelErrorMessage {
                    banner(message: message, severity: .critical)
                } else if let cue = viewModel.activeCue {
                    banner(message: cue.message, severity: cue.severity)
                }

                Button {
                    if viewModel.isSessionActive {
                        if let summary = viewModel.stopSession() {
                            save(summary)
                            presentedSummary = summary
                        }
                    } else {
                        viewModel.applyCalibration(latestCalibration)
                        viewModel.startSession()
                    }
                } label: {
                    Label(viewModel.isSessionActive ? "Stop Session" : "Start Session", systemImage: viewModel.isSessionActive ? "stop.fill" : "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal, 20)
                .padding(.bottom, 22)
                .accessibilityLabel(viewModel.isSessionActive ? "Stop squat session" : "Start squat session")
            }
        }
        .navigationTitle(viewModel.exerciseDefinition.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .onAppear {
            viewModel.hapticsEnabled = hapticsEnabled
            viewModel.applyCalibration(latestCalibration)
            viewModel.cameraService.configureIfNeeded()
        }
        .onChange(of: hapticsEnabled) { _, enabled in
            viewModel.hapticsEnabled = enabled
        }
        .onDisappear {
            viewModel.shutdown()
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .background:
                viewModel.pauseForBackground()
            case .active:
                viewModel.resumeAfterForeground()
            default:
                break
            }
        }
        .sheet(item: summaryBinding) { summary in
            SessionSummaryView(summary: summary)
        }
    }

    private var latestCalibration: ExerciseCalibrationSnapshot {
        CalibrationService.calibration(for: viewModel.exerciseDefinition.id, viewMode: viewModel.viewMode, stored: calibrations)
    }

    private var topMetrics: some View {
        HStack(spacing: 10) {
            if let holdDuration = viewModel.analysis.holdDurationMs {
                metricPill(title: "Hold", value: "\(holdDuration / 1_000)s")
            } else {
                metricPill(title: "Reps", value: "\(viewModel.analysis.repCount)")
            }
            if latestCalibration.isDefault {
                metricPill(title: "Cal", value: "Default")
            }
            metricPill(title: "View", value: viewModel.viewMode.displayName)
        }
    }

    private var debugMetrics: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                metricPill(title: "Cam FPS", value: String(format: "%.1f", viewModel.performanceSnapshot.cameraFPS))
                metricPill(title: "Pose FPS", value: String(format: "%.1f", viewModel.performanceSnapshot.poseFPS))
                metricPill(title: "Avg", value: String(format: "%.0f ms", viewModel.performanceSnapshot.averageInferenceLatencyMs))
            }
            HStack(spacing: 8) {
                metricPill(title: "P95", value: String(format: "%.0f ms", viewModel.performanceSnapshot.p95InferenceLatencyMs))
                metricPill(title: "Dropped", value: "\(viewModel.performanceSnapshot.droppedFrames)")
                metricPill(title: "Invalid", value: "\(viewModel.performanceSnapshot.invalidPoseFrames)")
            }
            HStack(spacing: 8) {
                metricPill(title: "Phase", value: viewModel.analysis.phase.rawValue.capitalized)
                metricPill(title: "Low Conf", value: "\(viewModel.performanceSnapshot.lowConfidenceLandmarkCount)")
            }
            if let knee = viewModel.analysis.metrics["kneeAngle"] {
                HStack(spacing: 8) {
                    metricPill(title: "Knee", value: String(format: "%.0f", knee))
                    metricPill(title: "Model", value: viewModel.modelStatusText)
                }
            }
        }
    }

    private func metricPill(title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline.monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private func banner(message: String, severity: FeedbackSeverity) -> some View {
        HStack(spacing: 10) {
            Image(systemName: severity == .critical ? "exclamationmark.triangle.fill" : "waveform.path.ecg")
            Text(message)
                .font(.headline)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Spacer()
        }
        .foregroundStyle(.white)
        .padding(14)
        .background(severity == .critical ? Color.red : Color.blue, in: RoundedRectangle(cornerRadius: 8))
        .padding(.horizontal, 20)
    }

    private var summaryBinding: Binding<LocalSessionSummary?> {
        Binding(
            get: { presentedSummary },
            set: { presentedSummary = $0 }
        )
    }

    private func save(_ summary: LocalSessionSummary) {
        let session = WorkoutSession(summary: summary)
        modelContext.insert(session)
        try? modelContext.save()
    }
}

extension LocalSessionSummary: Identifiable {
    var id: Date { date }
}
