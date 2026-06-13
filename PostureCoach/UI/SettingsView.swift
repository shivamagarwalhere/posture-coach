import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var calibrations: [UserCalibration]
    @Query private var exerciseCalibrations: [ExerciseCalibration]
    @Query private var sessions: [WorkoutSession]
    @AppStorage("showDebugMetrics") private var showDebugMetrics = false
    @AppStorage("hapticsEnabled") private var hapticsEnabled = false

    var body: some View {
        List {
            Section("Coach") {
                Toggle("Debug metrics", isOn: $showDebugMetrics)
                Toggle("Haptics", isOn: $hapticsEnabled)

                Button(role: .destructive) {
                    resetCalibration()
                } label: {
                    Label("Reset calibration", systemImage: "arrow.counterclockwise")
                }

                Button(role: .destructive) {
                    resetExerciseCalibrations()
                } label: {
                    Label("Reset all exercise calibrations", systemImage: "scope")
                }

                Button(role: .destructive) {
                    deleteWorkoutSummaries()
                } label: {
                    Label("Delete workout summaries", systemImage: "trash")
                }

                Button(role: .destructive) {
                    deleteAllLocalAppData()
                } label: {
                    Label("Delete all local app data", systemImage: "trash.slash")
                }
            }

            Section("Supported Exercises") {
                ForEach(ExerciseRegistry.all) { exercise in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(exercise.displayName)
                        Text(calibrationStatus(for: exercise))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section("Privacy") {
                Text("Camera processing runs locally on your device. Video is not uploaded, and raw frames are not stored.")
                Text(RequiredCopy.formFeedbackDisclaimer)
            }
            .font(.footnote)
            .foregroundStyle(.secondary)

            Section("Build") {
                row("App version", "\(AppBuildInfo.appVersion) (\(AppBuildInfo.buildNumber))")
                row("Rules", RulesVersion.current)
                row("Model", modelStatus)
            }
        }
        .navigationTitle("Settings")
    }

    private func resetCalibration() {
        LocalDataDeletionService.deleteCalibrations(calibrations, in: modelContext)
        try? modelContext.save()
    }

    private func deleteWorkoutSummaries() {
        LocalDataDeletionService.deleteWorkoutSummaries(sessions, in: modelContext)
        try? modelContext.save()
    }

    private func deleteAllLocalAppData() {
        LocalDataDeletionService.deleteAll(calibrations: calibrations, sessions: sessions, in: modelContext)
        LocalDataDeletionService.deleteExerciseCalibrations(exerciseCalibrations, in: modelContext)
        try? modelContext.save()
    }

    private func resetExerciseCalibrations() {
        LocalDataDeletionService.deleteExerciseCalibrations(exerciseCalibrations, in: modelContext)
        try? modelContext.save()
    }

    private func calibrationStatus(for exercise: ExerciseDefinition) -> String {
        let saved = exerciseCalibrations.filter { $0.exerciseId == exercise.id }
        if saved.isEmpty {
            return "Using defaults for \(exercise.supportedViews.map(\.displayName).joined(separator: ", "))"
        }
        return "\(saved.count) saved calibration record(s)"
    }

    private var modelStatus: String {
        let status = ModelManifestLoader.status()
        return status.isPresent ? "\(status.manifest.modelVersion), hash \(status.hashStatus)" : "Missing \(status.manifest.modelFileName)"
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        }
    }
}
