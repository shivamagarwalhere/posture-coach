import CoreGraphics
import Foundation

struct PushUpAnalyzer: ExerciseAnalyzer {
    private let calibration: ExerciseCalibrationSnapshot
    private var debouncer = RuleDebouncer()
    private var stateMachine = ConservativeRepStateMachine()
    private var previousElbowAngle: Double?

    init(calibration: ExerciseCalibrationSnapshot) {
        self.calibration = calibration
    }

    mutating func reset() {
        debouncer.reset()
        stateMachine.reset(startingPhase: .top)
        previousElbowAngle = nil
    }

    mutating func analyze(frame: PoseFrame) -> ExerciseAnalysisResult {
        guard let pose = AnalyzerUtilities.sidePose(from: frame), let elbow = pose.elbow, let wrist = pose.wrist, let ankle = pose.ankle else {
            return AnalyzerUtilities.missingPoseResult(exerciseId: ExerciseID.pushUp, exerciseName: "Push-up", viewMode: .side, phase: stateMachine.phase, repCount: stateMachine.repCount, timestampMs: frame.timestampMs)
        }
        let required = [pose.shoulder, elbow, wrist, pose.hip, ankle]
        guard required.allSatisfy({ $0.confidence >= AnalyzerUtilities.minConfidence }) else {
            return AnalyzerUtilities.missingPoseResult(exerciseId: ExerciseID.pushUp, exerciseName: "Push-up", viewMode: .side, phase: stateMachine.phase, repCount: stateMachine.repCount, timestampMs: frame.timestampMs)
        }

        let elbowAngle = PoseMath.angleDegrees(a: pose.shoulder.cgPoint, b: elbow.cgPoint, c: wrist.cgPoint)
        let bodyLength = max(PoseMath.distance(pose.shoulder.cgPoint, ankle.cgPoint), 0.001)
        let lineYAtHip = interpolatedY(onLineFrom: pose.shoulder.cgPoint, to: ankle.cgPoint, atX: pose.hip.x)
        let hipOffset = (pose.hip.y - lineYAtHip) / bodyLength
        let hipSag = max(0, hipOffset)
        let pike = max(0, -hipOffset)
        let delta = elbowAngle - (previousElbowAngle ?? elbowAngle)
        let isTop = elbowAngle > 150
        let isBottom = elbowAngle < 105
        let phase = stateMachine.update(timestampMs: frame.timestampMs, isTop: isTop, isMovingDown: delta < -2, isMovingUp: delta > 2, isBottom: isBottom)
        previousElbowAngle = elbowAngle

        var cues: [FeedbackCue] = []
        cues.append(contentsOf: debounced(id: "push-up-hip-sag", active: hipSag > 0.08, message: "Keep your hips in line with your shoulders and ankles.", bodyRegion: "hips", priority: 80, frame: frame, phase: phase))
        cues.append(contentsOf: debounced(id: "push-up-pike", active: pike > 0.08, message: "Lower your hips slightly to keep a straighter line.", bodyRegion: "hips", priority: 75, frame: frame, phase: phase))
        cues.append(contentsOf: debounced(id: "push-up-shallow", active: phase == .bottom && elbowAngle > 95, message: "Lower a little more if comfortable.", bodyRegion: "arms", priority: 60, frame: frame, phase: phase))
        cues.append(contentsOf: debounced(id: "push-up-fast-descent", active: (stateMachine.lastDescentDurationMs ?? Int.max) < 650 && (phase == .bottom || phase == .ascending), message: "Slow down the lowering phase.", bodyRegion: "tempo", priority: 70, frame: frame, phase: phase))
        cues.append(contentsOf: debounced(id: "push-up-incomplete-top", active: phase == .ascending && elbowAngle < 145, message: "Return to a strong top position before the next rep.", bodyRegion: "arms", priority: 50, frame: frame, phase: phase))

        let summary = AnalyzerUtilities.confidenceSummary(points: required)
        let metrics = ["elbowAngle": elbowAngle, "hipSagScore": hipSag, "pikeScore": pike, "bodyLineDeviation": abs(hipOffset)]
        return ExerciseAnalysisResult(exerciseId: ExerciseID.pushUp, exercise: "Push-up", viewMode: .side, phase: phase, repCount: stateMachine.repCount, metrics: metrics, cues: RuleDebouncer.highestPriorityCue(from: cues).map { [$0] } ?? [], debugValues: metrics, analyzerHealth: .ready, confidenceSummary: summary)
    }

    private func interpolatedY(onLineFrom a: CGPoint, to b: CGPoint, atX x: Double) -> Double {
        let dx = b.x - a.x
        guard abs(dx) > 0.0001 else { return (a.y + b.y) / 2 }
        let t = (x - a.x) / dx
        return a.y + t * (b.y - a.y)
    }

    private mutating func debounced(id: String, active: Bool, message: String, bodyRegion: String, priority: Int, frame: PoseFrame, phase: ExercisePhase) -> [FeedbackCue] {
        guard let cue = debouncer.evaluate(ruleID: id, isTrue: active, timestampMs: frame.timestampMs, makeCue: {
            AnalyzerUtilities.cue(id: id, exerciseId: ExerciseID.pushUp, message: message, priority: priority, bodyRegion: bodyRegion, phase: phase, timestampMs: $0)
        }) else { return [] }
        return [cue]
    }
}
