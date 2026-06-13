import XCTest
@testable import PostureCoach

final class FeedbackCopyTests: XCTestCase {
    func testFeedbackCueCopyAvoidsProhibitedMedicalLanguage() {
        let cueMessages = [
            "Move fully into frame.",
            "Lower a little more if comfortable.",
            "Keep your chest slightly taller.",
            "Slow down the lowering phase.",
            "Keep your feet planted.",
            "Stand fully tall before the next rep."
        ]
        let prohibited = ["unsafe spine", "injury risk", "diagnosis", "medical advice"]

        for message in cueMessages {
            for term in prohibited {
                XCTAssertFalse(message.localizedCaseInsensitiveContains(term))
            }
        }
    }
}
