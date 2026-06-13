import XCTest
@testable import PostureCoach

final class MovementStateMachineTests: XCTestCase {
    func testRepetitionStateMachineCountsAfterFullCycle() {
        var machine = RepetitionStateMachine()

        _ = machine.update(timestampMs: 0, value: 0.0, isPoseValid: true, isAtStart: true, isMovingAwayFromStart: false, isAtEndRange: false, isMovingTowardStart: false)
        _ = machine.update(timestampMs: 200, value: 0.2, isPoseValid: true, isAtStart: false, isMovingAwayFromStart: true, isAtEndRange: false, isMovingTowardStart: false)
        _ = machine.update(timestampMs: 400, value: 0.4, isPoseValid: true, isAtStart: false, isMovingAwayFromStart: false, isAtEndRange: true, isMovingTowardStart: false)
        _ = machine.update(timestampMs: 600, value: 0.2, isPoseValid: true, isAtStart: false, isMovingAwayFromStart: false, isAtEndRange: false, isMovingTowardStart: true)
        _ = machine.update(timestampMs: 900, value: 0.0, isPoseValid: true, isAtStart: true, isMovingAwayFromStart: false, isAtEndRange: false, isMovingTowardStart: true)

        XCTAssertEqual(machine.repCount, 1)
    }

    func testRepetitionStateMachineDoesNotCountJitter() {
        var machine = RepetitionStateMachine()
        for timestamp in stride(from: 0, through: 1_000, by: 100) {
            _ = machine.update(timestampMs: timestamp, value: 0.01, isPoseValid: true, isAtStart: true, isMovingAwayFromStart: timestamp.isMultiple(of: 200), isAtEndRange: false, isMovingTowardStart: false)
        }

        XCTAssertEqual(machine.repCount, 0)
    }

    func testHoldStateMachineToleratesBriefInvalidGap() {
        var machine = HoldStateMachine()
        _ = machine.update(timestampMs: 0, isPoseValid: true, isHoldPosition: true)
        _ = machine.update(timestampMs: 500, isPoseValid: true, isHoldPosition: true)
        _ = machine.update(timestampMs: 650, isPoseValid: false, isHoldPosition: false)
        let duration = machine.update(timestampMs: 800, isPoseValid: true, isHoldPosition: true)

        XCTAssertGreaterThanOrEqual(duration, 500)
    }

    func testVelocityEstimatorHandlesNonUniformTimestamps() {
        var estimator = MovementVelocityEstimator()
        _ = estimator.update(value: 0, timestampMs: 0)
        let velocity = estimator.update(value: 0.3, timestampMs: 300)

        XCTAssertGreaterThan(velocity, 0)
    }

    func testFrameValidityWindowAllowsBriefGapThenExpires() {
        var window = FrameValidityWindow(staleAfterMs: 300)

        XCTAssertTrue(window.update(timestampMs: 0, isValid: true))
        XCTAssertTrue(window.update(timestampMs: 200, isValid: false))
        XCTAssertFalse(window.update(timestampMs: 400, isValid: false))
    }
}
