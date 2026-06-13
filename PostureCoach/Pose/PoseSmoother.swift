import Foundation

final class PoseSmoother {
    private let alpha: Double
    private let staleAfterMs: Int
    private var lastPoints: [BodyLandmark: PosePoint] = [:]
    private var lastSeenMs: [BodyLandmark: Int] = [:]

    init(alpha: Double = 0.35, staleAfterMs: Int = 180) {
        self.alpha = alpha
        self.staleAfterMs = staleAfterMs
    }

    func reset() {
        lastPoints.removeAll()
        lastSeenMs.removeAll()
    }

    func smooth(_ frame: PoseFrame) -> PoseFrame {
        var output = frame
        var smoothed: [BodyLandmark: PosePoint] = [:]
        var staleCriticalPoint = false

        for landmark in BodyLandmark.allCases {
            if let point = frame.point(landmark) {
                let previous = lastPoints[landmark]
                let next = smooth(point: point, previous: previous)
                smoothed[landmark] = next
                lastPoints[landmark] = next
                lastSeenMs[landmark] = frame.timestampMs
            } else if let previous = lastPoints[landmark], let seenAt = lastSeenMs[landmark] {
                if frame.timestampMs - seenAt <= staleAfterMs {
                    smoothed[landmark] = previous
                } else {
                    staleCriticalPoint = true
                }
            }
        }

        output.points = smoothed
        if staleCriticalPoint {
            output.isValid = false
            output.invalidReason = "Pose landmarks are stale."
        }
        return output
    }

    private func smooth(point: PosePoint, previous: PosePoint?) -> PosePoint {
        guard let previous else { return point }

        var smoothed = point
        smoothed.x = alpha * point.x + (1 - alpha) * previous.x
        smoothed.y = alpha * point.y + (1 - alpha) * previous.y
        smoothed.z = alpha * point.z + (1 - alpha) * previous.z
        smoothed.visibility = max(point.visibility, previous.visibility * 0.95)
        smoothed.presence = max(point.presence, previous.presence * 0.95)
        return smoothed
    }
}
