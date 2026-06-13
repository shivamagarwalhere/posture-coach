import XCTest
@testable import PostureCoach

final class TraceCoverageTests: XCTestCase {
    func testEverySupportedExerciseViewHasMinimumTraceCategories() {
        for exercise in ExerciseRegistry.all {
            for viewMode in exercise.supportedViews {
                let traces = PoseTraceLibrary.all.filter { $0.exerciseId == exercise.id && $0.viewMode == viewMode }
                let scenarios = Set(traces.map(\.scenario))

                XCTAssertTrue(scenarios.contains(.normal), "\(exercise.id) \(viewMode.rawValue)")
                XCTAssertTrue(scenarios.contains(.lowConfidence), "\(exercise.id) \(viewMode.rawValue)")
                XCTAssertTrue(scenarios.contains(.outOfFrame), "\(exercise.id) \(viewMode.rawValue)")
                XCTAssertTrue(scenarios.contains(.partialNoRep), "\(exercise.id) \(viewMode.rawValue)")
                XCTAssertTrue(scenarios.contains(.mainCue), "\(exercise.id) \(viewMode.rawValue)")
            }
        }
    }

    func testEveryCueCatalogEntryHasTraceCoverageOrManualOnlyMark() {
        let coveredCueIds = Set(PoseTraceLibrary.all.flatMap { trace in
            trace.expectedOutcomes.flatMap { $0.expectedCueIds }
        })
        let knownCueIds = coveredCueIds.union(PoseTraceLibrary.manualOnlyCueIds)

        for entry in CueCatalog.entries {
            XCTAssertTrue(knownCueIds.contains(entry.id), entry.id)
        }
    }

    func testTraceFramesAreMonotonicWithinEachTrace() {
        for trace in PoseTraceLibrary.all {
            let timestamps = trace.frames.map(\.timestampMs)
            XCTAssertEqual(timestamps, timestamps.sorted(), trace.id)
        }
    }

    func testReplayHarnessCreatesLocalMarkdownReport() {
        let trace = PoseTraceLibrary.all.first { $0.scenario == .normal }!

        let report = PoseReplayTestHarness.run(trace: trace)

        XCTAssertTrue(report.analyzerAvailable)
        XCTAssertTrue(report.markdown.contains(trace.id))
    }
}
