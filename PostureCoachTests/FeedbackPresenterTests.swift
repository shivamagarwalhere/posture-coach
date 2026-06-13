import XCTest
@testable import PostureCoach

final class FeedbackPresenterTests: XCTestCase {
    func testCooldownPreventsSameCueSpam() {
        let presenter = FeedbackPresenter(cooldownMs: 1_500)
        let first = FeedbackCue(id: "cue", exerciseId: ExerciseID.squat, message: "Keep your feet planted.", severity: .warning, createdAtMs: 0)
        let second = FeedbackCue(id: "cue", exerciseId: ExerciseID.squat, message: "Keep your feet planted.", severity: .warning, createdAtMs: 500)

        presenter.present(first)
        presenter.present(second)

        XCTAssertEqual(presenter.presentationCount, 1)
    }

    func testDisabledHapticsStillAllowsVisualPresentation() {
        let presenter = FeedbackPresenter(cooldownMs: 1_500)
        presenter.hapticsEnabled = false
        let cue = FeedbackCue(id: "cue", exerciseId: ExerciseID.squat, message: "Keep your feet planted.", severity: .warning, createdAtMs: 0)

        presenter.present(cue)

        XCTAssertEqual(presenter.presentationCount, 1)
    }
}
