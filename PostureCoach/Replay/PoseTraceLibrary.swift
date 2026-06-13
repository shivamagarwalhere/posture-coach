import CoreGraphics
import Foundation

enum PoseTraceLibrary {
    static var all: [PoseTrace] {
        squatSideTraces
        + squatFrontTraces
        + pushUpSideTraces
        + plankSideTraces
        + lungeSideTraces
        + hipHingeSideTraces
        + overheadPressFrontTraces
        + bicepsCurlSideTraces
    }

    static var squatSideTraces: [PoseTrace] {
        [
            repTrace(id: "squat-side-normal", exerciseId: ExerciseID.squat, viewMode: .side, scenario: .normal, expectedCues: []),
            repTrace(id: "squat-side-shallow", exerciseId: ExerciseID.squat, viewMode: .side, scenario: .mainCue, expectedCues: ["shallow-squat"]),
            repTrace(id: "squat-side-torso-lean", exerciseId: ExerciseID.squat, viewMode: .side, scenario: .mainCue, expectedCues: ["excessive-torso-lean"]),
            repTrace(id: "squat-side-fast-descent", exerciseId: ExerciseID.squat, viewMode: .side, scenario: .mainCue, expectedCues: ["uncontrolled-descent"]),
            repTrace(id: "squat-side-foot-movement", exerciseId: ExerciseID.squat, viewMode: .side, scenario: .mainCue, expectedCues: ["foot-instability"]),
            repTrace(id: "squat-side-incomplete-lockout", exerciseId: ExerciseID.squat, viewMode: .side, scenario: .partialNoRep, expectedCues: ["incomplete-lockout"], expectedRepCount: 0),
            lowConfidenceTrace(id: "squat-side-low-confidence", exerciseId: ExerciseID.squat, viewMode: .side),
            outOfFrameTrace(id: "squat-side-user-leaves-frame", exerciseId: ExerciseID.squat, viewMode: .side),
            jitterTrace(id: "squat-side-jitter-bottom", exerciseId: ExerciseID.squat, viewMode: .side),
            jitterTrace(id: "squat-side-no-double-counting", exerciseId: ExerciseID.squat, viewMode: .side)
        ]
    }

    static var squatFrontTraces: [PoseTrace] {
        [
            frontTrace(id: "squat-front-normal", exerciseId: ExerciseID.squat, scenario: .normal, expectedCues: []),
            frontTrace(id: "squat-front-knees-tracking", exerciseId: ExerciseID.squat, scenario: .mainCue, expectedCues: ["squat-front-knee-tracking"]),
            frontTrace(id: "squat-front-hip-shift", exerciseId: ExerciseID.squat, scenario: .mainCue, expectedCues: ["squat-front-hip-shift"]),
            frontTrace(id: "squat-front-uneven-movement", exerciseId: ExerciseID.squat, scenario: .mainCue, expectedCues: ["squat-front-asymmetry"]),
            frontTrace(id: "squat-front-foot-movement", exerciseId: ExerciseID.squat, scenario: .mainCue, expectedCues: ["squat-front-foot-movement"]),
            frontTrace(id: "squat-front-partial-no-rep", exerciseId: ExerciseID.squat, scenario: .partialNoRep, expectedCues: [], expectedRepCount: 0),
            wrongViewTrace(id: "squat-front-wrong-side-view", exerciseId: ExerciseID.squat, viewMode: .front, expectedCues: ["squat-front-wrong-view"]),
            lowConfidenceTrace(id: "squat-front-low-confidence", exerciseId: ExerciseID.squat, viewMode: .front),
            outOfFrameTrace(id: "squat-front-user-leaves-frame", exerciseId: ExerciseID.squat, viewMode: .front),
            jitterTrace(id: "squat-front-no-double-counting", exerciseId: ExerciseID.squat, viewMode: .front)
        ]
    }

    static var pushUpSideTraces: [PoseTrace] {
        [
            repTrace(id: "push-up-side-normal", exerciseId: ExerciseID.pushUp, viewMode: .side, scenario: .normal, expectedCues: []),
            repTrace(id: "push-up-side-hip-sag", exerciseId: ExerciseID.pushUp, viewMode: .side, scenario: .mainCue, expectedCues: ["push-up-hip-sag"]),
            repTrace(id: "push-up-side-pike", exerciseId: ExerciseID.pushUp, viewMode: .side, scenario: .mainCue, expectedCues: ["push-up-pike"]),
            repTrace(id: "push-up-side-shallow", exerciseId: ExerciseID.pushUp, viewMode: .side, scenario: .mainCue, expectedCues: ["push-up-shallow"]),
            repTrace(id: "push-up-side-fast-descent", exerciseId: ExerciseID.pushUp, viewMode: .side, scenario: .mainCue, expectedCues: ["push-up-fast-descent"]),
            repTrace(id: "push-up-side-incomplete-top", exerciseId: ExerciseID.pushUp, viewMode: .side, scenario: .partialNoRep, expectedCues: ["push-up-incomplete-top"], expectedRepCount: 0),
            lowConfidenceTrace(id: "push-up-side-low-confidence", exerciseId: ExerciseID.pushUp, viewMode: .side),
            outOfFrameTrace(id: "push-up-side-user-leaves-frame", exerciseId: ExerciseID.pushUp, viewMode: .side),
            jitterTrace(id: "push-up-side-no-double-counting", exerciseId: ExerciseID.pushUp, viewMode: .side)
        ]
    }

    static var plankSideTraces: [PoseTrace] {
        [
            holdTrace(id: "plank-side-stable-hold", scenario: .normal, expectedCues: ["plank-hold-steady"]),
            holdTrace(id: "plank-side-hip-sag", scenario: .mainCue, expectedCues: ["plank-hip-sag"]),
            holdTrace(id: "plank-side-pike", scenario: .mainCue, expectedCues: ["plank-pike"]),
            holdTrace(id: "plank-side-shoulder-stack", scenario: .mainCue, expectedCues: ["plank-shoulder-stack"]),
            partialHoldTrace(id: "plank-side-short-hold"),
            lowConfidenceTrace(id: "plank-side-low-confidence", exerciseId: ExerciseID.plank, viewMode: .side),
            outOfFrameTrace(id: "plank-side-user-leaves-frame", exerciseId: ExerciseID.plank, viewMode: .side)
        ]
    }

    static var lungeSideTraces: [PoseTrace] {
        [
            repTrace(id: "lunge-side-normal", exerciseId: ExerciseID.lunge, viewMode: .side, scenario: .normal, expectedCues: []),
            repTrace(id: "lunge-side-shallow", exerciseId: ExerciseID.lunge, viewMode: .side, scenario: .mainCue, expectedCues: ["lunge-shallow"]),
            repTrace(id: "lunge-side-torso-lean", exerciseId: ExerciseID.lunge, viewMode: .side, scenario: .mainCue, expectedCues: ["lunge-torso-lean"]),
            repTrace(id: "lunge-side-front-foot", exerciseId: ExerciseID.lunge, viewMode: .side, scenario: .mainCue, expectedCues: ["lunge-front-foot"]),
            repTrace(id: "lunge-side-fast-descent", exerciseId: ExerciseID.lunge, viewMode: .side, scenario: .mainCue, expectedCues: ["lunge-fast-descent"]),
            repTrace(id: "lunge-side-incomplete-return", exerciseId: ExerciseID.lunge, viewMode: .side, scenario: .partialNoRep, expectedCues: ["lunge-incomplete-return"], expectedRepCount: 0),
            lowConfidenceTrace(id: "lunge-side-low-confidence", exerciseId: ExerciseID.lunge, viewMode: .side),
            outOfFrameTrace(id: "lunge-side-user-leaves-frame", exerciseId: ExerciseID.lunge, viewMode: .side),
            jitterTrace(id: "lunge-side-no-double-counting", exerciseId: ExerciseID.lunge, viewMode: .side)
        ]
    }

    static var hipHingeSideTraces: [PoseTrace] {
        [
            repTrace(id: "hinge-side-normal", exerciseId: ExerciseID.hipHinge, viewMode: .side, scenario: .normal, expectedCues: []),
            repTrace(id: "hinge-side-squat-pattern", exerciseId: ExerciseID.hipHinge, viewMode: .side, scenario: .mainCue, expectedCues: ["hinge-squat-pattern"]),
            repTrace(id: "hinge-side-too-little", exerciseId: ExerciseID.hipHinge, viewMode: .side, scenario: .partialNoRep, expectedCues: ["hinge-too-little"], expectedRepCount: 0),
            repTrace(id: "hinge-side-foot-movement", exerciseId: ExerciseID.hipHinge, viewMode: .side, scenario: .mainCue, expectedCues: ["hinge-foot-movement"]),
            repTrace(id: "hinge-side-fast-descent", exerciseId: ExerciseID.hipHinge, viewMode: .side, scenario: .mainCue, expectedCues: ["hinge-fast-descent"]),
            repTrace(id: "hinge-side-incomplete-top", exerciseId: ExerciseID.hipHinge, viewMode: .side, scenario: .partialNoRep, expectedCues: ["hinge-incomplete-top"], expectedRepCount: 0),
            lowConfidenceTrace(id: "hinge-side-low-confidence", exerciseId: ExerciseID.hipHinge, viewMode: .side),
            outOfFrameTrace(id: "hinge-side-user-leaves-frame", exerciseId: ExerciseID.hipHinge, viewMode: .side),
            jitterTrace(id: "hinge-side-no-double-counting", exerciseId: ExerciseID.hipHinge, viewMode: .side)
        ]
    }

    static var overheadPressFrontTraces: [PoseTrace] {
        [
            frontTrace(id: "press-front-normal", exerciseId: ExerciseID.overheadPress, scenario: .normal, expectedCues: []),
            frontTrace(id: "press-front-uneven", exerciseId: ExerciseID.overheadPress, scenario: .mainCue, expectedCues: ["press-uneven"]),
            frontTrace(id: "press-front-incomplete-top", exerciseId: ExerciseID.overheadPress, scenario: .partialNoRep, expectedCues: ["press-incomplete-top"], expectedRepCount: 0),
            frontTrace(id: "press-front-fast-lowering", exerciseId: ExerciseID.overheadPress, scenario: .mainCue, expectedCues: ["press-fast-lowering"]),
            frontTrace(id: "press-front-path-drift", exerciseId: ExerciseID.overheadPress, scenario: .mainCue, expectedCues: ["press-path-drift"]),
            missingHandsTrace(id: "press-front-hands-out-of-frame", exerciseId: ExerciseID.overheadPress, viewMode: .front),
            lowConfidenceTrace(id: "press-front-low-confidence", exerciseId: ExerciseID.overheadPress, viewMode: .front),
            outOfFrameTrace(id: "press-front-user-leaves-frame", exerciseId: ExerciseID.overheadPress, viewMode: .front),
            jitterTrace(id: "press-front-no-double-counting", exerciseId: ExerciseID.overheadPress, viewMode: .front)
        ]
    }

    static var bicepsCurlSideTraces: [PoseTrace] {
        [
            repTrace(id: "curl-side-normal", exerciseId: ExerciseID.bicepsCurl, viewMode: .side, scenario: .normal, expectedCues: []),
            repTrace(id: "curl-side-shoulder-swing", exerciseId: ExerciseID.bicepsCurl, viewMode: .side, scenario: .mainCue, expectedCues: ["curl-shoulder-swing"]),
            repTrace(id: "curl-side-torso-swing", exerciseId: ExerciseID.bicepsCurl, viewMode: .side, scenario: .mainCue, expectedCues: ["curl-torso-swing"]),
            repTrace(id: "curl-side-partial-range", exerciseId: ExerciseID.bicepsCurl, viewMode: .side, scenario: .partialNoRep, expectedCues: ["curl-partial-range"], expectedRepCount: 0),
            repTrace(id: "curl-side-fast-lowering", exerciseId: ExerciseID.bicepsCurl, viewMode: .side, scenario: .mainCue, expectedCues: ["curl-fast-lowering"]),
            missingHandsTrace(id: "curl-side-hand-out-of-frame", exerciseId: ExerciseID.bicepsCurl, viewMode: .side),
            lowConfidenceTrace(id: "curl-side-low-confidence", exerciseId: ExerciseID.bicepsCurl, viewMode: .side),
            outOfFrameTrace(id: "curl-side-user-leaves-frame", exerciseId: ExerciseID.bicepsCurl, viewMode: .side),
            jitterTrace(id: "curl-side-no-double-counting", exerciseId: ExerciseID.bicepsCurl, viewMode: .side)
        ]
    }

    static var manualOnlyCueIds: Set<String> {
        []
    }

    private static func repTrace(
        id: String,
        exerciseId: String,
        viewMode: CameraViewMode,
        scenario: PoseTraceScenario,
        expectedCues: Set<String>,
        expectedRepCount: Int = 1
    ) -> PoseTrace {
        let start = viewMode == .front ? PoseTraceBuilder.frontStanding(timestampMs: 0) : PoseTraceBuilder.sideStanding(timestampMs: 0)
        let bottomPoints = viewMode == .front ? PoseTraceBuilder.frontStandingPoints.merging([
            .leftHip: CGPoint(x: 0.43, y: 0.65),
            .rightHip: CGPoint(x: 0.57, y: 0.65),
            .leftKnee: CGPoint(x: 0.42, y: 0.76),
            .rightKnee: CGPoint(x: 0.58, y: 0.76)
        ], uniquingKeysWith: { _, new in new }) : PoseTraceBuilder.sideBottomPoints
        let bottom = PoseTraceBuilder.frame(timestampMs: scenario == .mainCue ? 700 : 900, points: bottomPoints)
        let endTimestamp = expectedRepCount == 0 ? 1_200 : 1_800
        let end = expectedRepCount == 0 ? PoseTraceBuilder.translated(start, dy: 0.05, timestampMs: endTimestamp) : PoseTraceBuilder.translated(start, timestampMs: endTimestamp)

        var builder = PoseTraceBuilder(id: id, exerciseId: exerciseId, viewMode: viewMode, scenario: scenario)
        builder.appendInterpolated(from: start, to: bottom, steps: 4)
        builder.appendInterpolated(from: bottom, to: end, steps: 4)
        builder.addExpectedOutcome(PoseTraceExpectedOutcome(expectedRepCount: expectedRepCount, expectedCueIds: expectedCues))
        return builder.build()
    }

    private static func frontTrace(
        id: String,
        exerciseId: String,
        scenario: PoseTraceScenario,
        expectedCues: Set<String>,
        expectedRepCount: Int = 1
    ) -> PoseTrace {
        repTrace(id: id, exerciseId: exerciseId, viewMode: .front, scenario: scenario, expectedCues: expectedCues, expectedRepCount: expectedRepCount)
    }

    private static func holdTrace(id: String, scenario: PoseTraceScenario, expectedCues: Set<String>) -> PoseTrace {
        var builder = PoseTraceBuilder(id: id, exerciseId: ExerciseID.plank, viewMode: .side, scenario: scenario)
        for timestamp in stride(from: 0, through: 5_000, by: 1_000) {
            builder.append(frame: PoseTraceBuilder.sideStanding(timestampMs: timestamp))
        }
        builder.addExpectedOutcome(PoseTraceExpectedOutcome(expectedHoldDurationRange: PoseTraceDurationRange(lowerBoundMs: 4_000, upperBoundMs: 5_500), expectedCueIds: expectedCues))
        return builder.build()
    }

    private static func partialHoldTrace(id: String) -> PoseTrace {
        var builder = PoseTraceBuilder(id: id, exerciseId: ExerciseID.plank, viewMode: .side, scenario: .partialNoRep)
        builder.append(frame: PoseTraceBuilder.sideStanding(timestampMs: 0))
        builder.append(frame: PoseTraceBuilder.sideStanding(timestampMs: 250))
        builder.addExpectedOutcome(PoseTraceExpectedOutcome(expectedHoldDurationRange: PoseTraceDurationRange(lowerBoundMs: 0, upperBoundMs: 500)))
        return builder.build()
    }

    private static func lowConfidenceTrace(id: String, exerciseId: String, viewMode: CameraViewMode) -> PoseTrace {
        var builder = PoseTraceBuilder(id: id, exerciseId: exerciseId, viewMode: viewMode, scenario: .lowConfidence)
        let frame = viewMode == .front ? PoseTraceBuilder.frontStanding(timestampMs: 0) : PoseTraceBuilder.sideStanding(timestampMs: 0)
        builder.append(frame: PoseTraceBuilder.lowerConfidence(frame))
        builder.addExpectedOutcome(PoseTraceExpectedOutcome(expectedRepCount: 0, expectedAnalyzerHealth: .outOfFrame))
        return builder.build()
    }

    private static func outOfFrameTrace(id: String, exerciseId: String, viewMode: CameraViewMode) -> PoseTrace {
        var builder = PoseTraceBuilder(id: id, exerciseId: exerciseId, viewMode: viewMode, scenario: .outOfFrame)
        let frame = viewMode == .front ? PoseTraceBuilder.frontStanding(timestampMs: 0) : PoseTraceBuilder.sideStanding(timestampMs: 0)
        builder.append(frame: frame)
        builder.append(frame: PoseTraceBuilder.leavingFrame(frame, timestampMs: 500))
        builder.addExpectedOutcome(PoseTraceExpectedOutcome(expectedRepCount: 0, expectedAnalyzerHealth: .outOfFrame))
        return builder.build()
    }

    private static func wrongViewTrace(id: String, exerciseId: String, viewMode: CameraViewMode, expectedCues: Set<String>) -> PoseTrace {
        var builder = PoseTraceBuilder(id: id, exerciseId: exerciseId, viewMode: viewMode, scenario: .wrongView)
        builder.append(frame: PoseTraceBuilder.sideStanding(timestampMs: 0))
        builder.addExpectedOutcome(PoseTraceExpectedOutcome(expectedRepCount: 0, expectedCueIds: expectedCues, expectedAnalyzerHealth: .wrongView))
        return builder.build()
    }

    private static func missingHandsTrace(id: String, exerciseId: String, viewMode: CameraViewMode) -> PoseTrace {
        var builder = PoseTraceBuilder(id: id, exerciseId: exerciseId, viewMode: viewMode, scenario: .outOfFrame)
        let frame = viewMode == .front ? PoseTraceBuilder.frontStanding(timestampMs: 0) : PoseTraceBuilder.sideStanding(timestampMs: 0)
        builder.append(frame: PoseTraceBuilder.dropping([.leftWrist, .rightWrist], from: frame))
        builder.addExpectedOutcome(PoseTraceExpectedOutcome(expectedRepCount: 0, expectedAnalyzerHealth: .outOfFrame))
        return builder.build()
    }

    private static func jitterTrace(id: String, exerciseId: String, viewMode: CameraViewMode) -> PoseTrace {
        var builder = PoseTraceBuilder(id: id, exerciseId: exerciseId, viewMode: viewMode, scenario: .jitter)
        let base = viewMode == .front ? PoseTraceBuilder.frontStanding(timestampMs: 0) : PoseTraceBuilder.sideStanding(timestampMs: 0)
        for index in 0..<12 {
            let frame = PoseTraceBuilder.jittered(PoseTraceBuilder.translated(base, timestampMs: index * 100), cycle: index)
            builder.append(frame: frame)
        }
        builder.addExpectedOutcome(PoseTraceExpectedOutcome(expectedRepCount: 0))
        return builder.build()
    }
}
