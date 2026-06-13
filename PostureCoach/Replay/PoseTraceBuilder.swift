import CoreGraphics
import Foundation

struct PoseTraceBuilder {
    var id: String
    var exerciseId: String
    var viewMode: CameraViewMode
    var frameRate: Double
    var scenario: PoseTraceScenario
    var notes: String

    private var frames: [PoseTraceFrame] = []
    private var expectedOutcomes: [PoseTraceExpectedOutcome] = []

    init(
        id: String,
        exerciseId: String,
        viewMode: CameraViewMode,
        frameRate: Double = 15,
        scenario: PoseTraceScenario,
        notes: String = ""
    ) {
        self.id = id
        self.exerciseId = exerciseId
        self.viewMode = viewMode
        self.frameRate = frameRate
        self.scenario = scenario
        self.notes = notes
    }

    mutating func append(frame: PoseFrame, metadata: [String: String] = [:]) {
        frames.append(PoseTraceFrame(timestampMs: frame.timestampMs, landmarks: frame.points, worldLandmarks: frame.worldPoints, isValid: frame.isValid, invalidReason: frame.invalidReason, metadata: metadata))
    }

    mutating func append(traceFrame: PoseTraceFrame) {
        frames.append(traceFrame)
    }

    mutating func appendInterpolated(from start: PoseFrame, to end: PoseFrame, steps: Int) {
        guard steps > 0 else { return }
        for index in 0...steps {
            let t = Double(index) / Double(steps)
            append(frame: Self.interpolate(from: start, to: end, progress: t))
        }
    }

    mutating func addExpectedOutcome(_ outcome: PoseTraceExpectedOutcome) {
        expectedOutcomes.append(outcome)
    }

    func build() -> PoseTrace {
        PoseTrace(
            id: id,
            exerciseId: exerciseId,
            viewMode: viewMode,
            frameRate: frameRate,
            scenario: scenario,
            frames: frames,
            expectedOutcomes: expectedOutcomes,
            notes: notes
        )
    }

    static func frame(
        timestampMs: Int,
        points: [BodyLandmark: CGPoint],
        confidence: Double = 1,
        isValid: Bool = true,
        invalidReason: String? = nil
    ) -> PoseFrame {
        PoseFrame(
            timestampMs: timestampMs,
            source: .synthetic,
            points: points.reduce(into: [:]) { result, pair in
                result[pair.key] = PosePoint(
                    landmark: pair.key,
                    x: pair.value.x,
                    y: pair.value.y,
                    visibility: confidence,
                    presence: confidence
                )
            },
            isValid: isValid,
            invalidReason: invalidReason
        )
    }

    static func sideStanding(timestampMs: Int = 0, confidence: Double = 1) -> PoseFrame {
        frame(timestampMs: timestampMs, points: sideStandingPoints, confidence: confidence)
    }

    static func frontStanding(timestampMs: Int = 0, confidence: Double = 1) -> PoseFrame {
        frame(timestampMs: timestampMs, points: frontStandingPoints, confidence: confidence)
    }

    static func lowerConfidence(_ frame: PoseFrame, confidence: Double = 0.1) -> PoseFrame {
        var copy = frame
        copy.points = copy.points.mapValues { point in
            PosePoint(
                landmark: point.landmark,
                x: point.x,
                y: point.y,
                z: point.z,
                visibility: confidence,
                presence: confidence
            )
        }
        return copy
    }

    static func dropping(_ landmarks: [BodyLandmark], from frame: PoseFrame) -> PoseFrame {
        var copy = frame
        for landmark in landmarks {
            copy.points.removeValue(forKey: landmark)
        }
        return copy
    }

    static func leavingFrame(_ frame: PoseFrame, timestampMs: Int? = nil) -> PoseFrame {
        PoseFrame(
            timestampMs: timestampMs ?? frame.timestampMs,
            source: .synthetic,
            points: [:],
            isValid: false,
            invalidReason: "out-of-frame"
        )
    }

    static func jittered(_ frame: PoseFrame, jitterMagnitude: Double = 0.006, cycle: Int) -> PoseFrame {
        var copy = frame
        copy.points = copy.points.mapValues { point in
            let direction = cycle.isMultiple(of: 2) ? 1.0 : -1.0
            return PosePoint(
                landmark: point.landmark,
                x: point.x + jitterMagnitude * direction,
                y: point.y - jitterMagnitude * direction,
                z: point.z,
                visibility: point.visibility,
                presence: point.presence
            )
        }
        return copy
    }

    static func translated(_ frame: PoseFrame, dx: Double = 0, dy: Double = 0, timestampMs: Int? = nil) -> PoseFrame {
        var copy = frame
        copy.timestampMs = timestampMs ?? frame.timestampMs
        copy.points = copy.points.mapValues { point in
            PosePoint(
                landmark: point.landmark,
                x: point.x + dx,
                y: point.y + dy,
                z: point.z,
                visibility: point.visibility,
                presence: point.presence
            )
        }
        return copy
    }

    static func interpolate(from start: PoseFrame, to end: PoseFrame, progress: Double) -> PoseFrame {
        let clamped = PoseMath.clamp(progress, min: 0, max: 1)
        let landmarks = Set(start.points.keys).intersection(end.points.keys)
        let points = landmarks.reduce(into: [BodyLandmark: PosePoint]()) { result, landmark in
            guard let a = start.points[landmark], let b = end.points[landmark] else { return }
            result[landmark] = PosePoint(
                landmark: landmark,
                x: a.x + (b.x - a.x) * clamped,
                y: a.y + (b.y - a.y) * clamped,
                z: a.z + (b.z - a.z) * clamped,
                visibility: a.visibility + (b.visibility - a.visibility) * clamped,
                presence: a.presence + (b.presence - a.presence) * clamped
            )
        }
        return PoseFrame(
            timestampMs: Int(Double(start.timestampMs) + Double(end.timestampMs - start.timestampMs) * clamped),
            source: .synthetic,
            points: points,
            isValid: start.isValid && end.isValid
        )
    }

    static let sideStandingPoints: [BodyLandmark: CGPoint] = [
        .leftShoulder: CGPoint(x: 0.45, y: 0.30),
        .leftElbow: CGPoint(x: 0.47, y: 0.44),
        .leftWrist: CGPoint(x: 0.49, y: 0.58),
        .leftHip: CGPoint(x: 0.50, y: 0.55),
        .leftKnee: CGPoint(x: 0.52, y: 0.74),
        .leftAnkle: CGPoint(x: 0.54, y: 0.94),
        .leftHeel: CGPoint(x: 0.50, y: 0.98),
        .leftFootIndex: CGPoint(x: 0.62, y: 0.98),
        .rightShoulder: CGPoint(x: 0.47, y: 0.30),
        .rightHip: CGPoint(x: 0.52, y: 0.55),
        .rightKnee: CGPoint(x: 0.36, y: 0.78),
        .rightAnkle: CGPoint(x: 0.32, y: 0.96),
        .rightHeel: CGPoint(x: 0.31, y: 0.98),
        .rightFootIndex: CGPoint(x: 0.42, y: 0.98)
    ]

    static let sideBottomPoints: [BodyLandmark: CGPoint] = [
        .leftShoulder: CGPoint(x: 0.41, y: 0.42),
        .leftElbow: CGPoint(x: 0.43, y: 0.55),
        .leftWrist: CGPoint(x: 0.45, y: 0.68),
        .leftHip: CGPoint(x: 0.49, y: 0.76),
        .leftKnee: CGPoint(x: 0.57, y: 0.76),
        .leftAnkle: CGPoint(x: 0.54, y: 0.94),
        .leftHeel: CGPoint(x: 0.50, y: 0.98),
        .leftFootIndex: CGPoint(x: 0.62, y: 0.98),
        .rightShoulder: CGPoint(x: 0.43, y: 0.42),
        .rightHip: CGPoint(x: 0.51, y: 0.76),
        .rightKnee: CGPoint(x: 0.38, y: 0.82),
        .rightAnkle: CGPoint(x: 0.32, y: 0.96),
        .rightHeel: CGPoint(x: 0.31, y: 0.98),
        .rightFootIndex: CGPoint(x: 0.42, y: 0.98)
    ]

    static let frontStandingPoints: [BodyLandmark: CGPoint] = [
        .leftShoulder: CGPoint(x: 0.42, y: 0.25),
        .rightShoulder: CGPoint(x: 0.58, y: 0.25),
        .leftElbow: CGPoint(x: 0.38, y: 0.38),
        .rightElbow: CGPoint(x: 0.62, y: 0.38),
        .leftWrist: CGPoint(x: 0.36, y: 0.50),
        .rightWrist: CGPoint(x: 0.64, y: 0.50),
        .leftHip: CGPoint(x: 0.44, y: 0.50),
        .rightHip: CGPoint(x: 0.56, y: 0.50),
        .leftKnee: CGPoint(x: 0.44, y: 0.72),
        .rightKnee: CGPoint(x: 0.56, y: 0.72),
        .leftAnkle: CGPoint(x: 0.42, y: 0.95),
        .rightAnkle: CGPoint(x: 0.58, y: 0.95),
        .leftHeel: CGPoint(x: 0.42, y: 0.98),
        .rightHeel: CGPoint(x: 0.58, y: 0.98),
        .leftFootIndex: CGPoint(x: 0.39, y: 0.98),
        .rightFootIndex: CGPoint(x: 0.61, y: 0.98)
    ]
}
