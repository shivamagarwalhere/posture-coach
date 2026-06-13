import CoreGraphics
import Foundation

struct HipHingeAnalyzer: ExerciseAnalyzer {
    private let calibration: ExerciseCalibrationSnapshot
    private var debouncer = RuleDebouncer()
    private var stateMachine = ConservativeRepStateMachine()
    private var previousHipAngle: Double?
    private var baselineFoot: CGPoint?

    init(calibration: ExerciseCalibrationSnapshot) {
        self.calibration = calibration
    }

    mutating func reset() {
        debouncer.reset()
        stateMachine.reset()
        previousHipAngle = nil
        baselineFoot = nil
    }

    mutating func analyze(frame: PoseFrame) -> ExerciseAnalysisResult {
        guard let pose = AnalyzerUtilities.sidePose(from: frame), let knee = pose.knee, let ankle = pose.ankle, let heel = pose.heel, let footIndex = pose.footIndex else {
            return AnalyzerUtilities.missingPoseResult(exerciseId: ExerciseID.hipHinge, exerciseName: "Hip Hinge", viewMode: .side, phase: stateMachine.phase, repCount: stateMachine.repCount, timestampMs: frame.timestampMs)
        }
        let required = [pose.shoulder, pose.hip, knee, ankle, heel, footIndex]
        guard required.allSatisfy({ $0.confidence >= AnalyzerUtilities.minConfidence }) else {
            return AnalyzerUtilities.missingPoseResult(exerciseId: ExerciseID.hipHinge, exerciseName: "Hip Hinge", viewMode: .side, phase: stateMachine.phase, repCount: stateMachine.repCount, timestampMs: frame.timestampMs)
        }
        if baselineFoot == nil {
            baselineFoot = PoseMath.midpoint(heel.cgPoint, footIndex.cgPoint)
        }

        let hipAngle = PoseMath.angleDegrees(a: pose.shoulder.cgPoint, b: pose.hip.cgPoint, c: knee.cgPoint)
        let kneeAngle = PoseMath.angleDegrees(a: pose.hip.cgPoint, b: knee.cgPoint, c: ankle.cgPoint)
        let kneeBendAmount = 180 - kneeAngle
        let torsoAngle = PoseMath.vectorAngleToVertical(from: pose.hip.cgPoint, to: pose.shoulder.cgPoint)
        let footMid = PoseMath.midpoint(heel.cgPoint, footIndex.cgPoint)
        let footMovement = baselineFoot.map { PoseMath.distance($0, footMid) } ?? 0
        let delta = hipAngle - (previousHipAngle ?? hipAngle)
        let isTop = hipAngle > 155
        let isBottom = hipAngle < 125
        let phase = stateMachine.update(timestampMs: frame.timestampMs, isTop: isTop, isMovingDown: delta < -2, isMovingUp: delta > 2, isBottom: isBottom)
        previousHipAngle = hipAngle

        var cues: [FeedbackCue] = []
        cues.append(contentsOf: debounced(id: "hinge-squat-pattern", active: kneeBendAmount > 55 && hipAngle > 120, message: "Push your hips back more and keep the movement hinge-focused.", bodyRegion: "hips", priority: 85, frame: frame, phase: phase))
        cues.append(contentsOf: debounced(id: "hinge-too-little", active: phase == .bottom && hipAngle > 130, message: "Hinge from your hips and send them back.", bodyRegion: "hips", priority: 75, frame: frame, phase: phase))
        cues.append(contentsOf: debounced(id: "hinge-foot-movement", active: footMovement > 0.06, message: "Keep your feet planted.", bodyRegion: "feet", priority: 65, frame: frame, phase: phase))
        cues.append(contentsOf: debounced(id: "hinge-fast-descent", active: (stateMachine.lastDescentDurationMs ?? Int.max) < 650 && (phase == .bottom || phase == .ascending), message: "Slow down the lowering phase.", bodyRegion: "tempo", priority: 60, frame: frame, phase: phase))
        cues.append(contentsOf: debounced(id: "hinge-incomplete-top", active: phase == .ascending && hipAngle < 150, message: "Return to a tall standing position before the next rep.", bodyRegion: "hips", priority: 50, frame: frame, phase: phase))

        let metrics = ["hipHingeAngle": hipAngle, "kneeBendAmount": kneeBendAmount, "torsoAngle": torsoAngle, "footMovement": footMovement]
        return ExerciseAnalysisResult(exerciseId: ExerciseID.hipHinge, exercise: "Hip Hinge", viewMode: .side, phase: phase, repCount: stateMachine.repCount, metrics: metrics, cues: RuleDebouncer.highestPriorityCue(from: cues).map { [$0] } ?? [], debugValues: metrics, analyzerHealth: .ready, confidenceSummary: AnalyzerUtilities.confidenceSummary(points: required))
    }

    private mutating func debounced(id: String, active: Bool, message: String, bodyRegion: String, priority: Int, frame: PoseFrame, phase: ExercisePhase) -> [FeedbackCue] {
        guard let cue = debouncer.evaluate(ruleID: id, isTrue: active, timestampMs: frame.timestampMs, makeCue: {
            AnalyzerUtilities.cue(id: id, exerciseId: ExerciseID.hipHinge, message: message, priority: priority, bodyRegion: bodyRegion, phase: phase, timestampMs: $0)
        }) else { return [] }
        return [cue]
    }
}
