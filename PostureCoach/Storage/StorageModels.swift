import CoreGraphics
import Foundation
import SwiftData

struct LocalSessionSummary: Equatable {
    var date: Date
    var startedAt: Date
    var endedAt: Date
    var exerciseId: String
    var exercise: String
    var viewMode: CameraViewMode
    var repCount: Int?
    var holdDurationMs: Int?
    var cueCounts: [String: Int]
    var averageTempoSeconds: Double?
    var durationSeconds: Double?
    var calibrationSource: CalibrationSource
    var rulesVersion: String
    var modelVersion: String
    var appVersion: String
    var createdLocallyOnly: Bool

    init(
        date: Date,
        startedAt: Date? = nil,
        endedAt: Date? = nil,
        exerciseId: String = ExerciseID.squat,
        exercise: String,
        viewMode: CameraViewMode = .side,
        repCount: Int? = 0,
        holdDurationMs: Int? = nil,
        cueCounts: [String: Int],
        averageTempoSeconds: Double?,
        durationSeconds: Double?,
        calibrationSource: CalibrationSource = .defaults,
        rulesVersion: String,
        modelVersion: String = ModelManifestLoader.load().modelVersion,
        appVersion: String = AppBuildInfo.appVersion,
        createdLocallyOnly: Bool = true
    ) {
        self.date = date
        self.startedAt = startedAt ?? date
        self.endedAt = endedAt ?? date
        self.exerciseId = exerciseId
        self.exercise = exercise
        self.viewMode = viewMode
        self.repCount = repCount
        self.holdDurationMs = holdDurationMs
        self.cueCounts = cueCounts
        self.averageTempoSeconds = averageTempoSeconds
        self.durationSeconds = durationSeconds
        self.calibrationSource = calibrationSource
        self.rulesVersion = rulesVersion
        self.modelVersion = modelVersion
        self.appVersion = appVersion
        self.createdLocallyOnly = createdLocallyOnly
    }
}

@Model
final class UserCalibration {
    var createdAt: Date
    var exercise: String
    var isDefault: Bool
    var standingHipY: Double
    var standingKneeAngle: Double
    var standingTorsoLean: Double
    var standingHeelX: Double
    var standingHeelY: Double
    var standingFootIndexX: Double
    var standingFootIndexY: Double
    var torsoLength: Double
    var comfortableBottomDepth: Double
    var comfortableBottomTorsoLean: Double
    var appVersion: String
    var rulesVersion: String

    init(exercise: String = "Squat", calibration: SquatCalibration) {
        self.createdAt = calibration.createdAt
        self.exercise = exercise
        self.isDefault = calibration.isDefault
        self.standingHipY = calibration.standingHipY
        self.standingKneeAngle = calibration.standingKneeAngle
        self.standingTorsoLean = calibration.standingTorsoLean
        self.standingHeelX = calibration.standingFootHeel.x
        self.standingHeelY = calibration.standingFootHeel.y
        self.standingFootIndexX = calibration.standingFootIndex.x
        self.standingFootIndexY = calibration.standingFootIndex.y
        self.torsoLength = calibration.torsoLength
        self.comfortableBottomDepth = calibration.comfortableBottomDepth
        self.comfortableBottomTorsoLean = calibration.comfortableBottomTorsoLean
        self.appVersion = calibration.appVersion
        self.rulesVersion = calibration.rulesVersion
    }

    func squatCalibration() -> SquatCalibration {
        SquatCalibration(
            createdAt: createdAt,
            isDefault: isDefault,
            standingHipY: standingHipY,
            standingKneeAngle: standingKneeAngle,
            standingTorsoLean: standingTorsoLean,
            standingFootHeel: CGPoint(x: standingHeelX, y: standingHeelY),
            standingFootIndex: CGPoint(x: standingFootIndexX, y: standingFootIndexY),
            torsoLength: torsoLength,
            comfortableBottomDepth: comfortableBottomDepth,
            comfortableBottomTorsoLean: comfortableBottomTorsoLean,
            appVersion: appVersion,
            rulesVersion: rulesVersion
        )
    }
}

@Model
final class WorkoutSession {
    @Attribute(.unique) var id: UUID
    var date: Date
    var exerciseId: String
    var exercise: String
    var viewModeRawValue: String
    var startedAt: Date
    var endedAt: Date
    var durationMs: Int
    var repCount: Int?
    var holdDurationMs: Int?
    var averageTempoSeconds: Double?
    var durationSeconds: Double?
    var calibrationSourceRawValue: String
    var rulesVersion: String
    var modelVersion: String
    var appVersion: String
    var createdLocallyOnly: Bool
    @Relationship(deleteRule: .cascade) var cueSummaries: [CueEventSummary]

    init(summary: LocalSessionSummary) {
        self.id = UUID()
        self.date = summary.date
        self.exerciseId = summary.exerciseId
        self.exercise = summary.exercise
        self.viewModeRawValue = summary.viewMode.rawValue
        self.startedAt = summary.startedAt
        self.endedAt = summary.endedAt
        self.durationMs = Int((summary.durationSeconds ?? summary.endedAt.timeIntervalSince(summary.startedAt)) * 1_000)
        self.repCount = summary.repCount
        self.holdDurationMs = summary.holdDurationMs
        self.averageTempoSeconds = summary.averageTempoSeconds
        self.durationSeconds = summary.durationSeconds
        self.calibrationSourceRawValue = summary.calibrationSource.rawValue
        self.rulesVersion = summary.rulesVersion
        self.modelVersion = summary.modelVersion
        self.appVersion = summary.appVersion
        self.createdLocallyOnly = summary.createdLocallyOnly
        self.cueSummaries = summary.cueCounts.map { cueID, count in
            CueEventSummary(cueID: cueID, message: cueID, count: count, severityRawValue: FeedbackSeverity.info.rawValue, bodyRegion: nil, exerciseId: summary.exerciseId)
        }
    }
}

@Model
final class CueEventSummary {
    var cueID: String
    var message: String
    var count: Int
    var severityRawValue: Int
    var bodyRegion: String?
    var exerciseId: String

    init(cueID: String, message: String, count: Int, severityRawValue: Int, bodyRegion: String? = nil, exerciseId: String = ExerciseID.squat) {
        self.cueID = cueID
        self.message = message
        self.count = count
        self.severityRawValue = severityRawValue
        self.bodyRegion = bodyRegion
        self.exerciseId = exerciseId
    }
}
