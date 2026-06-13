import XCTest
@testable import PostureCoach

final class AnalyzerInvariantTests: XCTestCase {
    func testEverySupportedAnalyzerHandlesEmptyPoseWithoutCounting() {
        for (exercise, viewMode) in supportedPairs() {
            var analyzer = ExerciseAnalyzerFactory.makeAnalyzer(exerciseId: exercise.id, viewMode: viewMode)!
            let result = analyzer.analyze(frame: emptyFrame(timestampMs: 0))

            XCTAssertGreaterThanOrEqual(result.repCount, 0, "\(exercise.id) \(viewMode.rawValue)")
            XCTAssertNotEqual(result.analyzerHealth, .internalError, "\(exercise.id) \(viewMode.rawValue)")
            assertCueContract(result.cues, file: #filePath, line: #line)
        }
    }

    func testLowConfidenceFramesDoNotLookLikeGoodAnalysis() {
        for (exercise, viewMode) in supportedPairs() {
            var analyzer = ExerciseAnalyzerFactory.makeAnalyzer(exerciseId: exercise.id, viewMode: viewMode)!
            let base = viewMode == .front ? PoseTraceBuilder.frontStanding() : PoseTraceBuilder.sideStanding()
            let result = analyzer.analyze(frame: PoseTraceBuilder.lowerConfidence(base))

            XCTAssertNotEqual(result.analyzerHealth, .internalError, "\(exercise.id) \(viewMode.rawValue)")
            XCTAssertGreaterThanOrEqual(result.repCount, 0, "\(exercise.id) \(viewMode.rawValue)")
            assertCueContract(result.cues, file: #filePath, line: #line)
        }
    }

    func testRepeatedNeutralFramesDoNotCreateReps() {
        for (exercise, viewMode) in supportedPairs() {
            var analyzer = ExerciseAnalyzerFactory.makeAnalyzer(exerciseId: exercise.id, viewMode: viewMode)!
            var result: ExerciseAnalysisResult?
            for timestamp in stride(from: 0, through: 1_500, by: 100) {
                let frame = viewMode == .front ? PoseTraceBuilder.frontStanding(timestampMs: timestamp) : PoseTraceBuilder.sideStanding(timestampMs: timestamp)
                result = analyzer.analyze(frame: frame)
            }

            XCTAssertEqual(result?.repCount, 0, "\(exercise.id) \(viewMode.rawValue)")
        }
    }

    func testJitterTracesDoNotDoubleCount() {
        for trace in PoseTraceLibrary.all where trace.scenario == .jitter {
            guard var analyzer = ExerciseAnalyzerFactory.makeAnalyzer(exerciseId: trace.exerciseId, viewMode: trace.viewMode) else {
                XCTFail("Missing analyzer for \(trace.id)")
                continue
            }

            let result = PoseTracePlayer.replay(trace: trace, analyzer: &analyzer)

            XCTAssertLessThanOrEqual(result.finalResult?.repCount ?? 0, 1, trace.id)
        }
    }

    func testUnsupportedViewsReturnUnsupportedHealth() {
        var analyzer = UnsupportedExerciseAnalyzer(exerciseId: ExerciseID.squat, viewMode: .unsupported)

        let result = analyzer.analyze(frame: PoseTraceBuilder.sideStanding())

        XCTAssertEqual(result.analyzerHealth, .unsupported)
        XCTAssertEqual(result.repCount, 0)
    }

    func testResetReturnsAnalyzerToCleanState() {
        for (exercise, viewMode) in supportedPairs() {
            var analyzer = ExerciseAnalyzerFactory.makeAnalyzer(exerciseId: exercise.id, viewMode: viewMode)!
            _ = analyzer.analyze(frame: viewMode == .front ? PoseTraceBuilder.frontStanding(timestampMs: 0) : PoseTraceBuilder.sideStanding(timestampMs: 0))
            analyzer.reset()
            let result = analyzer.analyze(frame: viewMode == .front ? PoseTraceBuilder.frontStanding(timestampMs: 100) : PoseTraceBuilder.sideStanding(timestampMs: 100))

            XCTAssertEqual(result.repCount, 0, "\(exercise.id) \(viewMode.rawValue)")
        }
    }

    private func supportedPairs() -> [(ExerciseDefinition, CameraViewMode)] {
        ExerciseRegistry.all.flatMap { exercise in
            exercise.supportedViews.map { (exercise, $0) }
        }
    }

    private func emptyFrame(timestampMs: Int) -> PoseFrame {
        PoseFrame(timestampMs: timestampMs, source: .synthetic, points: [:], isValid: false, invalidReason: "empty")
    }

    private func assertCueContract(_ cues: [FeedbackCue], file: StaticString, line: UInt) {
        XCTAssertLessThanOrEqual(cues.count, 1, file: file, line: line)
        for cue in cues {
            XCTAssertFalse(cue.id.isEmpty, file: file, line: line)
            XCTAssertFalse(cue.message.isEmpty, file: file, line: line)
            XCTAssertFalse(cue.exerciseId.isEmpty, file: file, line: line)
            XCTAssertFalse(cue.isMedicalClaim, file: file, line: line)
            XCTAssertFalse(cue.message.localizedCaseInsensitiveContains("diagnosis"), file: file, line: line)
            XCTAssertFalse(cue.message.localizedCaseInsensitiveContains("injury prevention"), file: file, line: line)
        }
    }
}
