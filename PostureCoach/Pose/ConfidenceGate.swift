import Foundation

struct ConfidenceGate {
    var minConfidence: Double = 0.45

    func hasRequiredConfidence(points: [PosePoint]) -> Bool {
        points.allSatisfy { $0.confidence >= minConfidence }
    }

    func validate(frame: PoseFrame, requiredLandmarks: [BodyLandmark]) -> ConfidenceGateResult {
        let missing = requiredLandmarks.filter { landmark in
            guard let point = frame.point(landmark) else { return true }
            return point.confidence < minConfidence
        }

        if missing.isEmpty {
            return ConfidenceGateResult(isValid: true, cue: nil)
        }

        return ConfidenceGateResult(
            isValid: false,
            cue: FeedbackCue(
                id: "move-into-frame",
                message: "Move fully into frame.",
                severity: .info,
                bodyRegion: nil,
                createdAtMs: frame.timestampMs
            )
        )
    }
}

struct ConfidenceGateResult {
    let isValid: Bool
    let cue: FeedbackCue?
}
