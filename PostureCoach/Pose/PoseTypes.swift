import CoreGraphics
import Foundation

enum PoseSource: String, Codable {
    case mediaPipe
    case vision
    case synthetic
}

enum BodyLandmark: Int, CaseIterable, Codable {
    case nose = 0
    case leftEyeInner = 1
    case leftEye = 2
    case leftEyeOuter = 3
    case rightEyeInner = 4
    case rightEye = 5
    case rightEyeOuter = 6
    case leftEar = 7
    case rightEar = 8
    case mouthLeft = 9
    case mouthRight = 10
    case leftShoulder = 11
    case rightShoulder = 12
    case leftElbow = 13
    case rightElbow = 14
    case leftWrist = 15
    case rightWrist = 16
    case leftPinky = 17
    case rightPinky = 18
    case leftIndex = 19
    case rightIndex = 20
    case leftThumb = 21
    case rightThumb = 22
    case leftHip = 23
    case rightHip = 24
    case leftKnee = 25
    case rightKnee = 26
    case leftAnkle = 27
    case rightAnkle = 28
    case leftHeel = 29
    case rightHeel = 30
    case leftFootIndex = 31
    case rightFootIndex = 32
}

struct PosePoint: Equatable {
    let landmark: BodyLandmark
    var x: Double
    var y: Double
    var z: Double
    var visibility: Double
    var presence: Double

    var confidence: Double {
        min(visibility, presence)
    }

    var cgPoint: CGPoint {
        CGPoint(x: x, y: y)
    }

    init(
        landmark: BodyLandmark,
        x: Double,
        y: Double,
        z: Double = 0,
        visibility: Double = 1,
        presence: Double = 1
    ) {
        self.landmark = landmark
        self.x = x
        self.y = y
        self.z = z
        self.visibility = visibility
        self.presence = presence
    }
}

struct PosePoint3D: Equatable {
    let landmark: BodyLandmark
    var x: Double
    var y: Double
    var z: Double
    var visibility: Double
    var presence: Double
}

struct PoseFrame: Equatable {
    var timestampMs: Int
    var source: PoseSource
    var points: [BodyLandmark: PosePoint]
    var worldPoints: [BodyLandmark: PosePoint3D]
    var imageSize: CGSize
    var isValid: Bool
    var invalidReason: String?
    var inferenceLatencyMs: Double?

    init(
        timestampMs: Int,
        source: PoseSource,
        points: [BodyLandmark: PosePoint],
        worldPoints: [BodyLandmark: PosePoint3D] = [:],
        imageSize: CGSize = .zero,
        isValid: Bool = true,
        invalidReason: String? = nil,
        inferenceLatencyMs: Double? = nil
    ) {
        self.timestampMs = timestampMs
        self.source = source
        self.points = points
        self.worldPoints = worldPoints
        self.imageSize = imageSize
        self.isValid = isValid
        self.invalidReason = invalidReason
        self.inferenceLatencyMs = inferenceLatencyMs
    }

    func point(_ landmark: BodyLandmark) -> PosePoint? {
        points[landmark]
    }
}
