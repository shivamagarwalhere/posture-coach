import AVFoundation
import Foundation

final class VisionPoseProvider: PoseProvider {
    var onFrame: ((PoseFrame) -> Void)?
    var onError: ((PoseProviderError) -> Void)?
    var onStats: ((PoseProviderStats) -> Void)?

    func start() throws {
        throw PoseProviderError.unavailable("Apple Vision pose fallback is not enabled in this MVP.")
    }

    func stop() {}

    func process(sampleBuffer: CMSampleBuffer, timestampMs: Int) {
        onError?(.unavailable("Apple Vision pose fallback is not enabled in this MVP."))
    }

    func setTargetFPS(_ fps: Double) {}
}
