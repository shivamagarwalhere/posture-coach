import CoreGraphics
import XCTest
@testable import PostureCoach

final class PoseTraceBuilderTests: XCTestCase {
    func testInterpolatesLandmarksAndTimestamps() {
        let start = PoseTraceBuilder.sideStanding(timestampMs: 0)
        let end = PoseTraceBuilder.translated(start, dx: 0.10, dy: 0.20, timestampMs: 1_000)

        let midpoint = PoseTraceBuilder.interpolate(from: start, to: end, progress: 0.5)

        XCTAssertEqual(midpoint.timestampMs, 500)
        XCTAssertEqual(midpoint.point(.leftHip)?.x ?? 0, 0.55, accuracy: 0.001)
        XCTAssertEqual(midpoint.point(.leftHip)?.y ?? 0, 0.65, accuracy: 0.001)
    }

    func testCanLowerConfidence() {
        let frame = PoseTraceBuilder.lowerConfidence(PoseTraceBuilder.sideStanding(), confidence: 0.2)

        XCTAssertTrue(frame.points.values.allSatisfy { $0.confidence == 0.2 })
    }

    func testCanDropLandmarks() {
        let frame = PoseTraceBuilder.dropping([.leftWrist, .leftAnkle], from: PoseTraceBuilder.sideStanding())

        XCTAssertNil(frame.point(.leftWrist))
        XCTAssertNil(frame.point(.leftAnkle))
    }

    func testCanRepresentUserLeavingFrame() {
        let frame = PoseTraceBuilder.leavingFrame(PoseTraceBuilder.sideStanding(), timestampMs: 400)

        XCTAssertEqual(frame.timestampMs, 400)
        XCTAssertFalse(frame.isValid)
        XCTAssertTrue(frame.points.isEmpty)
    }

    func testJitterKeepsSameLandmarkSet() {
        let frame = PoseTraceBuilder.sideStanding()
        let jittered = PoseTraceBuilder.jittered(frame, cycle: 1)

        XCTAssertEqual(Set(frame.points.keys), Set(jittered.points.keys))
        XCTAssertNotEqual(frame.point(.leftHip)?.x, jittered.point(.leftHip)?.x)
    }
}
