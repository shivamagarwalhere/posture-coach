import XCTest
@testable import PostureCoach

final class ViewModelStateTests: XCTestCase {
    #if DEBUG
    @MainActor
    func testCalibrationViewModelInitialState() {
        let viewModel = CalibrationViewModel(poseProvider: PoseReplayProvider())

        XCTAssertEqual(viewModel.step, .setup)
        XCTAssertNil(viewModel.completedCalibration)
        XCTAssertEqual(viewModel.squatSamplesCompleted, 0)
    }

    @MainActor
    func testCalibrationViewModelUsesDefaultCalibration() {
        let viewModel = CalibrationViewModel(poseProvider: PoseReplayProvider())

        viewModel.useDefaults()

        XCTAssertEqual(viewModel.step, .complete)
        XCTAssertEqual(viewModel.completedCalibration?.isDefault, true)
        XCTAssertEqual(viewModel.statusText, "Default squat calibration is ready.")
    }

    @MainActor
    func testLiveCoachViewModelStopWithoutStartReturnsNoSummary() {
        let provider = PoseReplayProvider(trace: PoseTraceLibrary.squatSideTraces.first!)
        let viewModel = LiveCoachViewModel(poseProvider: provider)
        viewModel.isSessionActive = true

        let summary = viewModel.stopSession()

        XCTAssertNil(summary)
        XCTAssertFalse(viewModel.isSessionActive)
    }

    @MainActor
    func testLiveCoachViewModelStopAfterStartCreatesLocalSummary() {
        let provider = PoseReplayProvider(trace: PoseTraceLibrary.squatSideTraces.first!)
        let viewModel = LiveCoachViewModel(poseProvider: provider)
        viewModel.markSessionStartedForTesting(at: Date(timeIntervalSince1970: 10))

        let summary = viewModel.stopSession()

        XCTAssertEqual(summary?.exerciseId, ExerciseID.squat)
        XCTAssertEqual(summary?.repCount, 0)
        XCTAssertNil(summary?.holdDurationMs)
        XCTAssertTrue(summary?.createdLocallyOnly == true)
    }
    #else
    func testDebugOnlyViewModelReplayTestsAreSkippedInRelease() {
        XCTAssertTrue(true)
    }
    #endif
}
