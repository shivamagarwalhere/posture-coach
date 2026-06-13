import SwiftUI

struct ExerciseSelectionView: View {
    var body: some View {
        NavigationStack {
            List {
                ForEach(ExerciseRegistry.groupedByCategory(), id: \.0) { category, exercises in
                    Section(category.displayName) {
                        ForEach(exercises) { exercise in
                            NavigationLink {
                                ExerciseSetupView(exercise: exercise)
                            } label: {
                                ExerciseRow(exercise: exercise)
                            }
                        }
                    }
                }
            }
            .navigationTitle("PostureCoach")
            .toolbar {
                NavigationLink {
                    SettingsView()
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("Settings")
            }
        }
    }
}

private struct ExerciseRow: View {
    let exercise: ExerciseDefinition

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(exercise.displayName)
                    .font(.headline)
                if exercise.isBeta {
                    Text("Beta")
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.orange.opacity(0.2), in: RoundedRectangle(cornerRadius: 6))
                }
                Spacer()
                Text(exercise.supportedViews.map(\.displayName).joined(separator: ", "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(exercise.shortDescription)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Text(exercise.requiredEquipment.map(\.displayName).joined(separator: " + "))
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(exercise.validationLevel.displayName)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
    }
}
