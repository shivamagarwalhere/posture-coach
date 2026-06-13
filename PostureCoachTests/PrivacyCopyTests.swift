import XCTest
@testable import PostureCoach

final class PrivacyCopyTests: XCTestCase {
    func testRequiredDisclaimerIsStable() {
        XCTAssertEqual(
            RequiredCopy.formFeedbackDisclaimer,
            "This app provides exercise form feedback based on visible motion patterns. It is not medical advice."
        )
    }
}
