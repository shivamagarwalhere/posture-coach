import Foundation
import SwiftData

enum CalibrationSource: String, Codable {
    case userCalibrated
    case defaults
    case importedFixture
}

struct ExerciseCalibrationSnapshot: Equatable {
    var exerciseId: String
    var viewMode: CameraViewMode
    var createdAt: Date
    var updatedAt: Date
    var appVersion: String
    var rulesVersion: String
    var modelVersion: String
    var source: CalibrationSource
    var baselineMetrics: [String: Double]
    var comfortRangeMetrics: [String: Double]
    var notes: String?

    var isDefault: Bool {
        source == .defaults
    }
}

@Model
final class ExerciseCalibration {
    var exerciseId: String
    var viewModeRawValue: String
    var createdAt: Date
    var updatedAt: Date
    var appVersion: String
    var rulesVersion: String
    var modelVersion: String
    var sourceRawValue: String
    var baselineMetricsData: Data
    var comfortRangeMetricsData: Data
    var notes: String?

    init(snapshot: ExerciseCalibrationSnapshot) {
        self.exerciseId = snapshot.exerciseId
        self.viewModeRawValue = snapshot.viewMode.rawValue
        self.createdAt = snapshot.createdAt
        self.updatedAt = snapshot.updatedAt
        self.appVersion = snapshot.appVersion
        self.rulesVersion = snapshot.rulesVersion
        self.modelVersion = snapshot.modelVersion
        self.sourceRawValue = snapshot.source.rawValue
        self.baselineMetricsData = Self.encode(snapshot.baselineMetrics)
        self.comfortRangeMetricsData = Self.encode(snapshot.comfortRangeMetrics)
        self.notes = snapshot.notes
    }

    func snapshot() -> ExerciseCalibrationSnapshot {
        ExerciseCalibrationSnapshot(
            exerciseId: exerciseId,
            viewMode: CameraViewMode(rawValue: viewModeRawValue) ?? .unsupported,
            createdAt: createdAt,
            updatedAt: updatedAt,
            appVersion: appVersion,
            rulesVersion: rulesVersion,
            modelVersion: modelVersion,
            source: CalibrationSource(rawValue: sourceRawValue) ?? .defaults,
            baselineMetrics: Self.decode(baselineMetricsData),
            comfortRangeMetrics: Self.decode(comfortRangeMetricsData),
            notes: notes
        )
    }

    private static func encode(_ dictionary: [String: Double]) -> Data {
        (try? JSONEncoder().encode(dictionary)) ?? Data()
    }

    private static func decode(_ data: Data) -> [String: Double] {
        (try? JSONDecoder().decode([String: Double].self, from: data)) ?? [:]
    }
}

enum DefaultThresholdsProvider {
    static func defaultCalibration(exerciseId: String, viewMode: CameraViewMode) -> ExerciseCalibrationSnapshot {
        let manifest = ModelManifestLoader.load()
        let now = Date()
        return ExerciseCalibrationSnapshot(
            exerciseId: exerciseId,
            viewMode: viewMode,
            createdAt: now,
            updatedAt: now,
            appVersion: AppBuildInfo.appVersion,
            rulesVersion: RulesVersion.current,
            modelVersion: manifest.modelVersion,
            source: .defaults,
            baselineMetrics: baselineMetrics(exerciseId: exerciseId, viewMode: viewMode),
            comfortRangeMetrics: comfortMetrics(exerciseId: exerciseId, viewMode: viewMode),
            notes: "Conservative local defaults."
        )
    }

    private static func baselineMetrics(exerciseId: String, viewMode: CameraViewMode) -> [String: Double] {
        switch exerciseId {
        case ExerciseID.pushUp:
            return ["topElbowAngle": 160, "bottomElbowAngle": 95, "bodyLineTolerance": 0.10]
        case ExerciseID.plank:
            return ["bodyLineTolerance": 0.10, "shoulderStackTolerance": 0.18]
        case ExerciseID.lunge:
            return ["standingKneeAngle": 165, "bottomFrontKneeAngle": 105, "torsoLean": 12]
        case ExerciseID.hipHinge:
            return ["standingHipAngle": 170, "bottomHipAngle": 115, "maxKneeBend": 35]
        case ExerciseID.overheadPress:
            return ["startElbowAngle": 80, "topElbowAngle": 155, "symmetryTolerance": 0.18]
        case ExerciseID.bicepsCurl:
            return ["startElbowAngle": 155, "topElbowAngle": 55, "shoulderDriftTolerance": 0.12]
        default:
            return ["standingKneeAngle": 170, "bottomKneeAngle": 105, "torsoLean": 20]
        }
    }

    private static func comfortMetrics(exerciseId: String, viewMode: CameraViewMode) -> [String: Double] {
        switch exerciseId {
        case ExerciseID.plank:
            return ["holdCueIntervalMs": 10_000]
        case ExerciseID.overheadPress:
            return ["topTolerance": 18, "driftTolerance": 0.20]
        default:
            return ["fastDescentMs": 650, "footMovementTolerance": 0.12]
        }
    }
}

enum CalibrationService {
    static func calibration(
        for exerciseId: String,
        viewMode: CameraViewMode,
        stored: [ExerciseCalibration]
    ) -> ExerciseCalibrationSnapshot {
        stored
            .map { $0.snapshot() }
            .filter { $0.exerciseId == exerciseId && $0.viewMode == viewMode }
            .sorted { $0.updatedAt > $1.updatedAt }
            .first ?? DefaultThresholdsProvider.defaultCalibration(exerciseId: exerciseId, viewMode: viewMode)
    }

    static func save(_ snapshot: ExerciseCalibrationSnapshot, in context: ModelContext) {
        context.insert(ExerciseCalibration(snapshot: snapshot))
    }

    static func reset(exerciseId: String, in calibrations: [ExerciseCalibration], context: ModelContext) {
        for calibration in calibrations where calibration.exerciseId == exerciseId {
            context.delete(calibration)
        }
    }

    static func resetAll(_ calibrations: [ExerciseCalibration], context: ModelContext) {
        for calibration in calibrations {
            context.delete(calibration)
        }
    }
}
