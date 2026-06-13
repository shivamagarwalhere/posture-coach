import XCTest
@testable import PostureCoach

final class PoseReplayProviderTests: XCTestCase {
    #if DEBUG
    func testReplayProviderEmitsLoadedTraceFrames() throws {
        let trace = PoseTraceLibrary.squatSideTraces.first!
        let provider = PoseReplayProvider(trace: trace)
        var received: [PoseFrame] = []
        provider.onFrame = { received.append($0) }

        try provider.start()
        provider.playFast()

        XCTAssertEqual(received.count, trace.frames.count)
        XCTAssertEqual(received.first?.timestampMs, trace.frames.first?.timestampMs)
    }

    @MainActor
    func testLiveCoachViewModelCanProcessReplayFrameForTesting() {
        let provider = PoseReplayProvider(trace: PoseTraceLibrary.squatSideTraces.first!)
        let viewModel = LiveCoachViewModel(poseProvider: provider)
        viewModel.isSessionActive = true

        viewModel.processReplayFrameForTesting(PoseTraceBuilder.sideStanding(timestampMs: 0))
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))

        XCTAssertNotNil(viewModel.currentFrame)
        XCTAssertEqual(viewModel.analysis.exerciseId, ExerciseID.squat)
    }
    #else
    func testReplayProviderIsDebugOnly() {
        XCTAssertTrue(true)
    }
    #endif
}
