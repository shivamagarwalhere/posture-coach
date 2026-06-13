import SwiftData
import SwiftUI

@main
struct PostureCoachApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [
            UserCalibration.self,
            ExerciseCalibration.self,
            WorkoutSession.self,
            CueEventSummary.self
        ])
    }
}
