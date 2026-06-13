import Foundation

struct OverheadPressAnalyzer: ExerciseAnalyzer {
    private let calibration: ExerciseCalibrationSnapshot
    private var debouncer = RuleDebouncer()
    private var phase: ExercisePhase = .top
    private var repCount = 0
    private var sawOverhead = false
    private var previousWristY: Double?
    private var loweringStartedAtMs: Int?

    init(calibration: ExerciseCalibrationSnapshot) {
        self.calibration = calibration
    }

    mutating func reset() {
        debouncer.reset()
        phase = .top
        repCount = 0
        sawOverhead = false
        previousWristY = nil
        loweringStartedAtMs = nil
    }

    mutating func analyze(frame: PoseFrame) -> ExerciseAnalysisResult {
        let requiredLandmarks: [BodyLandmark] = [.leftShoulder, .rightShoulder, .leftElbow, .rightElbow, .leftWrist, .rightWrist, .leftHip, .rightHip]
        guard let points = AnalyzerUtilities.requiredPoints(requiredLandmarks, in: frame),
              let leftShoulder = frame.point(.leftShoulder),
              let rightShoulder = frame.point(.rightShoulder),
              let leftElbow = frame.point(.leftElbow),
              let rightElbow = frame.point(.rightElbow),
              let leftWrist = frame.point(.leftWrist),
              let rightWrist = frame.point(.rightWrist)
        else {
            return AnalyzerUtilities.missingPoseResult(exerciseId: ExerciseID.overheadPress, exerciseName: "Overhead Press", viewMode: .front, phase: phase, repCount: repCount, timestampMs: frame.timestampMs, message: "Keep your hands and shoulders in frame.")
        }

        let leftElbowAngle = PoseMath.angleDegrees(a: leftShoulder.cgPoint, b: leftElbow.cgPoint, c: leftWrist.cgPoint)
        let rightElbowAngle = PoseMath.angleDegrees(a: rightShoulder.cgPoint, b: rightElbow.cgPoint, c: rightWrist.cgPoint)
        let averageElbowAngle = (leftElbowAngle + rightElbowAngle) / 2
        let wristY = (leftWrist.y + rightWrist.y) / 2
        let shoulderY = (leftShoulder.y + rightShoulder.y) / 2
        let wristDrift = abs((leftWrist.x - leftShoulder.x) - (rightShoulder.x - rightWrist.x))
        let symmetry = abs(leftElbowAngle - rightElbowAngle)
        let movingUp = wristY < (previousWristY ?? wristY) - 0.01
        let movingDown = wristY > (previousWristY ?? wristY) + 0.01
        let overhead = wristY < shoulderY - 0.12 && averageElbowAngle > 145
        let rack = wristY > shoulderY - 0.02

        switch phase {
        case .top, .completed, .idle:
            if movingUp { phase = .pressing }
        case .pressing:
            if overhead {
                phase = .overhead
                sawOverhead = true
            }
        case .overhead:
            if movingDown {
                phase = .lowering
                loweringStartedAtMs = frame.timestampMs
            }
        case .lowering:
            if rack {
                if sawOverhead { repCount += 1 }
                sawOverhead = false
                phase = .completed
            }
        default:
            break
        }
        previousWristY = wristY

        let loweringDuration = loweringStartedAtMs.map { frame.timestampMs - $0 } ?? Int.max
        var cues: [FeedbackCue] = []
        cues.append(contentsOf: debounced(id: "press-uneven", active: symmetry > 22, message: "Press both arms evenly.", bodyRegion: "arms", priority: 80, frame: frame))
        cues.append(contentsOf: debounced(id: "press-incomplete-top", active: phase == .overhead && averageElbowAngle < 155, message: "Finish with your arms fully overhead if comfortable.", bodyRegion: "arms", priority: 75, frame: frame))
        cues.append(contentsOf: debounced(id: "press-fast-lowering", active: phase == .lowering && loweringDuration < 500, message: "Lower the weight with control.", bodyRegion: "tempo", priority: 65, frame: frame))
        cues.append(contentsOf: debounced(id: "press-path-drift", active: wristDrift > 0.20, message: "Keep the press path steady.", bodyRegion: "arms", priority: 60, frame: frame))

        let metrics = ["leftElbowAngle": leftElbowAngle, "rightElbowAngle": rightElbowAngle, "leftRightSymmetry": symmetry, "wristPathDrift": wristDrift]
        return ExerciseAnalysisResult(exerciseId: ExerciseID.overheadPress, exercise: "Overhead Press", viewMode: .front, phase: phase, repCount: repCount, metrics: metrics, cues: RuleDebouncer.highestPriorityCue(from: cues).map { [$0] } ?? [], debugValues: metrics, analyzerHealth: .ready, confidenceSummary: AnalyzerUtilities.confidenceSummary(points: points))
    }

    private mutating func debounced(id: String, active: Bool, message: String, bodyRegion: String, priority: Int, frame: PoseFrame) -> [FeedbackCue] {
        guard let cue = debouncer.evaluate(ruleID: id, isTrue: active, timestampMs: frame.timestampMs, makeCue: {
            AnalyzerUtilities.cue(id: id, exerciseId: ExerciseID.overheadPress, message: message, priority: priority, bodyRegion: bodyRegion, phase: phase, timestampMs: $0)
        }) else { return [] }
        return [cue]
    }
}
