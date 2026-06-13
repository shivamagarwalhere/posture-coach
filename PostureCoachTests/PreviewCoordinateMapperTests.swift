// AVFoundation test import: validates AVLayerVideoGravity coordinate mapping.
import AVFoundation
import CoreGraphics
import XCTest
@testable import PostureCoach

final class PreviewCoordinateMapperTests: XCTestCase {
    func testAspectFillMapsCenterToCenter() {
        let mapper = PreviewCoordinateMapper(
            sourceImageSize: CGSize(width: 1_920, height: 1_080),
            overlaySize: CGSize(width: 390, height: 844),
            videoGravity: .resizeAspectFill
        )

        let point = mapper.map(normalized: CGPoint(x: 0.5, y: 0.5))

        XCTAssertEqual(point.x, 195, accuracy: 0.001)
        XCTAssertEqual(point.y, 422, accuracy: 0.001)
    }

    func testAspectFillAccountsForHorizontalCrop() {
        let mapper = PreviewCoordinateMapper(
            sourceImageSize: CGSize(width: 1_920, height: 1_080),
            overlaySize: CGSize(width: 390, height: 844),
            videoGravity: .resizeAspectFill
        )

        let rect = mapper.imageRectInOverlay()

        XCTAssertLessThan(rect.minX, 0)
        XCTAssertEqual(rect.height, 844, accuracy: 0.001)
    }

    func testMirroringFlipsXCoordinate() {
        let normal = PreviewCoordinateMapper(
            sourceImageSize: CGSize(width: 100, height: 100),
            overlaySize: CGSize(width: 200, height: 200),
            mirrored: false
        )
        let mirrored = PreviewCoordinateMapper(
            sourceImageSize: CGSize(width: 100, height: 100),
            overlaySize: CGSize(width: 200, height: 200),
            mirrored: true
        )

        XCTAssertEqual(normal.map(normalized: CGPoint(x: 0.25, y: 0.5)).x, 50, accuracy: 0.001)
        XCTAssertEqual(mirrored.map(normalized: CGPoint(x: 0.25, y: 0.5)).x, 150, accuracy: 0.001)
    }
}
