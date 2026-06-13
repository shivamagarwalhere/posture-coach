import CoreGraphics
import Foundation

struct SquatAnalyzer: ExerciseAnalyzer {
    private enum Side {
        case left
        case right
    }

    private struct SidePose {
        let side: Side
        let shoulder: PosePoint
        let hip: PosePoint
        let knee: PosePoint
        let ankle: PosePoint
        let heel: PosePoint
        let footIndex: PosePoint

        var averageConfidence: Double {
            [shoulder, hip, knee, ankle, heel, footIndex].map(\.confidence).reduce(0, +) / 6
        }
    }

    private struct Metrics {
        var kneeAngle: Double
        var hipAngle: Double
        var torsoLean: Double
        var depth: Double
        var hipVelocityY: Double
        var footMovement: Double
        var descentDuration: Double
        var ascentDuration: Double
    }

    private let confidenceGate = ConfidenceGate(minConfidence: 0.45)
    private var debouncer = RuleDebouncer()
    private var calibration: SquatCalibration
    private var phase: ExercisePhase = .standing
    private var repCount = 0
    private var previousFrame: PoseFrame?
    private var previousMetrics: Metrics?
    private var descentStartMs: Int?
    private var ascentStartMs: Int?
    private var latestDescentDurationMs: Int?
    private var latestAscentDurationMs: Int?
    private var sawBottomInCurrentRep = false
    private var incompleteLockoutPending = false
    private var consecutiveInvalidFrames = 0
    private var bottomCandidateSinceMs: Int?

    init(calibration: SquatCalibration = .conservativeDefault) {
        self.calibration = calibration
    }

    mutating func updateCalibration(_ calibration: SquatCalibration) {
        self.calibration = calibration
        reset()
    }

    mutating func reset() {
        phase = .standing
        repCount = 0
        previousFrame = nil
        previousMetrics = nil
        descentStartMs = nil
        ascentStartMs = nil
        latestDescentDurationMs = nil
        latestAscentDurationMs = nil
        sawBottomInCurrentRep = false
        incompleteLockoutPending = false
        consecutiveInvalidFrames = 0
        bottomCandidateSinceMs = nil
        debouncer.reset()
    }

    mutating func analyze(frame: PoseFrame) -> ExerciseAnalysisResult {
        guard frame.isValid, let sidePose = selectSidePose(from: frame) else {
            consecutiveInvalidFrames += 1
            if consecutiveInvalidFrames > 5 {
                resetActiveRep()
            }
            let cue = FeedbackCue(
                id: "move-into-frame",
                message: "Move fully into frame.",
                severity: .info,
                bodyRegion: nil,
                createdAtMs: frame.timestampMs
            )
            return ExerciseAnalysisResult(
                exercise: "Squat",
                phase: phase,
                repCount: repCount,
                metrics: [:],
                cues: [cue],
                debugValues: [:],
                analyzerHealth: .outOfFrame,
                confidenceSummary: .empty,
                recommendedUserAction: "Move fully into frame."
            )
        }
        consecutiveInvalidFrames = 0

        let metrics = calculateMetrics(sidePose: sidePose, frame: frame)
        let displayPhase = updatePhase(frame: frame, metrics: metrics)
        let cues = evaluateRules(frame: frame, metrics: metrics, displayPhase: displayPhase, sidePose: sidePose)

        previousFrame = frame
        previousMetrics = metrics

        let values = metricDictionary(metrics)
        return ExerciseAnalysisResult(
            exercise: "Squat",
            phase: displayPhase,
            repCount: repCount,
            metrics: values,
            cues: cues,
            debugValues: values
        )
    }

    private mutating func resetActiveRep() {
        phase = .standing
        previousFrame = nil
        previousMetrics = nil
        descentStartMs = nil
        ascentStartMs = nil
        latestDescentDurationMs = nil
        latestAscentDurationMs = nil
        sawBottomInCurrentRep = false
        incompleteLockoutPending = false
        bottomCandidateSinceMs = nil
    }

    private func selectSidePose(from frame: PoseFrame) -> SidePose? {
        let left = makeSidePose(
            side: .left,
            frame: frame,
            shoulder: .leftShoulder,
            hip: .leftHip,
            knee: .leftKnee,
            ankle: .leftAnkle,
            heel: .leftHeel,
            footIndex: .leftFootIndex
        )
        let right = makeSidePose(
            side: .right,
            frame: frame,
            shoulder: .rightShoulder,
            hip: .rightHip,
            knee: .rightKnee,
            ankle: .rightAnkle,
            heel: .rightHeel,
            footIndex: .rightFootIndex
        )

        return [left, right]
            .compactMap { $0 }
            .filter { confidenceGate.hasRequiredConfidence(points: [$0.shoulder, $0.hip, $0.knee, $0.ankle, $0.heel, $0.footIndex]) }
            .max { $0.averageConfidence < $1.averageConfidence }
    }

    private func makeSidePose(
        side: Side,
        frame: PoseFrame,
        shoulder: BodyLandmark,
        hip: BodyLandmark,
        knee: BodyLandmark,
        ankle: BodyLandmark,
        heel: BodyLandmark,
        footIndex: BodyLandmark
    ) -> SidePose? {
        guard
            let shoulderPoint = frame.point(shoulder),
            let hipPoint = frame.point(hip),
            let kneePoint = frame.point(knee),
            let anklePoint = frame.point(ankle),
            let heelPoint = frame.point(heel),
            let footIndexPoint = frame.point(footIndex)
        else { return nil }

        return SidePose(
            side: side,
            shoulder: shoulderPoint,
            hip: hipPoint,
            knee: kneePoint,
            ankle: anklePoint,
            heel: heelPoint,
            footIndex: footIndexPoint
        )
    }

    private func calculateMetrics(sidePose: SidePose, frame: PoseFrame) -> Metrics {
        let torsoLength = Swift.max(
            Swift.max(PoseMath.distance(sidePose.shoulder.cgPoint, sidePose.hip.cgPoint), calibration.torsoLength),
            0.001
        )
        let kneeAngle = PoseMath.angleDegrees(
            a: sidePose.hip.cgPoint,
            b: sidePose.knee.cgPoint,
            c: sidePose.ankle.cgPoint
        )
        let hipAngle = PoseMath.angleDegrees(
            a: sidePose.shoulder.cgPoint,
            b: sidePose.hip.cgPoint,
            c: sidePose.knee.cgPoint
        )
        let torsoLean = PoseMath.vectorAngleToVertical(from: sidePose.hip.cgPoint, to: sidePose.shoulder.cgPoint)
        let depth = PoseMath.normalizedDistance(sidePose.hip.y - sidePose.knee.y, by: torsoLength)
        let footMovement = max(
            PoseMath.distance(sidePose.heel.cgPoint, calibration.standingFootHeel),
            PoseMath.distance(sidePose.footIndex.cgPoint, calibration.standingFootIndex)
        ) / torsoLength

        var hipVelocityY = 0.0
        if
            let previousFrame,
            let previousSidePose = selectSidePose(from: previousFrame)
        {
            let dtSeconds = max(Double(frame.timestampMs - previousFrame.timestampMs) / 1_000, 0.001)
            hipVelocityY = (sidePose.hip.y - previousSidePose.hip.y) / dtSeconds
        }

        return Metrics(
            kneeAngle: kneeAngle,
            hipAngle: hipAngle,
            torsoLean: torsoLean,
            depth: depth,
            hipVelocityY: hipVelocityY,
            footMovement: footMovement,
            descentDuration: Double(latestDescentDurationMs ?? 0) / 1_000,
            ascentDuration: Double(latestAscentDurationMs ?? 0) / 1_000
        )
    }

    private mutating func updatePhase(frame: PoseFrame, metrics: Metrics) -> ExercisePhase {
        let timestamp = frame.timestampMs
        let standing = isStanding(metrics)
        let hipDropFromStanding = normalizedHipDrop(frame: frame)
        let kneeFlexedMeaningfully = metrics.kneeAngle < calibration.standingKneeAngle - 12
        let movingDown = metrics.hipVelocityY > 0.035
        let movingUp = metrics.hipVelocityY < -0.035
        let kneeDecreasing = previousMetrics.map { metrics.kneeAngle < $0.kneeAngle - 1.5 } ?? false
        let kneeIncreasing = previousMetrics.map { metrics.kneeAngle > $0.kneeAngle + 1.5 } ?? false
        var displayPhase = phase

        switch phase {
        case .idle:
            phase = standing ? .standing : .descending
            displayPhase = phase

        case .standing, .completed:
            if movingDown && kneeFlexedMeaningfully && hipDropFromStanding > 0.10 {
                phase = .descending
                descentStartMs = timestamp
                latestDescentDurationMs = nil
                latestAscentDurationMs = nil
                sawBottomInCurrentRep = false
                displayPhase = .descending
            } else {
                phase = .standing
                displayPhase = .standing
            }

        case .descending:
            if bottomCandidateIsStable(
                timestampMs: timestamp,
                metrics: metrics,
                hipDropFromStanding: hipDropFromStanding,
                kneeDecreasing: kneeDecreasing
            ) {
                phase = .bottom
                sawBottomInCurrentRep = true
                latestDescentDurationMs = descentStartMs.map { timestamp - $0 }
                displayPhase = .bottom
            } else if movingUp && kneeIncreasing && hipDropFromStanding > 0.10 {
                phase = .ascending
                ascentStartMs = timestamp
                latestDescentDurationMs = descentStartMs.map { timestamp - $0 }
                bottomCandidateSinceMs = nil
                displayPhase = .ascending
            } else {
                displayPhase = .descending
            }

        case .bottom:
            if movingUp || kneeIncreasing {
                phase = .ascending
                ascentStartMs = timestamp
                bottomCandidateSinceMs = nil
                displayPhase = .ascending
            } else {
                displayPhase = .bottom
            }

        case .ascending:
            if standing {
                repCount += sawBottomInCurrentRep ? 1 : 0
                latestAscentDurationMs = ascentStartMs.map { timestamp - $0 }
                incompleteLockoutPending = metrics.kneeAngle < calibration.standingKneeAngle - 5
                phase = .standing
                displayPhase = .completed
            } else {
                displayPhase = .ascending
            }
        }

        if !incompleteLockoutPending || metrics.kneeAngle >= calibration.standingKneeAngle - 3 {
            incompleteLockoutPending = false
        }

        return displayPhase
    }

    private func isStanding(_ metrics: Metrics) -> Bool {
        metrics.kneeAngle > calibration.standingKneeAngle - 10 &&
            abs(metrics.depth) > 0.45
    }

    private func shouldEnterBottom(metrics: Metrics, hipDropFromStanding: Double, kneeDecreasing: Bool) -> Bool {
        guard hipDropFromStanding > 0.12 else { return false }
        if metrics.kneeAngle < 115 { return true }
        if abs(metrics.hipVelocityY) < 0.025 && !kneeDecreasing { return true }
        return false
    }

    private mutating func bottomCandidateIsStable(
        timestampMs: Int,
        metrics: Metrics,
        hipDropFromStanding: Double,
        kneeDecreasing: Bool
    ) -> Bool {
        guard shouldEnterBottom(metrics: metrics, hipDropFromStanding: hipDropFromStanding, kneeDecreasing: kneeDecreasing) else {
            bottomCandidateSinceMs = nil
            return false
        }

        if bottomCandidateSinceMs == nil {
            bottomCandidateSinceMs = timestampMs
        }
        return timestampMs - (bottomCandidateSinceMs ?? timestampMs) >= 120
    }

    private func normalizedHipDrop(frame: PoseFrame) -> Double {
        guard let sidePose = selectSidePose(from: frame) else { return 0 }
        let reference = max(calibration.torsoLength, 0.001)
        return (sidePose.hip.y - calibration.standingHipY) / reference
    }

    private mutating func evaluateRules(
        frame: PoseFrame,
        metrics: Metrics,
        displayPhase: ExercisePhase,
        sidePose: SidePose
    ) -> [FeedbackCue] {
        var emitted: [FeedbackCue] = []

        let shallow = displayPhase == .bottom && metrics.depth < -0.04
        if let cue = debouncer.evaluate(ruleID: "shallow-squat", isTrue: shallow, timestampMs: frame.timestampMs, makeCue: {
            FeedbackCue(
                id: "shallow-squat",
                message: "Lower a little more if comfortable.",
                severity: .info,
                bodyRegion: "hips",
                createdAtMs: $0
            )
        }) {
            emitted.append(cue)
        }

        let torsoLeanActive = displayPhase == .descending || displayPhase == .bottom
        let excessiveTorsoLean = torsoLeanActive && metrics.torsoLean > calibration.comfortableBottomTorsoLean + 10
        if let cue = debouncer.evaluate(ruleID: "excessive-torso-lean", isTrue: excessiveTorsoLean, timestampMs: frame.timestampMs, makeCue: {
            FeedbackCue(
                id: "excessive-torso-lean",
                message: "Keep your chest slightly taller.",
                severity: .warning,
                bodyRegion: "torso",
                createdAtMs: $0
            )
        }) {
            emitted.append(cue)
        }

        let fastDescent = (displayPhase == .bottom || displayPhase == .ascending) &&
            (latestDescentDurationMs ?? Int.max) < 650
        if let cue = debouncer.evaluate(ruleID: "uncontrolled-descent", isTrue: fastDescent, timestampMs: frame.timestampMs, makeCue: {
            FeedbackCue(
                id: "uncontrolled-descent",
                message: "Slow down the lowering phase.",
                severity: .warning,
                bodyRegion: "tempo",
                createdAtMs: $0
            )
        }) {
            emitted.append(cue)
        }

        let footUnstable = metrics.footMovement > 0.12
        if let cue = debouncer.evaluate(ruleID: "foot-instability", isTrue: footUnstable, timestampMs: frame.timestampMs, makeCue: {
            FeedbackCue(
                id: "foot-instability",
                message: "Keep your feet planted.",
                severity: .warning,
                bodyRegion: "feet",
                createdAtMs: $0
            )
        }) {
            emitted.append(cue)
        }

        let incompleteLockout = incompleteLockoutPending && metrics.kneeAngle < calibration.standingKneeAngle - 5
        if let cue = debouncer.evaluate(ruleID: "incomplete-lockout", isTrue: incompleteLockout, timestampMs: frame.timestampMs, makeCue: {
            FeedbackCue(
                id: "incomplete-lockout",
                message: "Stand fully tall before the next rep.",
                severity: .info,
                bodyRegion: "knees",
                createdAtMs: $0
            )
        }) {
            emitted.append(cue)
        }

        if let highest = RuleDebouncer.highestPriorityCue(from: emitted) {
            return [highest]
        }
        return []
    }

    private func metricDictionary(_ metrics: Metrics) -> [String: Double] {
        [
            "kneeAngle": metrics.kneeAngle,
            "hipAngle": metrics.hipAngle,
            "torsoLean": metrics.torsoLean,
            "depth": metrics.depth,
            "hipVelocityY": metrics.hipVelocityY,
            "footMovement": metrics.footMovement,
            "descentDuration": Double(latestDescentDurationMs ?? 0) / 1_000,
            "ascentDuration": Double(latestAscentDurationMs ?? 0) / 1_000
        ]
    }
}
