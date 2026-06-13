import XCTest
@testable import PostureCoach

final class CueCatalogTests: XCTestCase {
    func testCueIdsAreUniqueAndMessagesAreNonEmpty() {
        let ids = CueCatalog.entries.map(\.id)

        XCTAssertEqual(ids.count, Set(ids).count)
        XCTAssertTrue(CueCatalog.entries.allSatisfy { !$0.message.isEmpty })
    }

    func testCueMessagesAvoidBannedMedicalLanguage() {
        let banned = ["injury prevention", "prevent injury", "diagnose", "diagnosis", "medical assessment", "unsafe spine", "guaranteed correct posture"]

        for entry in CueCatalog.entries {
            for term in banned {
                XCTAssertFalse(entry.message.localizedCaseInsensitiveContains(term), "\(entry.id) contains \(term)")
            }
            XCTAssertTrue(ExerciseRegistry.definition(for: entry.exerciseId) != nil)
            XCTAssertGreaterThanOrEqual(entry.priority, 0)
        }
    }
}
