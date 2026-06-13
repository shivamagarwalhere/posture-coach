import Foundation
import SwiftData

enum LocalDataDeletionService {
    static func deleteCalibrations(_ calibrations: [UserCalibration], in context: ModelContext) {
        for calibration in calibrations {
            context.delete(calibration)
        }
    }

    static func deleteWorkoutSummaries(_ sessions: [WorkoutSession], in context: ModelContext) {
        for session in sessions {
            context.delete(session)
        }
    }

    static func deleteAll(calibrations: [UserCalibration], sessions: [WorkoutSession], in context: ModelContext) {
        deleteCalibrations(calibrations, in: context)
        deleteWorkoutSummaries(sessions, in: context)
    }

    static func deleteExerciseCalibrations(_ calibrations: [ExerciseCalibration], in context: ModelContext) {
        for calibration in calibrations {
            context.delete(calibration)
        }
    }
}
