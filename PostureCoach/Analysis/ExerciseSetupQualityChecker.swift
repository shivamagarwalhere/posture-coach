import Foundation

struct SetupQualityIssue: Identifiable, Equatable {
    let id: String
    let message: String
}

enum SetupReadiness: String, Equatable {
    case ready
    case needsAdjustment
    case notReady
}

struct SetupQualityResult: Equatable {
    var isReady: Bool { readiness == .ready }
    let readiness: SetupReadiness
    let confidence: Double
    let issues: [SetupQualityIssue]
    let userMessage: String
    let debugReasons: [String]
}

enum ExerciseSetupQualityChecker {
    static func evaluate(exercise: ExerciseDefinition, viewMode: CameraViewMode, frame: PoseFrame?) -> SetupQualityResult {
        guard let frame, !frame.points.isEmpty else {
            return result(readiness: .notReady, issue: "show-full-body", message: "Move fully into frame.", debugReasons: ["empty-pose"])
        }

        let required = requiredLandmarks(for: exercise, viewMode: viewMode)
        let points = required.compactMap { frame.point($0) }
        guard points.count == required.count else {
            return result(readiness: .notReady, issue: "missing-landmarks", message: requiredMessage(for: exercise), debugReasons: ["missing-required-landmarks"])
        }

        let summary = AnalyzerUtilities.confidenceSummary(points: points)
        if summary.averageConfidence < 0.55 {
            return result(readiness: .needsAdjustment, issue: "improve-lighting", message: "Improve lighting and keep the visible joints clear.", confidence: summary.averageConfidence, debugReasons: ["low-average-confidence"])
        }

        let box = boundingBox(for: frame.points.values.filter { $0.confidence >= AnalyzerUtilities.minConfidence })
        if let box, box.height < minimumHeight(for: exercise) {
            return result(readiness: .needsAdjustment, issue: "too-far", message: distanceMessage(for: exercise), confidence: summary.averageConfidence, debugReasons: ["pose-box-too-small"])
        }

        if let box, box.height > 0.96 || box.width > 0.88 {
            return result(readiness: .needsAdjustment, issue: "too-close", message: "Step back so your full movement stays in frame.", confidence: summary.averageConfidence, debugReasons: ["pose-box-too-large"])
        }

        if needsFeetVisible(exercise), !feetVisible(for: exercise, viewMode: viewMode, in: frame) {
            return result(readiness: .notReady, issue: "missing-feet", message: "Keep your feet visible in the frame.", confidence: summary.averageConfidence, debugReasons: ["feet-not-visible"])
        }

        if needsHandsVisible(exercise), !handsVisible(for: exercise, viewMode: viewMode, in: frame) {
            return result(readiness: .notReady, issue: "missing-hands", message: "Keep your hands visible in the frame.", confidence: summary.averageConfidence, debugReasons: ["hands-not-visible"])
        }

        if viewMode == .front, frontWidth(frame: frame) < 0.08 {
            return result(readiness: .needsAdjustment, issue: "face-camera", message: "Face the camera for this mode.", confidence: summary.averageConfidence, debugReasons: ["front-view-too-narrow"])
        }

        if viewMode == .side, frontWidth(frame: frame) > 0.28 {
            return result(readiness: .needsAdjustment, issue: "rotate-side", message: "Rotate to a side view for this mode.", confidence: summary.averageConfidence, debugReasons: ["side-view-too-wide"])
        }

        return SetupQualityResult(readiness: .ready, confidence: summary.averageConfidence, issues: [], userMessage: "Ready to start.", debugReasons: [])
    }

    private static func requiredMessage(for exercise: ExerciseDefinition) -> String {
        switch exercise.id {
        case ExerciseID.overheadPress, ExerciseID.bicepsCurl, ExerciseID.pushUp:
            return "Keep your hands visible in the frame."
        case ExerciseID.squat, ExerciseID.hipHinge:
            return "Keep your feet visible in the frame."
        case ExerciseID.lunge:
            return "Keep both legs visible in the frame."
        default:
            return "Move fully into frame."
        }
    }

    private static func result(readiness: SetupReadiness, issue: String, message: String, confidence: Double = 0, debugReasons: [String]) -> SetupQualityResult {
        SetupQualityResult(
            readiness: readiness,
            confidence: confidence,
            issues: [SetupQualityIssue(id: issue, message: message)],
            userMessage: message,
            debugReasons: debugReasons
        )
    }

    private static func requiredLandmarks(for exercise: ExerciseDefinition, viewMode: CameraViewMode) -> [BodyLandmark] {
        switch (exercise.id, viewMode) {
        case (ExerciseID.squat, .side), (ExerciseID.hipHinge, .side):
            return [.leftShoulder, .leftHip, .leftKnee, .leftAnkle, .leftHeel, .leftFootIndex]
        case (ExerciseID.lunge, .side):
            return [.leftShoulder, .leftHip, .leftKnee, .leftAnkle, .rightKnee, .rightAnkle]
        case (ExerciseID.pushUp, .side), (ExerciseID.plank, .side):
            return [.leftShoulder, .leftElbow, .leftWrist, .leftHip, .leftKnee, .leftAnkle]
        case (ExerciseID.overheadPress, .front):
            return [.leftShoulder, .rightShoulder, .leftElbow, .rightElbow, .leftWrist, .rightWrist, .leftHip, .rightHip]
        case (ExerciseID.bicepsCurl, .side):
            return [.leftShoulder, .leftElbow, .leftWrist, .leftHip]
        default:
            return exercise.primaryLandmarks
        }
    }

    private static func frontWidth(frame: PoseFrame) -> Double {
        guard let leftShoulder = frame.point(.leftShoulder), let rightShoulder = frame.point(.rightShoulder) else {
            return 0
        }
        return abs(rightShoulder.x - leftShoulder.x)
    }

    private static func boundingBox(for points: [PosePoint]) -> CGRect? {
        guard let first = points.first else { return nil }
        var minX = first.x
        var maxX = first.x
        var minY = first.y
        var maxY = first.y
        for point in points.dropFirst() {
            minX = min(minX, point.x)
            maxX = max(maxX, point.x)
            minY = min(minY, point.y)
            maxY = max(maxY, point.y)
        }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    private static func minimumHeight(for exercise: ExerciseDefinition) -> Double {
        switch exercise.id {
        case ExerciseID.bicepsCurl, ExerciseID.overheadPress:
            return 0.22
        default:
            return 0.34
        }
    }

    private static func distanceMessage(for exercise: ExerciseDefinition) -> String {
        switch exercise.category {
        case .upperBody:
            return "Move closer so your upper body is clear."
        default:
            return "Move closer so your full body is clear."
        }
    }

    private static func needsFeetVisible(_ exercise: ExerciseDefinition) -> Bool {
        exercise.category == .lowerBody || exercise.id == ExerciseID.hipHinge || exercise.id == ExerciseID.pushUp || exercise.id == ExerciseID.plank
    }

    private static func needsHandsVisible(_ exercise: ExerciseDefinition) -> Bool {
        exercise.category == .upperBody || exercise.id == ExerciseID.plank
    }

    private static func missingAny(_ landmarks: [BodyLandmark], in frame: PoseFrame) -> Bool {
        landmarks.contains { landmark in
            guard let point = frame.point(landmark) else { return true }
            return point.confidence < AnalyzerUtilities.minConfidence
        }
    }

    private static func hasAny(_ landmarks: [BodyLandmark], in frame: PoseFrame) -> Bool {
        landmarks.contains { landmark in
            guard let point = frame.point(landmark) else { return false }
            return point.confidence >= AnalyzerUtilities.minConfidence
        }
    }

    private static func feetVisible(for exercise: ExerciseDefinition, viewMode: CameraViewMode, in frame: PoseFrame) -> Bool {
        if viewMode == .front || exercise.id == ExerciseID.lunge {
            return !missingAny([.leftAnkle, .rightAnkle], in: frame)
        }
        return hasAny([.leftAnkle, .leftHeel, .leftFootIndex], in: frame)
            || hasAny([.rightAnkle, .rightHeel, .rightFootIndex], in: frame)
    }

    private static func handsVisible(for exercise: ExerciseDefinition, viewMode: CameraViewMode, in frame: PoseFrame) -> Bool {
        if viewMode == .front || exercise.id == ExerciseID.overheadPress {
            return !missingAny([.leftWrist, .rightWrist], in: frame)
        }
        return hasAny([.leftWrist, .leftIndex, .leftThumb], in: frame)
            || hasAny([.rightWrist, .rightIndex, .rightThumb], in: frame)
    }
}
