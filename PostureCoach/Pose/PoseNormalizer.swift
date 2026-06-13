import CoreGraphics
import Foundation

struct PoseNormalizer {
    enum CameraPosition {
        case front
        case back
    }

    var cameraPosition: CameraPosition = .back
    var isPreviewMirrored: Bool = false

    func normalize(_ frame: PoseFrame) -> PoseFrame {
        var normalized = frame
        var points: [BodyLandmark: PosePoint] = [:]

        for (landmark, point) in frame.points {
            var adjusted = point
            let shouldMirror = isPreviewMirrored || cameraPosition == .front
            if shouldMirror {
                adjusted.x = 1 - adjusted.x
            }
            points[landmark] = adjusted
        }

        normalized.points = points
        return normalized
    }

    static func viewPoint(for point: PosePoint, in size: CGSize, mirrored: Bool = false) -> CGPoint {
        let x = mirrored ? 1 - point.x : point.x
        return CGPoint(x: x * size.width, y: point.y * size.height)
    }
}
