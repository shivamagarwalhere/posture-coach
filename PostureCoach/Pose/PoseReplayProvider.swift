#if DEBUG
import AVFoundation
import Foundation

final class PoseReplayProvider: PoseProvider {
    var onFrame: ((PoseFrame) -> Void)?
    var onError: ((PoseProviderError) -> Void)?
    var onStats: ((PoseProviderStats) -> Void)?

    private var trace: PoseTrace?
    private var frameIndex = 0
    private var isRunning = false
    private var stats = PoseProviderStats()
    private var targetFPS: Double = 15

    init(trace: PoseTrace? = nil) {
        self.trace = trace
    }

    func load(trace: PoseTrace) {
        self.trace = trace
        frameIndex = 0
        stats = PoseProviderStats()
    }

    func start() throws {
        guard trace != nil else {
            throw PoseProviderError.unavailable("No replay trace loaded.")
        }
        isRunning = true
        frameIndex = 0
    }

    func stop() {
        isRunning = false
    }

    func process(sampleBuffer: CMSampleBuffer, timestampMs: Int) {
        _ = emitNextFrame()
    }

    func setTargetFPS(_ fps: Double) {
        targetFPS = max(1, fps)
    }

    @discardableResult
    func emitNextFrame() -> Bool {
        guard isRunning, let trace else { return false }
        guard frameIndex < trace.frames.count else {
            isRunning = false
            return false
        }

        stats.submittedFrameCount += 1
        onFrame?(trace.frames[frameIndex].poseFrame())
        onStats?(stats)
        frameIndex += 1
        return true
    }

    func playFast() {
        while emitNextFrame() {}
    }
}
#endif
