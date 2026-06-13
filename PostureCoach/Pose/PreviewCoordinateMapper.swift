import AVFoundation
import CoreGraphics
import Foundation

struct PreviewCoordinateMapper {
    var sourceImageSize: CGSize
    var overlaySize: CGSize
    var videoGravity: AVLayerVideoGravity = .resizeAspectFill
    var mirrored: Bool = false

    func map(normalized point: CGPoint) -> CGPoint {
        guard sourceImageSize.width > 0, sourceImageSize.height > 0, overlaySize.width > 0, overlaySize.height > 0 else {
            return CGPoint(x: point.x * overlaySize.width, y: point.y * overlaySize.height)
        }

        let normalizedX = mirrored ? 1 - point.x : point.x
        let imagePoint = CGPoint(
            x: normalizedX * sourceImageSize.width,
            y: point.y * sourceImageSize.height
        )
        let rect = imageRectInOverlay()
        let scaleX = rect.width / sourceImageSize.width
        let scaleY = rect.height / sourceImageSize.height

        return CGPoint(
            x: rect.minX + imagePoint.x * scaleX,
            y: rect.minY + imagePoint.y * scaleY
        )
    }

    func imageRectInOverlay() -> CGRect {
        guard sourceImageSize.width > 0, sourceImageSize.height > 0 else {
            return CGRect(origin: .zero, size: overlaySize)
        }

        let widthScale = overlaySize.width / sourceImageSize.width
        let heightScale = overlaySize.height / sourceImageSize.height
        let scale: CGFloat

        switch videoGravity {
        case .resizeAspect:
            scale = min(widthScale, heightScale)
        case .resize:
            return CGRect(origin: .zero, size: overlaySize)
        default:
            scale = max(widthScale, heightScale)
        }

        let scaledSize = CGSize(width: sourceImageSize.width * scale, height: sourceImageSize.height * scale)
        return CGRect(
            x: (overlaySize.width - scaledSize.width) / 2,
            y: (overlaySize.height - scaledSize.height) / 2,
            width: scaledSize.width,
            height: scaledSize.height
        )
    }
}
