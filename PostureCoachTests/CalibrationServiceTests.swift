import SwiftData
import XCTest
@testable import PostureCoach

final class CalibrationServiceTests: XCTestCase {
    func testLookupFallsBackToDefaultCalibration() {
        let snapshot = CalibrationService.calibration(for: ExerciseID.pushUp, viewMode: .side, stored: [])

        XCTAssertEqual(snapshot.source, .defaults)
        XCTAssertEqual(snapshot.exerciseId, ExerciseID.pushUp)
    }

    func testResetOneExercise() throws {
        let container = try ModelContainer(for: ExerciseCalibration.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = ModelContext(container)
        let pushup = ExerciseCalibration(snapshot: DefaultThresholdsProvider.defaultCalibration(exerciseId: ExerciseID.pushUp, viewMode: .side))
        let plank = ExerciseCalibration(snapshot: DefaultThresholdsProvider.defaultCalibration(exerciseId: ExerciseID.plank, viewMode: .side))
        context.insert(pushup)
        context.insert(plank)
        try context.save()

        CalibrationService.reset(exerciseId: ExerciseID.pushUp, in: [pushup, plank], context: context)
        try context.save()

        let remaining = try context.fetch(FetchDescriptor<ExerciseCalibration>())
        XCTAssertEqual(remaining.map(\.exerciseId), [ExerciseID.plank])
    }
}
