import Foundation

enum ExerciseAnalyzerFactory {
    static func makeAnalyzer(
        exerciseId: String,
        viewMode: CameraViewMode,
        calibration: ExerciseCalibrationSnapshot? = nil
    ) -> (any ExerciseAnalyzer)? {
        let calibration = calibration ?? DefaultThresholdsProvider.defaultCalibration(exerciseId: exerciseId, viewMode: viewMode)
        switch (exerciseId, viewMode) {
        case (ExerciseID.squat, .side):
            return SquatAnalyzer(calibration: .conservativeDefault)
        case (ExerciseID.squat, .front):
            return SquatFrontAnalyzer(calibration: calibration)
        case (ExerciseID.pushUp, .side):
            return PushUpAnalyzer(calibration: calibration)
        case (ExerciseID.plank, .side):
            return PlankAnalyzer(calibration: calibration)
        case (ExerciseID.lunge, .side):
            return LungeSideAnalyzer(calibration: calibration)
        case (ExerciseID.hipHinge, .side):
            return HipHingeAnalyzer(calibration: calibration)
        case (ExerciseID.overheadPress, .front):
            return OverheadPressAnalyzer(calibration: calibration)
        case (ExerciseID.bicepsCurl, .side):
            return BicepsCurlAnalyzer(calibration: calibration)
        default:
            return UnsupportedExerciseAnalyzer(exerciseId: exerciseId, viewMode: viewMode)
        }
    }

    static func supports(exerciseId: String, viewMode: CameraViewMode) -> Bool {
        guard let definition = ExerciseRegistry.definition(for: exerciseId) else { return false }
        return definition.supports(viewMode)
    }
}

struct UnsupportedExerciseAnalyzer: ExerciseAnalyzer {
    let exerciseId: String
    let viewMode: CameraViewMode

    mutating func reset() {}

    mutating func analyze(frame: PoseFrame) -> ExerciseAnalysisResult {
        let exerciseName = ExerciseRegistry.definition(for: exerciseId)?.displayName ?? "Exercise"
        let message = "This exercise and camera view are not supported yet."
        let cue = FeedbackCue(
            id: "\(exerciseId)-unsupported-\(viewMode.rawValue)",
            exerciseId: exerciseId,
            message: message,
            severity: .info,
            priority: 100,
            createdAtMs: frame.timestampMs,
            userFacingCategory: "setup"
        )
        return ExerciseAnalysisResult(
            exerciseId: exerciseId,
            exercise: exerciseName,
            viewMode: viewMode,
            phase: .idle,
            repCount: 0,
            metrics: [:],
            cues: [cue],
            debugValues: [:],
            analyzerHealth: .unsupported,
            recommendedUserAction: message
        )
    }
}
