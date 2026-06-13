import CoreGraphics
import Foundation

struct AnalyzerSidePose {
    let shoulder: PosePoint
    let elbow: PosePoint?
    let wrist: PosePoint?
    let hip: PosePoint
    let knee: PosePoint?
    let ankle: PosePoint?
    let heel: PosePoint?
    let footIndex: PosePoint?

    var points: [PosePoint] {
        [shoulder, elbow, wrist, hip, knee, ankle, heel, footIndex].compactMap { $0 }
    }
}

enum AnalyzerUtilities {
    static let minConfidence = 0.45

    static func confidenceSummary(points: [PosePoint]) -> ConfidenceSummary {
        guard !points.isEmpty else { return .empty }
        let average = points.map(\.confidence).reduce(0, +) / Double(points.count)
        let low = points.filter { $0.confidence < minConfidence }.count
        return ConfidenceSummary(
            averageConfidence: average,
            lowConfidenceLandmarkCount: low,
            requiredLandmarkCount: points.count
        )
    }

    static func requiredPoints(_ landmarks: [BodyLandmark], in frame: PoseFrame) -> [PosePoint]? {
        let points = landmarks.compactMap { frame.point($0) }
        guard points.count == landmarks.count else { return nil }
        guard points.allSatisfy({ $0.confidence >= minConfidence }) else { return nil }
        return points
    }

    static func missingPoseResult(
        exerciseId: String,
        exerciseName: String,
        viewMode: CameraViewMode,
        phase: ExercisePhase,
        repCount: Int,
        timestampMs: Int,
        message: String = "Move fully into frame."
    ) -> ExerciseAnalysisResult {
        let cue = FeedbackCue(
            id: "\(exerciseId)-move-into-frame",
            exerciseId: exerciseId,
            message: message,
            severity: .info,
            priority: 90,
            bodyRegion: nil,
            phase: phase,
            createdAtMs: timestampMs,
            userFacingCategory: "setup"
        )
        return ExerciseAnalysisResult(
            exerciseId: exerciseId,
            exercise: exerciseName,
            viewMode: viewMode,
            phase: phase,
            repCount: repCount,
            metrics: [:],
            cues: [cue],
            debugValues: [:],
            analyzerHealth: .outOfFrame,
            confidenceSummary: .empty,
            recommendedUserAction: message
        )
    }

    static func sidePose(from frame: PoseFrame, preferLeft: Bool = true) -> AnalyzerSidePose? {
        let left = makeSidePose(
            frame: frame,
            shoulder: .leftShoulder,
            elbow: .leftElbow,
            wrist: .leftWrist,
            hip: .leftHip,
            knee: .leftKnee,
            ankle: .leftAnkle,
            heel: .leftHeel,
            footIndex: .leftFootIndex
        )
        let right = makeSidePose(
            frame: frame,
            shoulder: .rightShoulder,
            elbow: .rightElbow,
            wrist: .rightWrist,
            hip: .rightHip,
            knee: .rightKnee,
            ankle: .rightAnkle,
            heel: .rightHeel,
            footIndex: .rightFootIndex
        )
        let options = [left, right].compactMap { $0 }
        return options.max { averageConfidence($0.points) < averageConfidence($1.points) }
    }

    static func makeSidePose(
        frame: PoseFrame,
        shoulder: BodyLandmark,
        elbow: BodyLandmark,
        wrist: BodyLandmark,
        hip: BodyLandmark,
        knee: BodyLandmark,
        ankle: BodyLandmark,
        heel: BodyLandmark,
        footIndex: BodyLandmark
    ) -> AnalyzerSidePose? {
        guard let shoulderPoint = frame.point(shoulder), let hipPoint = frame.point(hip) else { return nil }
        return AnalyzerSidePose(
            shoulder: shoulderPoint,
            elbow: frame.point(elbow),
            wrist: frame.point(wrist),
            hip: hipPoint,
            knee: frame.point(knee),
            ankle: frame.point(ankle),
            heel: frame.point(heel),
            footIndex: frame.point(footIndex)
        )
    }

    static func averageConfidence(_ points: [PosePoint]) -> Double {
        guard !points.isEmpty else { return 0 }
        return points.map(\.confidence).reduce(0, +) / Double(points.count)
    }

    static func cue(
        id: String,
        exerciseId: String,
        message: String,
        severity: FeedbackSeverity = .warning,
        priority: Int = 50,
        bodyRegion: String? = nil,
        phase: ExercisePhase? = nil,
        timestampMs: Int,
        debugReason: String? = nil
    ) -> FeedbackCue {
        FeedbackCue(
            id: id,
            exerciseId: exerciseId,
            message: message,
            severity: severity,
            priority: priority,
            bodyRegion: bodyRegion,
            phase: phase,
            createdAtMs: timestampMs,
            debugReason: debugReason,
            userFacingCategory: "movement"
        )
    }
}

struct ConservativeRepStateMachine {
    private(set) var phase: ExercisePhase = .standing
    private(set) var repCount = 0
    private var sawBottom = false
    private var bottomCandidateSinceMs: Int?
    private var descentStartedAtMs: Int?
    private(set) var lastDescentDurationMs: Int?

    mutating func reset(startingPhase: ExercisePhase = .standing) {
        phase = startingPhase
        repCount = 0
        sawBottom = false
        bottomCandidateSinceMs = nil
        descentStartedAtMs = nil
        lastDescentDurationMs = nil
    }

    mutating func update(
        timestampMs: Int,
        isTop: Bool,
        isMovingDown: Bool,
        isMovingUp: Bool,
        isBottom: Bool,
        bottomStabilityMs: Int = 120
    ) -> ExercisePhase {
        var displayPhase = phase

        switch phase {
        case .standing, .top, .completed, .idle, .setup:
            if isMovingDown && !isTop {
                phase = .descending
                descentStartedAtMs = timestampMs
                sawBottom = false
                displayPhase = .descending
            } else {
                phase = isTop ? .standing : phase
                displayPhase = phase
            }

        case .descending, .lowering:
            if stableBottom(timestampMs: timestampMs, isBottom: isBottom, stabilityMs: bottomStabilityMs) {
                phase = .bottom
                sawBottom = true
                lastDescentDurationMs = descentStartedAtMs.map { timestampMs - $0 }
                displayPhase = .bottom
            } else if isMovingUp {
                phase = .ascending
                lastDescentDurationMs = descentStartedAtMs.map { timestampMs - $0 }
                displayPhase = .ascending
            } else {
                displayPhase = .descending
            }

        case .bottom:
            if isMovingUp {
                phase = .ascending
                bottomCandidateSinceMs = nil
                displayPhase = .ascending
            } else {
                displayPhase = .bottom
            }

        case .ascending, .pressing:
            if isTop {
                if sawBottom {
                    repCount += 1
                }
                phase = .standing
                sawBottom = false
                displayPhase = .completed
            } else {
                displayPhase = .ascending
            }

        case .holding, .overhead:
            displayPhase = phase
        }

        return displayPhase
    }

    private mutating func stableBottom(timestampMs: Int, isBottom: Bool, stabilityMs: Int) -> Bool {
        guard isBottom else {
            bottomCandidateSinceMs = nil
            return false
        }
        if bottomCandidateSinceMs == nil {
            bottomCandidateSinceMs = timestampMs
        }
        return timestampMs - (bottomCandidateSinceMs ?? timestampMs) >= stabilityMs
    }
}
