import CoreGraphics
import XCTest
@testable import PostureCoach

final class PoseMathTests: XCTestCase {
    func testAngleDegrees() {
        let angle = PoseMath.angleDegrees(
            a: CGPoint(x: 0, y: 0),
            b: CGPoint(x: 0, y: 1),
            c: CGPoint(x: 1, y: 1)
        )

        XCTAssertEqual(angle, 90, accuracy: 0.001)
    }

    func testMidpoint() {
        let midpoint = PoseMath.midpoint(CGPoint(x: 0, y: 2), CGPoint(x: 4, y: 6))

        XCTAssertEqual(midpoint.x, 2, accuracy: 0.001)
        XCTAssertEqual(midpoint.y, 4, accuracy: 0.001)
    }

    func testDistance() {
        let distance = PoseMath.distance(CGPoint(x: 0, y: 0), CGPoint(x: 3, y: 4))

        XCTAssertEqual(distance, 5, accuracy: 0.001)
    }

    func testSignedDistanceFromPointToLine() {
        let distance = PoseMath.signedDistanceFromPointToLine(
            point: CGPoint(x: 0, y: 2),
            lineA: CGPoint(x: 0, y: 0),
            lineB: CGPoint(x: 4, y: 0)
        )

        XCTAssertEqual(distance, 2, accuracy: 0.001)
    }
}
