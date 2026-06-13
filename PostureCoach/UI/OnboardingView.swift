import SwiftUI

struct OnboardingView: View {
    let onContinue: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Spacer()

            VStack(alignment: .leading, spacing: 12) {
                Text("PostureCoach")
                    .font(.largeTitle.bold())
                Text("Offline movement feedback for common exercises.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 14) {
                Label("Camera frames stay on this iPhone.", systemImage: "iphone")
                Label("Pose estimation runs locally with a bundled model.", systemImage: "figure.strengthtraining.traditional")
                Label("Only session summaries are stored.", systemImage: "lock")
                Label("Use a side view with your full body visible.", systemImage: "rectangle.inset.filled.and.person.filled")
                Label("Bright, even lighting improves movement feedback.", systemImage: "light.max")
            }
            .font(.body)

            Text(RequiredCopy.formFeedbackDisclaimer)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()

            Button(action: onContinue) {
                Label("Continue", systemImage: "arrow.right")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .accessibilityLabel("Continue to camera permission")
        }
        .padding(24)
        .background(Color(.systemBackground))
    }
}
