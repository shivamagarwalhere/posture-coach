import Foundation

struct FrameThrottleDecision: Equatable {
    let shouldProcess: Bool
    let timestampMs: Int
    let droppedReason: String?
}

struct FrameThrottler {
    var targetFPS: Double = 15
    private var lastSubmittedTimestampMs: Int?

    init(targetFPS: Double = 15) {
        self.targetFPS = targetFPS
    }

    mutating func reset() {
        lastSubmittedTimestampMs = nil
    }

    mutating func evaluate(timestampMs: Int) -> FrameThrottleDecision {
        let monotonicTimestamp = max(timestampMs, (lastSubmittedTimestampMs ?? Int.min) + 1)
        guard targetFPS > 0 else {
            lastSubmittedTimestampMs = monotonicTimestamp
            return FrameThrottleDecision(shouldProcess: true, timestampMs: monotonicTimestamp, droppedReason: nil)
        }

        let minimumIntervalMs = Int((1_000 / targetFPS).rounded(.down))
        if let lastSubmittedTimestampMs, monotonicTimestamp - lastSubmittedTimestampMs < minimumIntervalMs {
            return FrameThrottleDecision(
                shouldProcess: false,
                timestampMs: monotonicTimestamp,
                droppedReason: "throttled"
            )
        }

        lastSubmittedTimestampMs = monotonicTimestamp
        return FrameThrottleDecision(shouldProcess: true, timestampMs: monotonicTimestamp, droppedReason: nil)
    }
}
