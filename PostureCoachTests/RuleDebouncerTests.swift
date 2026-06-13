import XCTest
@testable import PostureCoach

final class RuleDebouncerTests: XCTestCase {
    func testCueDoesNotFireBeforePersistenceThreshold() {
        var debouncer = RuleDebouncer(persistenceMs: 300, cooldownMs: 1_500)

        let first = debouncer.evaluate(ruleID: "rule", isTrue: true, timestampMs: 0) { self.cue(timestampMs: $0) }
        let second = debouncer.evaluate(ruleID: "rule", isTrue: true, timestampMs: 250) { self.cue(timestampMs: $0) }

        XCTAssertNil(first)
        XCTAssertNil(second)
    }

    func testCueFiresAfterPersistenceThreshold() {
        var debouncer = RuleDebouncer(persistenceMs: 300, cooldownMs: 1_500)

        _ = debouncer.evaluate(ruleID: "rule", isTrue: true, timestampMs: 0) { self.cue(timestampMs: $0) }
        let emitted = debouncer.evaluate(ruleID: "rule", isTrue: true, timestampMs: 300) { self.cue(timestampMs: $0) }

        XCTAssertEqual(emitted?.id, "rule")
    }

    func testCooldownPreventsRepeatedSpam() {
        var debouncer = RuleDebouncer(persistenceMs: 300, cooldownMs: 1_500)

        _ = debouncer.evaluate(ruleID: "rule", isTrue: true, timestampMs: 0) { self.cue(timestampMs: $0) }
        let first = debouncer.evaluate(ruleID: "rule", isTrue: true, timestampMs: 300) { self.cue(timestampMs: $0) }
        let spam = debouncer.evaluate(ruleID: "rule", isTrue: true, timestampMs: 600) { self.cue(timestampMs: $0) }
        let second = debouncer.evaluate(ruleID: "rule", isTrue: true, timestampMs: 1_900) { self.cue(timestampMs: $0) }

        XCTAssertNotNil(first)
        XCTAssertNil(spam)
        XCTAssertNotNil(second)
    }

    private func cue(timestampMs: Int) -> FeedbackCue {
        FeedbackCue(
            id: "rule",
            message: "Rule fired.",
            severity: .warning,
            bodyRegion: nil,
            createdAtMs: timestampMs
        )
    }
}
