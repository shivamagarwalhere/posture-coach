import Foundation

struct RepetitionStateMachineConfiguration: Equatable {
    var minimumPhaseDurationMs: Int = 120
    var minimumRange: Double = 0.08
    var completionCooldownMs: Int = 350
    var noPoseResetMs: Int = 1_000
}

struct RepetitionStateMachine: Equatable {
    private(set) var phase: ExercisePhase = .top
    private(set) var repCount = 0
    private var transitionStartedAtMs: Int?
    private var repRange = RangeTracker()
    private var sawEndRange = false
    private var lastCompletedAtMs: Int?
    private var invalidSinceMs: Int?

    var configuration = RepetitionStateMachineConfiguration()

    mutating func reset() {
        phase = .top
        repCount = 0
        transitionStartedAtMs = nil
        repRange.reset()
        sawEndRange = false
        lastCompletedAtMs = nil
        invalidSinceMs = nil
    }

    mutating func update(
        timestampMs: Int,
        value: Double,
        isPoseValid: Bool,
        isAtStart: Bool,
        isMovingAwayFromStart: Bool,
        isAtEndRange: Bool,
        isMovingTowardStart: Bool
    ) -> ExercisePhase {
        guard isPoseValid else {
            if invalidSinceMs == nil {
                invalidSinceMs = timestampMs
            }
            if timestampMs - (invalidSinceMs ?? timestampMs) >= configuration.noPoseResetMs {
                reset()
            }
            return phase
        }

        invalidSinceMs = nil
        repRange.observe(value)

        switch phase {
        case .top, .standing, .completed, .idle, .setup:
            if isMovingAwayFromStart && !isAtStart && cooldownSatisfied(timestampMs) {
                phase = .descending
                transitionStartedAtMs = timestampMs
                sawEndRange = false
                repRange.reset()
                repRange.observe(value)
            } else if isAtStart {
                phase = .top
            }

        case .descending, .lowering:
            if isAtEndRange && stableSince(timestampMs) {
                phase = .bottom
                sawEndRange = true
            } else if isMovingTowardStart && repRange.range >= configuration.minimumRange {
                phase = .ascending
            }

        case .bottom:
            if isMovingTowardStart {
                phase = .ascending
                transitionStartedAtMs = timestampMs
            }

        case .ascending, .pressing:
            if isAtStart && sawEndRange && repRange.range >= configuration.minimumRange && cooldownSatisfied(timestampMs) {
                repCount += 1
                lastCompletedAtMs = timestampMs
                phase = .completed
            }

        case .holding, .overhead:
            break
        }

        return phase
    }

    private func stableSince(_ timestampMs: Int) -> Bool {
        guard let transitionStartedAtMs else { return true }
        return timestampMs - transitionStartedAtMs >= configuration.minimumPhaseDurationMs
    }

    private func cooldownSatisfied(_ timestampMs: Int) -> Bool {
        guard let lastCompletedAtMs else { return true }
        return timestampMs - lastCompletedAtMs >= configuration.completionCooldownMs
    }
}

struct HoldStateMachine: Equatable {
    private(set) var holdDurationMs = 0
    private(set) var isHolding = false
    private var holdStartedAtMs: Int?
    private var accumulatedMs = 0
    private var invalidSinceMs: Int?
    var allowedGapMs = 300

    mutating func reset() {
        holdDurationMs = 0
        isHolding = false
        holdStartedAtMs = nil
        accumulatedMs = 0
        invalidSinceMs = nil
    }

    mutating func update(timestampMs: Int, isPoseValid: Bool, isHoldPosition: Bool) -> Int {
        guard isPoseValid && isHoldPosition else {
            if invalidSinceMs == nil {
                invalidSinceMs = timestampMs
            }
            if timestampMs - (invalidSinceMs ?? timestampMs) > allowedGapMs {
                if let holdStartedAtMs {
                    accumulatedMs += max(0, (invalidSinceMs ?? timestampMs) - holdStartedAtMs)
                }
                holdStartedAtMs = nil
                isHolding = false
            }
            return holdDurationMs
        }

        invalidSinceMs = nil
        if holdStartedAtMs == nil {
            holdStartedAtMs = timestampMs
            isHolding = true
        }

        holdDurationMs = accumulatedMs + max(0, timestampMs - (holdStartedAtMs ?? timestampMs))
        return holdDurationMs
    }
}

struct MovementVelocityEstimator: Equatable {
    private var lastTimestampMs: Int?
    private var lastValue: Double?
    private(set) var velocityPerSecond: Double = 0
    var smoothingAlpha: Double = 0.35

    mutating func reset() {
        lastTimestampMs = nil
        lastValue = nil
        velocityPerSecond = 0
    }

    mutating func update(value: Double, timestampMs: Int) -> Double {
        defer {
            lastTimestampMs = timestampMs
            lastValue = value
        }

        guard let lastTimestampMs, let lastValue else {
            velocityPerSecond = 0
            return velocityPerSecond
        }

        let deltaMs = timestampMs - lastTimestampMs
        guard deltaMs > 0 else { return velocityPerSecond }

        let rawVelocity = (value - lastValue) / (Double(deltaMs) / 1_000.0)
        velocityPerSecond = smoothingAlpha * rawVelocity + (1 - smoothingAlpha) * velocityPerSecond
        return velocityPerSecond
    }
}

struct RangeTracker: Equatable {
    private(set) var minimum: Double?
    private(set) var maximum: Double?

    var range: Double {
        guard let minimum, let maximum else { return 0 }
        return maximum - minimum
    }

    mutating func observe(_ value: Double) {
        minimum = min(minimum ?? value, value)
        maximum = max(maximum ?? value, value)
    }

    mutating func reset() {
        minimum = nil
        maximum = nil
    }
}

struct FrameValidityWindow: Equatable {
    var staleAfterMs: Int = 300
    private var lastValidTimestampMs: Int?

    init(staleAfterMs: Int = 300) {
        self.staleAfterMs = staleAfterMs
    }

    mutating func reset() {
        lastValidTimestampMs = nil
    }

    mutating func update(timestampMs: Int, isValid: Bool) -> Bool {
        if isValid {
            lastValidTimestampMs = timestampMs
            return true
        }
        guard let lastValidTimestampMs else { return false }
        return timestampMs - lastValidTimestampMs <= staleAfterMs
    }
}
