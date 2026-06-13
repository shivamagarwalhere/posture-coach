import CoreGraphics
import Foundation

struct SquatFrontAnalyzer: ExerciseAnalyzer {
    private let calibration: ExerciseCalibrationSnapshot
    private var debouncer = RuleDebouncer()
    private var stateMachine = ConservativeRepStateMachine()
    private var baselineHipY: Double?
    private var baselineHeelMidpoint: CGPoint?
    private var previousHipY: Double?

    init(calibration: ExerciseCalibrationSnapshot) {
        self.calibration = calibration
    }

    mutating func reset() {
        debouncer.reset()
        stateMachine.reset()
        baselineHipY = nil
        baselineHeelMidpoint = nil
        previousHipY = nil
    }

    mutating func analyze(frame: PoseFrame) -> ExerciseAnalysisResult {
        let required: [BodyLandmark] = [.leftHip, .rightHip, .leftKnee, .rightKnee, .leftAnkle, .rightAnkle, .leftHeel, .rightHeel]
        guard let points = AnalyzerUtilities.requiredPoints(required, in: frame) else {
            return AnalyzerUtilities.missingPoseResult(
                exerciseId: ExerciseID.squat,
                exerciseName: "Squat",
                viewMode: .front,
                phase: stateMachine.phase,
                repCount: stateMachine.repCount,
                timestampMs: frame.timestampMs
            )
        }
        let summary = AnalyzerUtilities.confidenceSummary(points: points)
        guard
            let leftHip = frame.point(.leftHip),
            let rightHip = frame.point(.rightHip),
            let leftKnee = frame.point(.leftKnee),
            let rightKnee = frame.point(.rightKnee),
            let leftAnkle = frame.point(.leftAnkle),
            let rightAnkle = frame.point(.rightAnkle),
            let leftHeel = frame.point(.leftHeel),
            let rightHeel = frame.point(.rightHeel)
        else {
            return AnalyzerUtilities.missingPoseResult(exerciseId: ExerciseID.squat, exerciseName: "Squat", viewMode: .front, phase: stateMachine.phase, repCount: stateMachine.repCount, timestampMs: frame.timestampMs)
        }

        let hipMid = PoseMath.midpoint(leftHip.cgPoint, rightHip.cgPoint)
        let ankleMid = PoseMath.midpoint(leftAnkle.cgPoint, rightAnkle.cgPoint)
        let heelMid = PoseMath.midpoint(leftHeel.cgPoint, rightHeel.cgPoint)
        let hipWidth = max(PoseMath.distance(leftHip.cgPoint, rightHip.cgPoint), 0.001)
        let ankleWidth = max(PoseMath.distance(leftAnkle.cgPoint, rightAnkle.cgPoint), hipWidth, 0.001)

        if hipWidth < 0.04 || ankleWidth < 0.06 {
            let cue = AnalyzerUtilities.cue(id: "squat-front-wrong-view", exerciseId: ExerciseID.squat, message: "Use a front view for this mode.", severity: .info, priority: 100, timestampMs: frame.timestampMs)
            return ExerciseAnalysisResult(exerciseId: ExerciseID.squat, exercise: "Squat", viewMode: .front, phase: .idle, repCount: stateMachine.repCount, metrics: [:], cues: [cue], debugValues: [:], analyzerHealth: .wrongView, confidenceSummary: summary, recommendedUserAction: cue.message)
        }

        if baselineHipY == nil {
            baselineHipY = hipMid.y
            baselineHeelMidpoint = heelMid
        }

        let hipDrop = hipMid.y - (baselineHipY ?? hipMid.y)
        let hipVelocity = hipMid.y - (previousHipY ?? hipMid.y)
        let kneeGap = abs(rightKnee.x - leftKnee.x)
        let inwardScore = max(0, (ankleWidth * 0.72 - kneeGap) / ankleWidth)
        let hipShift = abs(hipMid.x - ankleMid.x) / ankleWidth
        let footMovement = baselineHeelMidpoint.map { PoseMath.distance($0, heelMid) / ankleWidth } ?? 0
        let asymmetry = abs(leftKnee.y - rightKnee.y) / hipWidth
        let isBottom = hipDrop > 0.08
        let isTop = hipDrop < 0.035
        let phase = stateMachine.update(timestampMs: frame.timestampMs, isTop: isTop, isMovingDown: hipVelocity > 0.01, isMovingUp: hipVelocity < -0.01, isBottom: isBottom)
        previousHipY = hipMid.y

        var emitted: [FeedbackCue] = []
        emitted.append(contentsOf: debouncedCue(id: "squat-front-knee-tracking", active: inwardScore > 0.08 && (phase == .descending || phase == .bottom), message: "Keep your knees tracking in line with your toes.", bodyRegion: "knees", priority: 80, frame: frame, phase: phase))
        emitted.append(contentsOf: debouncedCue(id: "squat-front-hip-shift", active: hipShift > 0.18 && (phase == .descending || phase == .bottom), message: "Keep your hips centered as you move.", bodyRegion: "hips", priority: 70, frame: frame, phase: phase))
        emitted.append(contentsOf: debouncedCue(id: "squat-front-asymmetry", active: asymmetry > 0.22 && phase == .bottom, message: "Try to move evenly through both legs.", bodyRegion: "legs", priority: 60, frame: frame, phase: phase))
        emitted.append(contentsOf: debouncedCue(id: "squat-front-foot-movement", active: footMovement > 0.12, message: "Keep your feet planted.", bodyRegion: "feet", priority: 65, frame: frame, phase: phase))

        let metrics = ["hipDrop": hipDrop, "inwardScore": inwardScore, "hipShift": hipShift, "asymmetry": asymmetry, "footMovement": footMovement]
        return ExerciseAnalysisResult(exerciseId: ExerciseID.squat, exercise: "Squat", viewMode: .front, phase: phase, repCount: stateMachine.repCount, metrics: metrics, cues: RuleDebouncer.highestPriorityCue(from: emitted).map { [$0] } ?? [], debugValues: metrics, analyzerHealth: .ready, confidenceSummary: summary)
    }

    private mutating func debouncedCue(id: String, active: Bool, message: String, bodyRegion: String, priority: Int, frame: PoseFrame, phase: ExercisePhase) -> [FeedbackCue] {
        guard let cue = debouncer.evaluate(ruleID: id, isTrue: active, timestampMs: frame.timestampMs, makeCue: {
            AnalyzerUtilities.cue(id: id, exerciseId: ExerciseID.squat, message: message, severity: .warning, priority: priority, bodyRegion: bodyRegion, phase: phase, timestampMs: $0)
        }) else { return [] }
        return [cue]
    }
}
