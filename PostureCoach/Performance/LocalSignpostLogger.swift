import Foundation
import os

enum LocalSignpostLogger {
    private static let signposter = OSSignposter(subsystem: "PostureCoach", category: "LocalPerformance")
    private static let logger = Logger(subsystem: "PostureCoach", category: "LocalPerformance")

    static func cameraFrameReceived() {
        logger.debug("Camera frame received")
    }

    static func beginPoseInference() -> OSSignpostIntervalState {
        signposter.beginInterval("Pose inference")
    }

    static func endPoseInference(_ state: OSSignpostIntervalState) {
        signposter.endInterval("Pose inference", state)
    }

    static func beginAnalyzer() -> OSSignpostIntervalState {
        signposter.beginInterval("Analyzer")
    }

    static func endAnalyzer(_ state: OSSignpostIntervalState) {
        signposter.endInterval("Analyzer", state)
    }

    static func uiUpdate() {
        logger.debug("UI update")
    }

    static func sessionStarted() {
        logger.info("Session started")
    }

    static func sessionEnded() {
        logger.info("Session ended")
    }
}
