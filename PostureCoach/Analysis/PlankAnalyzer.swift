import CoreGraphics
import Foundation

enum PlankVariant: String, Codable {
    case forearmPlank
    case highPlank
}

struct PlankAnalyzer: ExerciseAnalyzer {
    private let calibration: ExerciseCalibrationSnapshot
    private let variant: PlankVariant
    private var debouncer = RuleDebouncer()
    private var holdStartedAtMs: Int?

    init(calibration: ExerciseCalibrationSnapshot, variant: PlankVariant = .forearmPlank) {
        self.calibration = calibration
        self.variant = variant
    }

    mutating func reset() {
        debouncer.reset()
        holdStartedAtMs = nil
    }

    mutating func analyze(frame: PoseFrame) -> ExerciseAnalysisResult {
        guard let pose = AnalyzerUtilities.sidePose(from: frame), let ankle = pose.ankle else {
            return AnalyzerUtilities.missingPoseResult(exerciseId: ExerciseID.plank, exerciseName: "Plank", viewMode: .side, phase: .holding, repCount: 0, timestampMs: frame.timestampMs)
        }
        let support = variant == .forearmPlank ? pose.elbow : pose.wrist
        guard let support, [pose.shoulder, support, pose.hip, ankle].allSatisfy({ $0.confidence >= AnalyzerUtilities.minConfidence }) else {
            return AnalyzerUtilities.missingPoseResult(exerciseId: ExerciseID.plank, exerciseName: "Plank", viewMode: .side, phase: .holding, repCount: 0, timestampMs: frame.timestampMs)
        }
        if holdStartedAtMs == nil {
            holdStartedAtMs = frame.timestampMs
        }

        let bodyLength = max(PoseMath.distance(pose.shoulder.cgPoint, ankle.cgPoint), 0.001)
        let lineYAtHip = interpolatedY(onLineFrom: pose.shoulder.cgPoint, to: ankle.cgPoint, atX: pose.hip.x)
        let hipOffset = (pose.hip.y - lineYAtHip) / bodyLength
        let hipSag = max(0, hipOffset)
        let pike = max(0, -hipOffset)
        let shoulderStack = abs(pose.shoulder.x - support.x) / bodyLength
        let holdDuration = frame.timestampMs - (holdStartedAtMs ?? frame.timestampMs)

        var cues: [FeedbackCue] = []
        cues.append(contentsOf: debounced(id: "plank-hip-sag", active: hipSag > 0.08, message: "Lift your hips slightly to keep a straighter line.", bodyRegion: "hips", priority: 80, frame: frame))
        cues.append(contentsOf: debounced(id: "plank-pike", active: pike > 0.08, message: "Lower your hips slightly to align your body.", bodyRegion: "hips", priority: 75, frame: frame))
        cues.append(contentsOf: debounced(id: "plank-shoulder-stack", active: shoulderStack > 0.18, message: "Stack your shoulders more directly over your elbows or hands.", bodyRegion: "shoulders", priority: 60, frame: frame))
        let noHigherPriorityCue = cues.isEmpty
        cues.append(contentsOf: debounced(id: "plank-hold-steady", active: holdDuration > 10_000 && noHigherPriorityCue, message: "Hold steady and keep breathing.", bodyRegion: nil, priority: 20, frame: frame))

        let required = [pose.shoulder, support, pose.hip, ankle]
        let metrics = ["bodyLineDeviation": abs(hipOffset), "hipSagScore": hipSag, "pikeScore": pike, "shoulderStackScore": shoulderStack]
        return ExerciseAnalysisResult(exerciseId: ExerciseID.plank, exercise: "Plank", viewMode: .side, phase: .holding, repCount: 0, holdDurationMs: holdDuration, metrics: metrics, cues: RuleDebouncer.highestPriorityCue(from: cues).map { [$0] } ?? [], debugValues: metrics, analyzerHealth: .ready, confidenceSummary: AnalyzerUtilities.confidenceSummary(points: required))
    }

    private func interpolatedY(onLineFrom a: CGPoint, to b: CGPoint, atX x: Double) -> Double {
        let dx = b.x - a.x
        guard abs(dx) > 0.0001 else { return (a.y + b.y) / 2 }
        let t = (x - a.x) / dx
        return a.y + t * (b.y - a.y)
    }

    private mutating func debounced(id: String, active: Bool, message: String, bodyRegion: String?, priority: Int, frame: PoseFrame) -> [FeedbackCue] {
        guard let cue = debouncer.evaluate(ruleID: id, isTrue: active, timestampMs: frame.timestampMs, makeCue: {
            AnalyzerUtilities.cue(id: id, exerciseId: ExerciseID.plank, message: message, severity: .info, priority: priority, bodyRegion: bodyRegion, phase: .holding, timestampMs: $0)
        }) else { return [] }
        return [cue]
    }
}
