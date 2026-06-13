import CoreGraphics
import Foundation
@testable import PostureCoach

enum PoseFixtureBuilder {
    static func frame(timestampMs: Int, points: [BodyLandmark: CGPoint], confidence: Double = 1) -> PoseFrame {
        PoseFrame(
            timestampMs: timestampMs,
            source: .synthetic,
            points: points.mapValuesWithKeys { landmark, point in
                PosePoint(landmark: landmark, x: point.x, y: point.y, visibility: confidence, presence: confidence)
            }
        )
    }

    static func standingFront(timestampMs: Int = 0, confidence: Double = 1) -> PoseFrame {
        frame(timestampMs: timestampMs, points: [
            .leftShoulder: CGPoint(x: 0.42, y: 0.25),
            .rightShoulder: CGPoint(x: 0.58, y: 0.25),
            .leftHip: CGPoint(x: 0.44, y: 0.50),
            .rightHip: CGPoint(x: 0.56, y: 0.50),
            .leftKnee: CGPoint(x: 0.44, y: 0.72),
            .rightKnee: CGPoint(x: 0.56, y: 0.72),
            .leftAnkle: CGPoint(x: 0.42, y: 0.95),
            .rightAnkle: CGPoint(x: 0.58, y: 0.95),
            .leftHeel: CGPoint(x: 0.42, y: 0.98),
            .rightHeel: CGPoint(x: 0.58, y: 0.98),
            .leftElbow: CGPoint(x: 0.38, y: 0.38),
            .rightElbow: CGPoint(x: 0.62, y: 0.38),
            .leftWrist: CGPoint(x: 0.36, y: 0.50),
            .rightWrist: CGPoint(x: 0.64, y: 0.50)
        ], confidence: confidence)
    }

    static func sideBody(timestampMs: Int = 0, confidence: Double = 1) -> PoseFrame {
        frame(timestampMs: timestampMs, points: [
            .leftShoulder: CGPoint(x: 0.45, y: 0.30),
            .leftElbow: CGPoint(x: 0.47, y: 0.44),
            .leftWrist: CGPoint(x: 0.49, y: 0.58),
            .leftHip: CGPoint(x: 0.50, y: 0.55),
            .leftKnee: CGPoint(x: 0.52, y: 0.74),
            .leftAnkle: CGPoint(x: 0.54, y: 0.94),
            .leftHeel: CGPoint(x: 0.50, y: 0.98),
            .leftFootIndex: CGPoint(x: 0.62, y: 0.98),
            .rightKnee: CGPoint(x: 0.36, y: 0.78),
            .rightAnkle: CGPoint(x: 0.32, y: 0.96)
        ], confidence: confidence)
    }

    static func lowConfidence(_ frame: PoseFrame) -> PoseFrame {
        var copy = frame
        copy.points = copy.points.mapValues { point in
            PosePoint(landmark: point.landmark, x: point.x, y: point.y, z: point.z, visibility: 0.1, presence: 0.1)
        }
        return copy
    }
}

private extension Dictionary {
    func mapValuesWithKeys<T>(_ transform: (Key, Value) throws -> T) rethrows -> [Key: T] {
        var result: [Key: T] = [:]
        for (key, value) in self {
            result[key] = try transform(key, value)
        }
        return result
    }
}
