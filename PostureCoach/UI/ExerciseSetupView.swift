import SwiftData
import SwiftUI

struct ExerciseSetupView: View {
    let exercise: ExerciseDefinition
    @Query(sort: \ExerciseCalibration.updatedAt, order: .reverse) private var calibrations: [ExerciseCalibration]
    @State private var selectedViewMode: CameraViewMode

    init(exercise: ExerciseDefinition) {
        self.exercise = exercise
        _selectedViewMode = State(initialValue: exercise.supportedViews.first ?? .unsupported)
    }

    var body: some View {
        List {
            Section("Camera View") {
                Picker("View", selection: $selectedViewMode) {
                    ForEach(exercise.supportedViews, id: \.self) { viewMode in
                        Text(viewMode.displayName).tag(viewMode)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Setup") {
                ForEach(exercise.setupInstructions, id: \.self) { instruction in
                    Label(instruction, systemImage: "checkmark.circle")
                }
                Label("Use bright, even lighting.", systemImage: "light.max")
                Label("Keep the required body landmarks visible.", systemImage: "figure.walk")
                Label(exercise.validationLevel.displayName, systemImage: "checklist")
            }

            Section("Calibration") {
                row("Status", calibration.isDefault ? "Defaults" : "Saved")
                NavigationLink {
                    CalibrationView(exerciseId: exercise.id, viewMode: selectedViewMode)
                } label: {
                    Label("Calibrate", systemImage: "scope")
                }
            }

            Section("Limitations") {
                ForEach(exercise.limitations, id: \.self) { limitation in
                    Text(limitation)
                }
                Text(exercise.validationNotes)
                Text(RequiredCopy.formFeedbackDisclaimer)
            }
            .font(.footnote)
            .foregroundStyle(.secondary)

            Section {
                NavigationLink {
                    LiveCoachView(exercise: exercise, viewMode: selectedViewMode)
                } label: {
                    Label("Start Live Session", systemImage: "play.fill")
                }
                .disabled(selectedViewMode == .unsupported)
            }
        }
        .navigationTitle(exercise.displayName)
    }

    private var calibration: ExerciseCalibrationSnapshot {
        CalibrationService.calibration(for: exercise.id, viewMode: selectedViewMode, stored: calibrations)
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
        }
    }
}
