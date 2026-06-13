import XCTest
@testable import PostureCoach

final class FrameThrottlerTests: XCTestCase {
    func testThrottlesFramesAboveTargetFPS() {
        var throttler = FrameThrottler(targetFPS: 15)

        XCTAssertTrue(throttler.evaluate(timestampMs: 0).shouldProcess)
        XCTAssertFalse(throttler.evaluate(timestampMs: 10).shouldProcess)
        XCTAssertTrue(throttler.evaluate(timestampMs: 67).shouldProcess)
    }

    func testTimestampsRemainMonotonic() {
        var throttler = FrameThrottler(targetFPS: 0)

        let first = throttler.evaluate(timestampMs: 100)
        let second = throttler.evaluate(timestampMs: 90)

        XCTAssertEqual(first.timestampMs, 100)
        XCTAssertEqual(second.timestampMs, 101)
    }

    func testResetAllowsImmediateFrame() {
        var throttler = FrameThrottler(targetFPS: 15)

        _ = throttler.evaluate(timestampMs: 100)
        throttler.reset()

        XCTAssertTrue(throttler.evaluate(timestampMs: 101).shouldProcess)
    }
}
