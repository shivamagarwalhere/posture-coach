import XCTest
@testable import PostureCoach

final class ExerciseRegistryTests: XCTestCase {
    func testRegistryContainsRequestedExercises() {
        let ids = Set(ExerciseRegistry.all.map(\.id))

        XCTAssertTrue(ids.contains(ExerciseID.squat))
        XCTAssertTrue(ids.contains(ExerciseID.pushUp))
        XCTAssertTrue(ids.contains(ExerciseID.plank))
        XCTAssertTrue(ids.contains(ExerciseID.lunge))
        XCTAssertTrue(ids.contains(ExerciseID.hipHinge))
        XCTAssertTrue(ids.contains(ExerciseID.overheadPress))
        XCTAssertTrue(ids.contains(ExerciseID.bicepsCurl))
    }

    func testEveryExerciseHasSetupInstructionsAndLimitations() {
        for exercise in ExerciseRegistry.all {
            XCTAssertFalse(exercise.setupInstructions.isEmpty, exercise.id)
            XCTAssertFalse(exercise.limitations.isEmpty, exercise.id)
            XCTAssertFalse(exercise.supportedViews.isEmpty, exercise.id)
            XCTAssertFalse(exercise.supportedAnalyzerIds.isEmpty, exercise.id)
        }
    }

    func testFactoryCreatesAnalyzersForSupportedViews() {
        for exercise in ExerciseRegistry.all {
            for viewMode in exercise.supportedViews {
                let analyzer = ExerciseAnalyzerFactory.makeAnalyzer(exerciseId: exercise.id, viewMode: viewMode, calibration: DefaultThresholdsProvider.defaultCalibration(exerciseId: exercise.id, viewMode: viewMode))
                XCTAssertNotNil(analyzer, "\(exercise.id) \(viewMode.rawValue)")
            }
        }
    }
}
