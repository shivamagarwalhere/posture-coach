import CoreGraphics
import Foundation

struct LungeSideAnalyzer: ExerciseAnalyzer {
    private let calibration: ExerciseCalibrationSnapshot
    private var debouncer = RuleDebouncer()
    private var stateMachine = ConservativeRepStateMachine()
    private var baselineHipY: Double?
    private var baselineFrontFoot: CGPoint?
    private var previousHipY: Double?

    init(calibration: ExerciseCalibrationSnapshot) {
        self.calibration = calibration
    }

    mutating func reset() {
        debouncer.reset()
        stateMachine.reset()
        baselineHipY = nil
        baselineFrontFoot = nil
        previousHipY = nil
    }

    mutating func analyze(frame: PoseFrame) -> ExerciseAnalysisResult {
        guard
            let shoulder = frame.point(.leftShoulder) ?? frame.point(.rightShoulder),
            let hip = frame.point(.leftHip) ?? frame.point(.rightHip),
            let frontKnee = frame.point(.leftKnee),
            let frontAnkle = frame.point(.leftAnkle),
            let rearKnee = frame.point(.rightKnee),
            let rearAnkle = frame.point(.rightAnkle)
        else {
            return AnalyzerUtilities.missingPoseResult(exerciseId: ExerciseID.lunge, exerciseName: "Lunge", viewMode: .side, phase: stateMachine.phase, repCount: stateMachine.repCount, timestampMs: frame.timestampMs, message: "Keep both legs visible in the frame.")
        }
        let required = [shoulder, hip, frontKnee, frontAnkle, rearKnee, rearAnkle]
        guard required.allSatisfy({ $0.confidence >= AnalyzerUtilities.minConfidence }) else {
            return AnalyzerUtilities.missingPoseResult(exerciseId: ExerciseID.lunge, exerciseName: "Lunge", viewMode: .side, phase: stateMachine.phase, repCount: stateMachine.repCount, timestampMs: frame.timestampMs, message: "Keep both legs visible in the frame.")
        }

        if baselineHipY == nil {
            baselineHipY = hip.y
            baselineFrontFoot = frontAnkle.cgPoint
        }

        let torsoLean = PoseMath.vectorAngleToVertical(from: hip.cgPoint, to: shoulder.cgPoint)
        let frontKneeAngle = PoseMath.angleDegrees(a: hip.cgPoint, b: frontKnee.cgPoint, c: frontAnkle.cgPoint)
        let rearKneeAngle = PoseMath.angleDegrees(a: hip.cgPoint, b: rearKnee.cgPoint, c: rearAnkle.cgPoint)
        let hipDrop = hip.y - (baselineHipY ?? hip.y)
        let hipVelocity = hip.y - (previousHipY ?? hip.y)
        let frontFootMovement = baselineFrontFoot.map { PoseMath.distance($0, frontAnkle.cgPoint) } ?? 0
        let isTop = hipDrop < 0.035
        let isBottom = hipDrop > 0.08 || frontKneeAngle < 115
        let phase = stateMachine.update(timestampMs: frame.timestampMs, isTop: isTop, isMovingDown: hipVelocity > 0.01, isMovingUp: hipVelocity < -0.01, isBottom: isBottom)
        previousHipY = hip.y

        var cues: [FeedbackCue] = []
        cues.append(contentsOf: debounced(id: "lunge-shallow", active: phase == .bottom && frontKneeAngle > 120, message: "Lower a little more if comfortable.", bodyRegion: "legs", priority: 70, frame: frame, phase: phase))
        cues.append(contentsOf: debounced(id: "lunge-torso-lean", active: (phase == .descending || phase == .bottom) && torsoLean > 28, message: "Keep your torso a little taller.", bodyRegion: "torso", priority: 75, frame: frame, phase: phase))
        cues.append(contentsOf: debounced(id: "lunge-front-foot", active: frontFootMovement > 0.06, message: "Keep your front foot planted.", bodyRegion: "feet", priority: 80, frame: frame, phase: phase))
        cues.append(contentsOf: debounced(id: "lunge-fast-descent", active: (stateMachine.lastDescentDurationMs ?? Int.max) < 650 && (phase == .bottom || phase == .ascending), message: "Slow down the lowering phase.", bodyRegion: "tempo", priority: 60, frame: frame, phase: phase))
        cues.append(contentsOf: debounced(id: "lunge-incomplete-return", active: phase == .ascending && !isTop && frontKneeAngle < 150, message: "Return to a stable starting position before the next rep.", bodyRegion: "legs", priority: 50, frame: frame, phase: phase))

        let metrics = ["frontKneeAngle": frontKneeAngle, "rearKneeAngle": rearKneeAngle, "torsoLean": torsoLean, "depthProxy": hipDrop, "frontFootMovement": frontFootMovement]
        return ExerciseAnalysisResult(exerciseId: ExerciseID.lunge, exercise: "Lunge", viewMode: .side, phase: phase, repCount: stateMachine.repCount, metrics: metrics, cues: RuleDebouncer.highestPriorityCue(from: cues).map { [$0] } ?? [], debugValues: metrics, analyzerHealth: .ready, confidenceSummary: AnalyzerUtilities.confidenceSummary(points: required))
    }

    private mutating func debounced(id: String, active: Bool, message: String, bodyRegion: String, priority: Int, frame: PoseFrame, phase: ExercisePhase) -> [FeedbackCue] {
        guard let cue = debouncer.evaluate(ruleID: id, isTrue: active, timestampMs: frame.timestampMs, makeCue: {
            AnalyzerUtilities.cue(id: id, exerciseId: ExerciseID.lunge, message: message, priority: priority, bodyRegion: bodyRegion, phase: phase, timestampMs: $0)
        }) else { return [] }
        return [cue]
    }
}
