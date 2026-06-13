import AVFoundation
import SwiftUI

struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @StateObject private var cameraService = CameraService()

    var body: some View {
        Group {
            if !hasCompletedOnboarding {
                OnboardingView {
                    hasCompletedOnboarding = true
                }
            } else if cameraService.authorizationStatus != .authorized {
                CameraPermissionView(cameraService: cameraService)
            } else {
                ExerciseSelectionView()
            }
        }
    }
}
