import CoreGraphics
import Foundation

struct BicepsCurlAnalyzer: ExerciseAnalyzer {
    private let calibration: ExerciseCalibrationSnapshot
    private var debouncer = RuleDebouncer()
    private var stateMachine = ConservativeRepStateMachine()
    private var previousElbowAngle: Double?
    private var baselineShoulder: CGPoint?
    private var baselineHip: CGPoint?

    init(calibration: ExerciseCalibrationSnapshot) {
        self.calibration = calibration
    }

    mutating func reset() {
        debouncer.reset()
        stateMachine.reset()
        previousElbowAngle = nil
        baselineShoulder = nil
        baselineHip = nil
    }

    mutating func analyze(frame: PoseFrame) -> ExerciseAnalysisResult {
        guard let pose = AnalyzerUtilities.sidePose(from: frame), let elbow = pose.elbow, let wrist = pose.wrist else {
            return AnalyzerUtilities.missingPoseResult(exerciseId: ExerciseID.bicepsCurl, exerciseName: "Biceps Curl", viewMode: .side, phase: stateMachine.phase, repCount: stateMachine.repCount, timestampMs: frame.timestampMs, message: "Keep your upper body and hands in frame.")
        }
        let required = [pose.shoulder, elbow, wrist, pose.hip]
        guard required.allSatisfy({ $0.confidence >= AnalyzerUtilities.minConfidence }) else {
            return AnalyzerUtilities.missingPoseResult(exerciseId: ExerciseID.bicepsCurl, exerciseName: "Biceps Curl", viewMode: .side, phase: stateMachine.phase, repCount: stateMachine.repCount, timestampMs: frame.timestampMs, message: "Keep your upper body and hands in frame.")
        }
        if baselineShoulder == nil {
            baselineShoulder = pose.shoulder.cgPoint
            baselineHip = pose.hip.cgPoint
        }

        let elbowAngle = PoseMath.angleDegrees(a: pose.shoulder.cgPoint, b: elbow.cgPoint, c: wrist.cgPoint)
        let shoulderMovement = baselineShoulder.map { PoseMath.distance($0, pose.shoulder.cgPoint) } ?? 0
        let torsoMovement = baselineHip.map { PoseMath.distance($0, pose.hip.cgPoint) } ?? 0
        let delta = elbowAngle - (previousElbowAngle ?? elbowAngle)
        let isStart = elbowAngle > 145
        let isTop = elbowAngle < 70
        let phase = stateMachine.update(timestampMs: frame.timestampMs, isTop: isStart, isMovingDown: delta < -2, isMovingUp: delta > 2, isBottom: isTop)
        previousElbowAngle = elbowAngle

        var cues: [FeedbackCue] = []
        cues.append(contentsOf: debounced(id: "curl-shoulder-swing", active: shoulderMovement > 0.10, message: "Keep your upper arm steadier.", bodyRegion: "arms", priority: 80, frame: frame, phase: phase))
        cues.append(contentsOf: debounced(id: "curl-torso-swing", active: torsoMovement > 0.10, message: "Keep your torso steady.", bodyRegion: "torso", priority: 75, frame: frame, phase: phase))
        cues.append(contentsOf: debounced(id: "curl-partial-range", active: phase == .bottom && elbowAngle > 75, message: "Complete a fuller curl if comfortable.", bodyRegion: "arms", priority: 65, frame: frame, phase: phase))
        cues.append(contentsOf: debounced(id: "curl-fast-lowering", active: (stateMachine.lastDescentDurationMs ?? Int.max) < 500 && phase == .ascending, message: "Lower with control.", bodyRegion: "tempo", priority: 60, frame: frame, phase: phase))

        let metrics = ["elbowAngle": elbowAngle, "shoulderMovement": shoulderMovement, "torsoLean": torsoMovement, "rangeOfMotionProxy": 180 - elbowAngle]
        return ExerciseAnalysisResult(exerciseId: ExerciseID.bicepsCurl, exercise: "Biceps Curl", viewMode: .side, phase: phase, repCount: stateMachine.repCount, metrics: metrics, cues: RuleDebouncer.highestPriorityCue(from: cues).map { [$0] } ?? [], debugValues: metrics, analyzerHealth: .ready, confidenceSummary: AnalyzerUtilities.confidenceSummary(points: required))
    }

    private mutating func debounced(id: String, active: Bool, message: String, bodyRegion: String, priority: Int, frame: PoseFrame, phase: ExercisePhase) -> [FeedbackCue] {
        guard let cue = debouncer.evaluate(ruleID: id, isTrue: active, timestampMs: frame.timestampMs, makeCue: {
            AnalyzerUtilities.cue(id: id, exerciseId: ExerciseID.bicepsCurl, message: message, priority: priority, bodyRegion: bodyRegion, phase: phase, timestampMs: $0)
        }) else { return [] }
        return [cue]
    }
}
