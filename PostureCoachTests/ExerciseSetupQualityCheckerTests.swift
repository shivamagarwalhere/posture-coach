import XCTest
@testable import PostureCoach

final class ExerciseSetupQualityCheckerTests: XCTestCase {
    func testReadyForFrontSquatFixture() {
        let exercise = ExerciseRegistry.definition(for: ExerciseID.squat)!

        let result = ExerciseSetupQualityChecker.evaluate(exercise: exercise, viewMode: .front, frame: PoseTraceBuilder.frontStanding())

        XCTAssertTrue(result.isReady)
        XCTAssertEqual(result.readiness, .ready)
    }

    func testMissingPoseSuggestsMovingIntoFrame() {
        let exercise = ExerciseRegistry.definition(for: ExerciseID.pushUp)!

        let result = ExerciseSetupQualityChecker.evaluate(exercise: exercise, viewMode: .side, frame: nil)

        XCTAssertFalse(result.isReady)
        XCTAssertEqual(result.userMessage, "Move fully into frame.")
    }

    func testReadySetupForEverySupportedView() {
        for exercise in ExerciseRegistry.all {
            for viewMode in exercise.supportedViews {
                let frame = viewMode == .front ? PoseTraceBuilder.frontStanding() : PoseTraceBuilder.sideStanding()

                let result = ExerciseSetupQualityChecker.evaluate(exercise: exercise, viewMode: viewMode, frame: frame)

                XCTAssertTrue(result.isReady, "\(exercise.id) \(viewMode.rawValue): \(result.userMessage)")
            }
        }
    }

    func testWrongSideViewNeedsAdjustment() {
        let exercise = ExerciseRegistry.definition(for: ExerciseID.pushUp)!
        var frame = PoseTraceBuilder.sideStanding()
        frame.points[.leftShoulder] = PosePoint(landmark: .leftShoulder, x: 0.25, y: 0.30)
        frame.points[.rightShoulder] = PosePoint(landmark: .rightShoulder, x: 0.75, y: 0.30)

        let result = ExerciseSetupQualityChecker.evaluate(exercise: exercise, viewMode: .side, frame: frame)

        XCTAssertEqual(result.readiness, .needsAdjustment)
        XCTAssertEqual(result.userMessage, "Rotate to a side view for this mode.")
    }

    func testWrongFrontViewNeedsAdjustment() {
        let exercise = ExerciseRegistry.definition(for: ExerciseID.overheadPress)!
        var frame = PoseTraceBuilder.frontStanding()
        frame.points[.leftShoulder] = PosePoint(landmark: .leftShoulder, x: 0.49, y: 0.25)
        frame.points[.rightShoulder] = PosePoint(landmark: .rightShoulder, x: 0.51, y: 0.25)

        let result = ExerciseSetupQualityChecker.evaluate(exercise: exercise, viewMode: .front, frame: frame)

        XCTAssertEqual(result.readiness, .needsAdjustment)
        XCTAssertEqual(result.userMessage, "Face the camera for this mode.")
    }

    func testMissingHandsIsNotReadyForPress() {
        let exercise = ExerciseRegistry.definition(for: ExerciseID.overheadPress)!
        let frame = PoseTraceBuilder.dropping([.leftWrist, .rightWrist], from: PoseTraceBuilder.frontStanding())

        let result = ExerciseSetupQualityChecker.evaluate(exercise: exercise, viewMode: .front, frame: frame)

        XCTAssertEqual(result.readiness, .notReady)
        XCTAssertEqual(result.userMessage, "Keep your hands visible in the frame.")
    }

    func testMissingFeetIsNotReadyForSquat() {
        let exercise = ExerciseRegistry.definition(for: ExerciseID.squat)!
        let frame = PoseTraceBuilder.dropping([.leftAnkle, .rightAnkle], from: PoseTraceBuilder.frontStanding())

        let result = ExerciseSetupQualityChecker.evaluate(exercise: exercise, viewMode: .front, frame: frame)

        XCTAssertEqual(result.readiness, .notReady)
        XCTAssertEqual(result.userMessage, "Keep your feet visible in the frame.")
    }

    func testLowConfidenceNeedsAdjustment() {
        let exercise = ExerciseRegistry.definition(for: ExerciseID.plank)!
        let frame = PoseTraceBuilder.lowerConfidence(PoseTraceBuilder.sideStanding(), confidence: 0.2)

        let result = ExerciseSetupQualityChecker.evaluate(exercise: exercise, viewMode: .side, frame: frame)

        XCTAssertEqual(result.readiness, .needsAdjustment)
        XCTAssertEqual(result.userMessage, "Improve lighting and keep the visible joints clear.")
    }

    func testTooFarNeedsAdjustment() {
        let exercise = ExerciseRegistry.definition(for: ExerciseID.squat)!
        let points = [
            BodyLandmark.leftShoulder: CGPoint(x: 0.48, y: 0.40),
            .rightShoulder: CGPoint(x: 0.52, y: 0.40),
            .leftHip: CGPoint(x: 0.49, y: 0.48),
            .rightHip: CGPoint(x: 0.51, y: 0.48),
            .leftKnee: CGPoint(x: 0.49, y: 0.56),
            .rightKnee: CGPoint(x: 0.51, y: 0.56),
            .leftAnkle: CGPoint(x: 0.49, y: 0.63),
            .rightAnkle: CGPoint(x: 0.51, y: 0.63)
        ]
        let frame = PoseTraceBuilder.frame(timestampMs: 0, points: points)

        let result = ExerciseSetupQualityChecker.evaluate(exercise: exercise, viewMode: .front, frame: frame)

        XCTAssertEqual(result.readiness, .needsAdjustment)
        XCTAssertEqual(result.userMessage, "Move closer so your full body is clear.")
    }

    func testTooCloseNeedsAdjustment() {
        let exercise = ExerciseRegistry.definition(for: ExerciseID.squat)!
        let points = [
            BodyLandmark.leftShoulder: CGPoint(x: 0.05, y: 0.01),
            .rightShoulder: CGPoint(x: 0.95, y: 0.01),
            .leftHip: CGPoint(x: 0.20, y: 0.45),
            .rightHip: CGPoint(x: 0.80, y: 0.45),
            .leftKnee: CGPoint(x: 0.25, y: 0.75),
            .rightKnee: CGPoint(x: 0.75, y: 0.75),
            .leftAnkle: CGPoint(x: 0.20, y: 0.99),
            .rightAnkle: CGPoint(x: 0.80, y: 0.99)
        ]
        let frame = PoseTraceBuilder.frame(timestampMs: 0, points: points)

        let result = ExerciseSetupQualityChecker.evaluate(exercise: exercise, viewMode: .front, frame: frame)

        XCTAssertEqual(result.readiness, .needsAdjustment)
        XCTAssertEqual(result.userMessage, "Step back so your full movement stays in frame.")
    }
}
