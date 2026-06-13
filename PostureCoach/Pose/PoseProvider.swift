import AVFoundation
import Foundation

enum PoseProviderError: LocalizedError, Equatable {
    case missingModel
    case initializationFailed(String)
    case processingFailed(String)
    case unavailable(String)

    var errorDescription: String? {
        switch self {
        case .missingModel:
            return "pose_landmarker_lite.task is missing. Add the local MediaPipe pose model to the app bundle, then rebuild."
        case .initializationFailed(let message):
            return "Pose landmarker could not start: \(message)"
        case .processingFailed(let message):
            return "Pose frame could not be processed: \(message)"
        case .unavailable(let message):
            return message
        }
    }
}

protocol PoseProvider: AnyObject {
    var onFrame: ((PoseFrame) -> Void)? { get set }
    var onError: ((PoseProviderError) -> Void)? { get set }
    var onStats: ((PoseProviderStats) -> Void)? { get set }

    func start() throws
    func stop()
    func process(sampleBuffer: CMSampleBuffer, timestampMs: Int)
    func setTargetFPS(_ fps: Double)
}

struct PoseProviderStats: Equatable {
    var droppedFrameCount: Int = 0
    var submittedFrameCount: Int = 0
    var lastDropReason: String?
}
