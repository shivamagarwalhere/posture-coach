import SwiftUI

struct SkeletonOverlayView: View {
    let frame: PoseFrame?
    var minConfidence: Double = 0.45

    private let bones: [(BodyLandmark, BodyLandmark)] = [
        (.leftShoulder, .rightShoulder),
        (.leftShoulder, .leftHip),
        (.rightShoulder, .rightHip),
        (.leftHip, .rightHip),
        (.leftShoulder, .leftElbow),
        (.leftElbow, .leftWrist),
        (.rightShoulder, .rightElbow),
        (.rightElbow, .rightWrist),
        (.leftHip, .leftKnee),
        (.leftKnee, .leftAnkle),
        (.leftAnkle, .leftHeel),
        (.leftHeel, .leftFootIndex),
        (.rightHip, .rightKnee),
        (.rightKnee, .rightAnkle),
        (.rightAnkle, .rightHeel),
        (.rightHeel, .rightFootIndex)
    ]

    var body: some View {
        Canvas { context, size in
            guard let frame else { return }
            let sourceSize = frame.imageSize == .zero ? size : frame.imageSize
            let mapper = PreviewCoordinateMapper(
                sourceImageSize: sourceSize,
                overlaySize: size,
                videoGravity: .resizeAspectFill,
                mirrored: false
            )

            for (start, end) in bones {
                guard
                    let a = visiblePoint(start, in: frame, mapper: mapper),
                    let b = visiblePoint(end, in: frame, mapper: mapper)
                else { continue }

                var path = Path()
                path.move(to: a)
                path.addLine(to: b)
                context.stroke(path, with: .color(.green), lineWidth: 4)
            }

            for point in frame.points.values where point.confidence >= minConfidence {
                let viewPoint = mapper.map(normalized: point.cgPoint)
                let rect = CGRect(x: viewPoint.x - 4, y: viewPoint.y - 4, width: 8, height: 8)
                context.fill(Path(ellipseIn: rect), with: .color(.white))
            }
        }
        .allowsHitTesting(false)
    }

    private func visiblePoint(_ landmark: BodyLandmark, in frame: PoseFrame, mapper: PreviewCoordinateMapper) -> CGPoint? {
        guard let point = frame.point(landmark), point.confidence >= minConfidence else { return nil }
        return mapper.map(normalized: point.cgPoint)
    }
}
