import Foundation

struct RuleDebouncer {
    var persistenceMs: Int = 300
    var cooldownMs: Int = 1_500

    private struct RuleState {
        var activeSinceMs: Int?
        var lastEmittedMs: Int?
    }

    private var states: [String: RuleState] = [:]

    mutating func reset() {
        states.removeAll()
    }

    mutating func evaluate(
        ruleID: String,
        isTrue: Bool,
        timestampMs: Int,
        makeCue: (Int) -> FeedbackCue
    ) -> FeedbackCue? {
        var state = states[ruleID] ?? RuleState()

        guard isTrue else {
            state.activeSinceMs = nil
            states[ruleID] = state
            return nil
        }

        if state.activeSinceMs == nil {
            state.activeSinceMs = timestampMs
        }

        let activeDuration = timestampMs - (state.activeSinceMs ?? timestampMs)
        let cooldownElapsed = state.lastEmittedMs.map { timestampMs - $0 >= cooldownMs } ?? true

        guard activeDuration >= persistenceMs, cooldownElapsed else {
            states[ruleID] = state
            return nil
        }

        state.lastEmittedMs = timestampMs
        states[ruleID] = state
        return makeCue(timestampMs)
    }

    static func highestPriorityCue(from cues: [FeedbackCue]) -> FeedbackCue? {
        cues.sorted {
            if $0.priority == $1.priority, $0.severity == $1.severity {
                return $0.createdAtMs > $1.createdAtMs
            }
            if $0.priority == $1.priority {
                return $0.severity > $1.severity
            }
            return $0.priority > $1.priority
        }.first
    }
}
