import XCTest
@testable import PostureCoach

final class LocalPerformanceMonitorTests: XCTestCase {
    func testCalculatesLatencyStats() {
        let monitor = LocalPerformanceMonitor()

        monitor.recordPoseFrame(latencyMs: 10)
        monitor.recordPoseFrame(latencyMs: 20)
        monitor.recordPoseFrame(latencyMs: 30)

        let snapshot = monitor.snapshot()

        XCTAssertEqual(snapshot.averageInferenceLatencyMs, 20, accuracy: 0.001)
        XCTAssertEqual(snapshot.p50InferenceLatencyMs, 20, accuracy: 0.001)
        XCTAssertEqual(snapshot.p95InferenceLatencyMs, 30, accuracy: 0.001)
    }

    func testCountsDroppedAndInvalidFrames() {
        let monitor = LocalPerformanceMonitor()

        monitor.recordDroppedFrame()
        monitor.recordDroppedFrame()
        monitor.recordInvalidPose(lowConfidenceCount: 4)

        let snapshot = monitor.snapshot()

        XCTAssertEqual(snapshot.droppedFrames, 2)
        XCTAssertEqual(snapshot.invalidPoseFrames, 1)
        XCTAssertEqual(snapshot.lowConfidenceLandmarkCount, 4)
    }
}
