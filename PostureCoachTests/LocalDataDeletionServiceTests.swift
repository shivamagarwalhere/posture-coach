import SwiftData
import XCTest
@testable import PostureCoach

final class LocalDataDeletionServiceTests: XCTestCase {
    func testDeletesAllLocalRecords() throws {
        let container = try ModelContainer(
            for: UserCalibration.self,
            ExerciseCalibration.self,
            WorkoutSession.self,
            CueEventSummary.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        let calibration = UserCalibration(calibration: .conservativeDefault)
        let session = WorkoutSession(
            summary: LocalSessionSummary(
                date: Date(),
                exercise: "Squat",
                repCount: 3,
                cueCounts: ["Keep your feet planted.": 1],
                averageTempoSeconds: 2.4,
                durationSeconds: 60,
                rulesVersion: RulesVersion.current
            )
        )

        context.insert(calibration)
        context.insert(session)
        try context.save()

        LocalDataDeletionService.deleteAll(calibrations: [calibration], sessions: [session], in: context)
        try context.save()

        let remainingCalibrations = try context.fetch(FetchDescriptor<UserCalibration>())
        let remainingSessions = try context.fetch(FetchDescriptor<WorkoutSession>())

        XCTAssertTrue(remainingCalibrations.isEmpty)
        XCTAssertTrue(remainingSessions.isEmpty)
    }
}
