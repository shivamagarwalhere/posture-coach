import XCTest
@testable import PostureCoach

final class PoseTracePlayerTests: XCTestCase {
    func testFastReplaySortsFramesByTimestamp() {
        var analyzer = TimestampRecordingAnalyzer()
        let trace = unorderedTrace()

        let result = PoseTracePlayer.replay(trace: trace, analyzer: &analyzer, mode: .fast)
        let timestamps = result.results.compactMap { $0.debugValues["timestamp"] }

        XCTAssertEqual(timestamps, [0, 100, 200])
    }

    func testFrameByFrameReplayPreservesFrameOrder() {
        var analyzer = TimestampRecordingAnalyzer()
        let trace = unorderedTrace()

        let result = PoseTracePlayer.replay(trace: trace, analyzer: &analyzer, mode: .frameByFrame)
        let timestamps = result.results.compactMap { $0.debugValues["timestamp"] }

        XCTAssertEqual(timestamps, [200, 0, 100])
    }

    func testReplayReportsExpectationFailures() {
        var analyzer = TimestampRecordingAnalyzer()
        var builder = PoseTraceBuilder(id: "expectation-failure", exerciseId: ExerciseID.squat, viewMode: .side, scenario: .normal)
        builder.append(frame: PoseTraceBuilder.sideStanding(timestampMs: 0))
        builder.addExpectedOutcome(PoseTraceExpectedOutcome(expectedRepCount: 5))

        let result = PoseTracePlayer.replay(trace: builder.build(), analyzer: &analyzer)

        XCTAssertFalse(result.matchedExpectations)
        XCTAssertFalse(result.markdownReport.isEmpty)
    }

    private func unorderedTrace() -> PoseTrace {
        var builder = PoseTraceBuilder(id: "unordered", exerciseId: ExerciseID.squat, viewMode: .side, scenario: .timestampGap)
        builder.append(frame: PoseTraceBuilder.sideStanding(timestampMs: 200))
        builder.append(frame: PoseTraceBuilder.sideStanding(timestampMs: 0))
        builder.append(frame: PoseTraceBuilder.sideStanding(timestampMs: 100))
        return builder.build()
    }
}

private struct TimestampRecordingAnalyzer: ExerciseAnalyzer {
    private var count = 0

    mutating func reset() {
        count = 0
    }

    mutating func analyze(frame: PoseFrame) -> ExerciseAnalysisResult {
        count += 1
        return ExerciseAnalysisResult(
            exerciseId: ExerciseID.squat,
            exercise: "Replay",
            viewMode: .side,
            phase: .standing,
            repCount: 0,
            metrics: [:],
            cues: [],
            debugValues: ["timestamp": Double(frame.timestampMs), "count": Double(count)],
            analyzerHealth: .ready
        )
    }
}
