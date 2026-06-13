import SwiftData
import SwiftUI

struct CalibrationView: View {
    private let exerciseId: String
    private let viewMode: CameraViewMode
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var viewModel = CalibrationViewModel()

    init(exerciseId: String = ExerciseID.squat, viewMode: CameraViewMode = .side) {
        self.exerciseId = exerciseId
        self.viewMode = viewMode
    }

    var body: some View {
        ZStack {
            CameraPreviewView(session: viewModel.cameraService.session)
                .ignoresSafeArea()

            SkeletonOverlayView(frame: viewModel.currentFrame)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                calibrationPanel
                    .padding(.horizontal, 16)
                    .padding(.top, 12)

                Spacer()

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.white)
                        .padding(12)
                        .background(Color.red, in: RoundedRectangle(cornerRadius: 8))
                        .padding(.horizontal, 20)
                }

                controls
                    .padding(.horizontal, 20)
                    .padding(.bottom, 22)
            }
        }
        .navigationTitle("Calibration")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .onAppear {
            viewModel.cameraService.configureIfNeeded()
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
    }

    private var calibrationPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(viewModel.step.rawValue.capitalized, systemImage: iconName)
                    .font(.headline)
                Spacer()
                if viewModel.step == .squats {
                    Text("\(viewModel.squatSamplesCompleted)/2")
                        .font(.headline.monospacedDigit())
                }
            }

            Text(viewModel.statusText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Text("Use a side view with your full body visible.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private var controls: some View {
        VStack(spacing: 10) {
            if viewModel.step == .complete, let calibration = viewModel.completedCalibration {
                Button {
                    save(calibration)
                    dismiss()
                } label: {
                    Label("Save Calibration", systemImage: "checkmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityLabel("Save squat calibration")
            } else {
                Button {
                    viewModel.begin()
                } label: {
                    Label(viewModel.step == .setup ? "Start Calibration" : "Restart Calibration", systemImage: "scope")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityLabel("Start or restart squat calibration")
            }

            Button {
                viewModel.useDefaults()
            } label: {
                Label("Use Defaults", systemImage: "slider.horizontal.3")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .accessibilityLabel("Use conservative default calibration")
        }
    }

    private var iconName: String {
        switch viewModel.step {
        case .setup:
            return "iphone.gen3"
        case .standing:
            return "figure.stand"
        case .squats:
            return "figure.strengthtraining.traditional"
        case .complete:
            return "checkmark.circle"
        }
    }

    private func save(_ calibration: SquatCalibration) {
        if exerciseId == ExerciseID.squat && viewMode == .side {
            modelContext.insert(UserCalibration(calibration: calibration))
        }
        var snapshot = DefaultThresholdsProvider.defaultCalibration(exerciseId: exerciseId, viewMode: viewMode)
        snapshot.source = .userCalibrated
        snapshot.createdAt = calibration.createdAt
        snapshot.updatedAt = Date()
        snapshot.baselineMetrics.merge([
            "standingHipY": calibration.standingHipY,
            "standingKneeAngle": calibration.standingKneeAngle,
            "standingTorsoLean": calibration.standingTorsoLean,
            "torsoLength": calibration.torsoLength
        ]) { _, new in new }
        snapshot.comfortRangeMetrics.merge([
            "comfortableBottomDepth": calibration.comfortableBottomDepth,
            "comfortableBottomTorsoLean": calibration.comfortableBottomTorsoLean
        ]) { _, new in new }
        CalibrationService.save(snapshot, in: modelContext)
        try? modelContext.save()
    }
}
