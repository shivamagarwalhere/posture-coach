import CoreGraphics
import XCTest
@testable import PostureCoach

final class SquatAnalyzerTests: XCTestCase {
    func testCountsCompletedRep() {
        var analyzer = SquatAnalyzer(calibration: .testCalibration)
        var result: ExerciseAnalysisResult?

        for frame in Self.fullRepFrames() {
            result = analyzer.analyze(frame: frame)
        }

        XCTAssertEqual(result?.repCount, 1)
        XCTAssertEqual(result?.phase, .completed)
    }

    func testShallowSquatCue() {
        var analyzer = SquatAnalyzer(calibration: .testCalibration)
        var cue: FeedbackCue?

        for frame in [
            Self.pose(timestamp: 0, hip: (0.50, 0.45), knee: (0.50, 0.70), ankle: (0.50, 0.95), shoulder: (0.50, 0.25)),
            Self.pose(timestamp: 250, hip: (0.45, 0.58), knee: (0.54, 0.70), ankle: (0.55, 0.95), shoulder: (0.45, 0.36)),
            Self.pose(timestamp: 500, hip: (0.41, 0.62), knee: (0.55, 0.70), ankle: (0.55, 0.95), shoulder: (0.41, 0.40)),
            Self.pose(timestamp: 850, hip: (0.41, 0.62), knee: (0.55, 0.70), ankle: (0.55, 0.95), shoulder: (0.41, 0.40)),
            Self.pose(timestamp: 1_200, hip: (0.41, 0.62), knee: (0.55, 0.70), ankle: (0.55, 0.95), shoulder: (0.41, 0.40)),
            Self.pose(timestamp: 1_550, hip: (0.41, 0.62), knee: (0.55, 0.70), ankle: (0.55, 0.95), shoulder: (0.41, 0.40))
        ] {
            cue = analyzer.analyze(frame: frame).cues.first
        }

        XCTAssertEqual(cue?.message, "Lower a little more if comfortable.")
    }

    func testExcessiveLeanCue() {
        var calibration = SquatCalibration.testCalibration
        calibration.comfortableBottomTorsoLean = 5
        var analyzer = SquatAnalyzer(calibration: calibration)
        var cue: FeedbackCue?

        for frame in [
            Self.pose(timestamp: 0, hip: (0.50, 0.45), knee: (0.50, 0.70), ankle: (0.50, 0.95), shoulder: (0.50, 0.25)),
            Self.pose(timestamp: 200, hip: (0.46, 0.56), knee: (0.53, 0.70), ankle: (0.54, 0.95), shoulder: (0.25, 0.36)),
            Self.pose(timestamp: 500, hip: (0.42, 0.65), knee: (0.55, 0.70), ankle: (0.55, 0.95), shoulder: (0.21, 0.45))
        ] {
            cue = analyzer.analyze(frame: frame).cues.first
        }

        XCTAssertEqual(cue?.message, "Keep your chest slightly taller.")
    }

    func testUncontrolledDescentCue() {
        var analyzer = SquatAnalyzer(calibration: .testCalibration)
        var cue: FeedbackCue?

        for frame in [
            Self.pose(timestamp: 0, hip: (0.50, 0.45), knee: (0.50, 0.70), ankle: (0.50, 0.95), shoulder: (0.50, 0.25)),
            Self.pose(timestamp: 150, hip: (0.42, 0.65), knee: (0.55, 0.70), ankle: (0.55, 0.95), shoulder: (0.42, 0.43)),
            Self.pose(timestamp: 250, hip: (0.35, 0.72), knee: (0.55, 0.70), ankle: (0.55, 0.95), shoulder: (0.35, 0.50)),
            Self.pose(timestamp: 600, hip: (0.35, 0.72), knee: (0.55, 0.70), ankle: (0.55, 0.95), shoulder: (0.35, 0.50)),
            Self.pose(timestamp: 950, hip: (0.35, 0.72), knee: (0.55, 0.70), ankle: (0.55, 0.95), shoulder: (0.35, 0.50))
        ] {
            cue = analyzer.analyze(frame: frame).cues.first
        }

        XCTAssertEqual(cue?.message, "Slow down the lowering phase.")
    }

    func testFootMovementCue() {
        var analyzer = SquatAnalyzer(calibration: .testCalibration)
        var cue: FeedbackCue?

        for frame in [
            Self.pose(timestamp: 0, hip: (0.50, 0.45), knee: (0.50, 0.70), ankle: (0.50, 0.95), shoulder: (0.50, 0.25)),
            Self.pose(timestamp: 350, hip: (0.50, 0.45), knee: (0.50, 0.70), ankle: (0.50, 0.95), shoulder: (0.50, 0.25), heel: (0.55, 0.98), footIndex: (0.72, 0.98)),
            Self.pose(timestamp: 700, hip: (0.50, 0.45), knee: (0.50, 0.70), ankle: (0.50, 0.95), shoulder: (0.50, 0.25), heel: (0.55, 0.98), footIndex: (0.72, 0.98))
        ] {
            cue = analyzer.analyze(frame: frame).cues.first
        }

        XCTAssertEqual(cue?.message, "Keep your feet planted.")
    }

    func testIncompleteLockoutCue() {
        var analyzer = SquatAnalyzer(calibration: .testCalibration)
        var cue: FeedbackCue?

        for frame in Self.incompleteLockoutFrames() {
            cue = analyzer.analyze(frame: frame).cues.first
        }

        XCTAssertEqual(cue?.message, "Stand fully tall before the next rep.")
    }

    func testUserLeavingFrameMidRepDoesNotCountRep() {
        var analyzer = SquatAnalyzer(calibration: .testCalibration)
        var result: ExerciseAnalysisResult?

        let frames = [
            Self.pose(timestamp: 0, hip: (0.50, 0.45), knee: (0.50, 0.70), ankle: (0.50, 0.95), shoulder: (0.50, 0.25)),
            Self.pose(timestamp: 250, hip: (0.42, 0.65), knee: (0.55, 0.70), ankle: (0.55, 0.95), shoulder: (0.42, 0.43))
        ] + (0..<6).map { PoseFrame(timestampMs: 300 + $0 * 100, source: .synthetic, points: [:], isValid: false) }

        for frame in frames {
            result = analyzer.analyze(frame: frame)
        }

        XCTAssertEqual(result?.repCount, 0)
        XCTAssertEqual(result?.cues.first?.message, "Move fully into frame.")
    }

    func testLowConfidenceLandmarksEmitMoveIntoFrame() {
        var analyzer = SquatAnalyzer(calibration: .testCalibration)

        let result = analyzer.analyze(
            frame: Self.pose(
                timestamp: 0,
                hip: (0.50, 0.45),
                knee: (0.50, 0.70),
                ankle: (0.50, 0.95),
                shoulder: (0.50, 0.25),
                confidence: 0.1
            )
        )

        XCTAssertEqual(result.cues.first?.message, "Move fully into frame.")
    }

    func testJitterAroundBottomDoesNotDoubleCount() {
        var analyzer = SquatAnalyzer(calibration: .testCalibration)
        var result: ExerciseAnalysisResult?

        for frame in Self.jitterFrames() {
            result = analyzer.analyze(frame: frame)
        }

        XCTAssertEqual(result?.repCount, 1)
    }

    private static func fullRepFrames() -> [PoseFrame] {
        [
            pose(timestamp: 0, hip: (0.50, 0.45), knee: (0.50, 0.70), ankle: (0.50, 0.95), shoulder: (0.50, 0.25)),
            pose(timestamp: 300, hip: (0.46, 0.55), knee: (0.52, 0.70), ankle: (0.50, 0.95), shoulder: (0.46, 0.33)),
            pose(timestamp: 700, hip: (0.40, 0.65), knee: (0.54, 0.70), ankle: (0.52, 0.95), shoulder: (0.40, 0.43)),
            pose(timestamp: 1_000, hip: (0.35, 0.72), knee: (0.55, 0.70), ankle: (0.55, 0.95), shoulder: (0.35, 0.50)),
            pose(timestamp: 1_300, hip: (0.40, 0.65), knee: (0.54, 0.70), ankle: (0.52, 0.95), shoulder: (0.40, 0.43)),
            pose(timestamp: 1_700, hip: (0.46, 0.55), knee: (0.52, 0.70), ankle: (0.50, 0.95), shoulder: (0.46, 0.33)),
            pose(timestamp: 2_100, hip: (0.50, 0.45), knee: (0.50, 0.70), ankle: (0.50, 0.95), shoulder: (0.50, 0.25))
        ]
    }

    private static func incompleteLockoutFrames() -> [PoseFrame] {
        [
            pose(timestamp: 0, hip: (0.50, 0.45), knee: (0.50, 0.70), ankle: (0.50, 0.95), shoulder: (0.50, 0.25)),
            pose(timestamp: 300, hip: (0.46, 0.55), knee: (0.52, 0.70), ankle: (0.50, 0.95), shoulder: (0.46, 0.33)),
            pose(timestamp: 700, hip: (0.40, 0.65), knee: (0.54, 0.70), ankle: (0.52, 0.95), shoulder: (0.40, 0.43)),
            pose(timestamp: 1_000, hip: (0.35, 0.72), knee: (0.55, 0.70), ankle: (0.55, 0.95), shoulder: (0.35, 0.50)),
            pose(timestamp: 1_300, hip: (0.40, 0.65), knee: (0.54, 0.70), ankle: (0.52, 0.95), shoulder: (0.40, 0.43)),
            pose(timestamp: 1_700, hip: (0.46, 0.55), knee: (0.52, 0.70), ankle: (0.50, 0.95), shoulder: (0.46, 0.33)),
            pose(timestamp: 2_100, hip: (0.48, 0.46), knee: (0.50, 0.70), ankle: (0.58, 0.90), shoulder: (0.48, 0.26)),
            pose(timestamp: 2_450, hip: (0.48, 0.46), knee: (0.50, 0.70), ankle: (0.58, 0.90), shoulder: (0.48, 0.26))
        ]
    }

    private static func jitterFrames() -> [PoseFrame] {
        [
            pose(timestamp: 0, hip: (0.50, 0.45), knee: (0.50, 0.70), ankle: (0.50, 0.95), shoulder: (0.50, 0.25)),
            pose(timestamp: 300, hip: (0.46, 0.55), knee: (0.52, 0.70), ankle: (0.50, 0.95), shoulder: (0.46, 0.33)),
            pose(timestamp: 650, hip: (0.40, 0.66), knee: (0.55, 0.70), ankle: (0.55, 0.95), shoulder: (0.40, 0.44)),
            pose(timestamp: 780, hip: (0.405, 0.655), knee: (0.55, 0.70), ankle: (0.55, 0.95), shoulder: (0.405, 0.435)),
            pose(timestamp: 950, hip: (0.35, 0.72), knee: (0.55, 0.70), ankle: (0.55, 0.95), shoulder: (0.35, 0.50)),
            pose(timestamp: 1_120, hip: (0.36, 0.71), knee: (0.55, 0.70), ankle: (0.55, 0.95), shoulder: (0.36, 0.49)),
            pose(timestamp: 1_400, hip: (0.42, 0.62), knee: (0.54, 0.70), ankle: (0.52, 0.95), shoulder: (0.42, 0.40)),
            pose(timestamp: 1_800, hip: (0.50, 0.45), knee: (0.50, 0.70), ankle: (0.50, 0.95), shoulder: (0.50, 0.25))
        ]
    }

    private static func pose(
        timestamp: Int,
        hip: (Double, Double),
        knee: (Double, Double),
        ankle: (Double, Double),
        shoulder: (Double, Double),
        heel: (Double, Double) = (0.46, 0.98),
        footIndex: (Double, Double) = (0.58, 0.98),
        confidence: Double = 1
    ) -> PoseFrame {
        var points: [BodyLandmark: PosePoint] = [:]
        points[.leftShoulder] = PosePoint(landmark: .leftShoulder, x: shoulder.0, y: shoulder.1, visibility: confidence, presence: confidence)
        points[.leftHip] = PosePoint(landmark: .leftHip, x: hip.0, y: hip.1, visibility: confidence, presence: confidence)
        points[.leftKnee] = PosePoint(landmark: .leftKnee, x: knee.0, y: knee.1, visibility: confidence, presence: confidence)
        points[.leftAnkle] = PosePoint(landmark: .leftAnkle, x: ankle.0, y: ankle.1, visibility: confidence, presence: confidence)
        points[.leftHeel] = PosePoint(landmark: .leftHeel, x: heel.0, y: heel.1, visibility: confidence, presence: confidence)
        points[.leftFootIndex] = PosePoint(landmark: .leftFootIndex, x: footIndex.0, y: footIndex.1, visibility: confidence, presence: confidence)
        return PoseFrame(timestampMs: timestamp, source: .synthetic, points: points)
    }
}

private extension SquatCalibration {
    static var testCalibration: SquatCalibration {
        SquatCalibration(
            createdAt: Date(timeIntervalSince1970: 0),
            isDefault: false,
            standingHipY: 0.45,
            standingKneeAngle: 172,
            standingTorsoLean: 0,
            standingFootHeel: CGPoint(x: 0.46, y: 0.98),
            standingFootIndex: CGPoint(x: 0.58, y: 0.98),
            torsoLength: 0.20,
            comfortableBottomDepth: 0.05,
            comfortableBottomTorsoLean: 15,
            appVersion: "test",
            rulesVersion: RulesVersion.current
        )
    }
}
