import XCTest
@testable import PostureCoach

final class MultiExerciseAnalyzerTests: XCTestCase {
    func testFrontSquatKneeTrackingCue() {
        var analyzer = SquatFrontAnalyzer(calibration: DefaultThresholdsProvider.defaultCalibration(exerciseId: ExerciseID.squat, viewMode: .front))
        _ = analyzer.analyze(frame: PoseFixtureBuilder.standingFront(timestampMs: 0))
        var bad = PoseFixtureBuilder.standingFront(timestampMs: 400)
        bad.points[.leftKnee] = PosePoint(landmark: .leftKnee, x: 0.50, y: 0.72)
        bad.points[.rightKnee] = PosePoint(landmark: .rightKnee, x: 0.50, y: 0.72)
        _ = analyzer.analyze(frame: bad)
        bad.timestampMs = 800
        let result = analyzer.analyze(frame: bad)

        XCTAssertEqual(result.cues.first?.id, "squat-front-knee-tracking")
    }

    func testPushUpLowConfidence() {
        var analyzer = PushUpAnalyzer(calibration: DefaultThresholdsProvider.defaultCalibration(exerciseId: ExerciseID.pushUp, viewMode: .side))
        let result = analyzer.analyze(frame: PoseFixtureBuilder.lowConfidence(PoseFixtureBuilder.sideBody()))

        XCTAssertEqual(result.analyzerHealth, .outOfFrame)
    }

    func testPlankHoldDuration() {
        var analyzer = PlankAnalyzer(calibration: DefaultThresholdsProvider.defaultCalibration(exerciseId: ExerciseID.plank, viewMode: .side))
        _ = analyzer.analyze(frame: PoseFixtureBuilder.sideBody(timestampMs: 0))
        let result = analyzer.analyze(frame: PoseFixtureBuilder.sideBody(timestampMs: 5_000))

        XCTAssertEqual(result.holdDurationMs, 5_000)
    }

    func testLungeAnalyzerReturnsReadyForVisibleSideFrame() {
        var analyzer = LungeSideAnalyzer(calibration: DefaultThresholdsProvider.defaultCalibration(exerciseId: ExerciseID.lunge, viewMode: .side))
        let result = analyzer.analyze(frame: PoseFixtureBuilder.sideBody())

        XCTAssertEqual(result.analyzerHealth, .ready)
    }

    func testHipHingeAnalyzerReturnsReadyForVisibleSideFrame() {
        var analyzer = HipHingeAnalyzer(calibration: DefaultThresholdsProvider.defaultCalibration(exerciseId: ExerciseID.hipHinge, viewMode: .side))
        let result = analyzer.analyze(frame: PoseFixtureBuilder.sideBody())

        XCTAssertEqual(result.analyzerHealth, .ready)
    }

    func testOverheadPressLowConfidence() {
        var analyzer = OverheadPressAnalyzer(calibration: DefaultThresholdsProvider.defaultCalibration(exerciseId: ExerciseID.overheadPress, viewMode: .front))
        let result = analyzer.analyze(frame: PoseFixtureBuilder.lowConfidence(PoseFixtureBuilder.standingFront()))

        XCTAssertEqual(result.analyzerHealth, .outOfFrame)
    }

    func testBicepsCurlAnalyzerReturnsReadyForVisibleSideFrame() {
        var analyzer = BicepsCurlAnalyzer(calibration: DefaultThresholdsProvider.defaultCalibration(exerciseId: ExerciseID.bicepsCurl, viewMode: .side))
        let result = analyzer.analyze(frame: PoseFixtureBuilder.sideBody())

        XCTAssertEqual(result.analyzerHealth, .ready)
    }
}
