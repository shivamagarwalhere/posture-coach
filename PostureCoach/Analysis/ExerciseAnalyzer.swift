import Foundation

enum ExercisePhase: String, Codable {
    case idle
    case standing
    case setup
    case top
    case pressing
    case overhead
    case lowering
    case holding
    case descending
    case bottom
    case ascending
    case completed
}

enum AnalyzerHealth: String, Codable, Equatable {
    case ready
    case noPose
    case lowConfidence
    case wrongView
    case calibrationRecommended
    case calibrationRequired
    case outOfFrame
    case unsupported
    case internalError
}

struct ConfidenceSummary: Equatable {
    var averageConfidence: Double
    var lowConfidenceLandmarkCount: Int
    var requiredLandmarkCount: Int

    static let empty = ConfidenceSummary(
        averageConfidence: 0,
        lowConfidenceLandmarkCount: 0,
        requiredLandmarkCount: 0
    )
}

enum FeedbackSeverity: Int, Codable, Comparable {
    case info = 0
    case warning = 1
    case critical = 2

    static func < (lhs: FeedbackSeverity, rhs: FeedbackSeverity) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

struct FeedbackCue: Identifiable, Equatable {
    let id: String
    let exerciseId: String
    let message: String
    let severity: FeedbackSeverity
    let priority: Int
    let bodyRegion: String?
    let phase: ExercisePhase?
    let createdAtMs: Int
    let expiresAtMs: Int?
    let debugReason: String?
    let userFacingCategory: String
    let isMedicalClaim: Bool

    init(
        id: String,
        exerciseId: String = ExerciseID.squat,
        message: String,
        severity: FeedbackSeverity,
        priority: Int = 0,
        bodyRegion: String? = nil,
        phase: ExercisePhase? = nil,
        createdAtMs: Int,
        expiresAtMs: Int? = nil,
        debugReason: String? = nil,
        userFacingCategory: String = "movement",
        isMedicalClaim: Bool = false
    ) {
        self.id = id
        self.exerciseId = exerciseId
        self.message = message
        self.severity = severity
        self.priority = priority
        self.bodyRegion = bodyRegion
        self.phase = phase
        self.createdAtMs = createdAtMs
        self.expiresAtMs = expiresAtMs
        self.debugReason = debugReason
        self.userFacingCategory = userFacingCategory
        self.isMedicalClaim = isMedicalClaim
    }
}

struct ExerciseAnalysisResult: Equatable {
    let exerciseId: String
    let exercise: String
    let viewMode: CameraViewMode
    let phase: ExercisePhase
    let repCount: Int
    let holdDurationMs: Int?
    let metrics: [String: Double]
    let cues: [FeedbackCue]
    let debugValues: [String: Double]
    let analyzerHealth: AnalyzerHealth
    let confidenceSummary: ConfidenceSummary
    let recommendedUserAction: String?

    init(
        exerciseId: String = ExerciseID.squat,
        exercise: String,
        viewMode: CameraViewMode = .side,
        phase: ExercisePhase,
        repCount: Int,
        holdDurationMs: Int? = nil,
        metrics: [String: Double],
        cues: [FeedbackCue],
        debugValues: [String: Double],
        analyzerHealth: AnalyzerHealth = .ready,
        confidenceSummary: ConfidenceSummary = .empty,
        recommendedUserAction: String? = nil
    ) {
        self.exerciseId = exerciseId
        self.exercise = exercise
        self.viewMode = viewMode
        self.phase = phase
        self.repCount = repCount
        self.holdDurationMs = holdDurationMs
        self.metrics = metrics
        self.cues = cues
        self.debugValues = debugValues
        self.analyzerHealth = analyzerHealth
        self.confidenceSummary = confidenceSummary
        self.recommendedUserAction = recommendedUserAction
    }
}

protocol ExerciseAnalyzer {
    mutating func reset()
    mutating func analyze(frame: PoseFrame) -> ExerciseAnalysisResult
}
