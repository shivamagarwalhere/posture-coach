import AVFoundation
import CoreGraphics
import Foundation
import MediaPipeTasksVision
import os
import UIKit

final class MediaPipePoseProvider: NSObject, PoseProvider {
    var onFrame: ((PoseFrame) -> Void)?
    var onError: ((PoseProviderError) -> Void)?
    var onStats: ((PoseProviderStats) -> Void)?

    private var poseLandmarker: PoseLandmarker?
    private var isRunning = false
    private var isProcessingFrame = false
    private var submittedAtMs: [Int: Double] = [:]
    private var submittedImageSizes: [Int: CGSize] = [:]
    private let imageOrientation: UIImage.Orientation
    private var throttler = FrameThrottler(targetFPS: 15)
    private var stats = PoseProviderStats()
    private var activeInferenceSignpost: OSSignpostIntervalState?

    init(imageOrientation: UIImage.Orientation = .right, targetFPS: Double = 15) {
        self.imageOrientation = imageOrientation
        self.throttler = FrameThrottler(targetFPS: targetFPS)
        super.init()
    }

    func start() throws {
        guard poseLandmarker == nil else {
            isRunning = true
            return
        }

        let manifestStatus = ModelManifestLoader.status()
        guard let modelPath = manifestStatus.modelPath else {
            let error = PoseProviderError.missingModel
            onError?(error)
            throw error
        }

        let options = PoseLandmarkerOptions()
        options.baseOptions.modelAssetPath = modelPath
        options.runningMode = .liveStream
        options.minPoseDetectionConfidence = 0.5
        options.minPosePresenceConfidence = 0.5
        options.minTrackingConfidence = 0.5
        options.numPoses = 1
        options.poseLandmarkerLiveStreamDelegate = self

        do {
            poseLandmarker = try PoseLandmarker(options: options)
            isRunning = true
        } catch {
            let providerError = PoseProviderError.initializationFailed(error.localizedDescription)
            onError?(providerError)
            throw providerError
        }
    }

    func stop() {
        isRunning = false
        isProcessingFrame = false
        throttler.reset()
        submittedAtMs.removeAll()
        submittedImageSizes.removeAll()
        activeInferenceSignpost = nil
    }

    func setTargetFPS(_ fps: Double) {
        throttler.targetFPS = fps
    }

    func process(sampleBuffer: CMSampleBuffer, timestampMs: Int) {
        guard isRunning, let poseLandmarker else { return }
        guard !isProcessingFrame else {
            recordDroppedFrame(reason: "busy")
            return
        }

        let decision = throttler.evaluate(timestampMs: timestampMs)
        guard decision.shouldProcess else {
            recordDroppedFrame(reason: decision.droppedReason)
            return
        }

        do {
            let image = try MPImage(sampleBuffer: sampleBuffer, orientation: imageOrientation)
            isProcessingFrame = true
            stats.submittedFrameCount += 1
            stats.lastDropReason = nil
            onStats?(stats)
            submittedAtMs[decision.timestampMs] = Date().timeIntervalSince1970 * 1_000
            submittedImageSizes[decision.timestampMs] = sampleBufferImageSize(sampleBuffer)
            activeInferenceSignpost = LocalSignpostLogger.beginPoseInference()
            try poseLandmarker.detectAsync(image: image, timestampInMilliseconds: decision.timestampMs)
        } catch {
            isProcessingFrame = false
            if let activeInferenceSignpost {
                LocalSignpostLogger.endPoseInference(activeInferenceSignpost)
                self.activeInferenceSignpost = nil
            }
            let providerError = PoseProviderError.processingFailed(error.localizedDescription)
            onError?(providerError)
        }
    }

    private func makePoseFrame(from result: PoseLandmarkerResult?, timestampMs: Int) -> PoseFrame {
        guard let result, let pose = result.landmarks.first else {
            return PoseFrame(
                timestampMs: timestampMs,
                source: .mediaPipe,
                points: [:],
                imageSize: submittedImageSizes.removeValue(forKey: timestampMs) ?? .zero,
                isValid: false,
                invalidReason: "No pose detected.",
                inferenceLatencyMs: latency(for: timestampMs)
            )
        }

        var points: [BodyLandmark: PosePoint] = [:]
        for (index, landmark) in pose.enumerated() {
            guard let bodyLandmark = BodyLandmark(rawValue: index) else { continue }
            points[bodyLandmark] = PosePoint(
                landmark: bodyLandmark,
                x: Double(landmark.x),
                y: Double(landmark.y),
                z: Double(landmark.z),
                visibility: landmark.visibility?.doubleValue ?? 1,
                presence: landmark.presence?.doubleValue ?? 1
            )
        }

        var worldPoints: [BodyLandmark: PosePoint3D] = [:]
        if let worldPose = result.worldLandmarks.first {
            for (index, landmark) in worldPose.enumerated() {
                guard let bodyLandmark = BodyLandmark(rawValue: index) else { continue }
                worldPoints[bodyLandmark] = PosePoint3D(
                    landmark: bodyLandmark,
                    x: Double(landmark.x),
                    y: Double(landmark.y),
                    z: Double(landmark.z),
                    visibility: landmark.visibility?.doubleValue ?? 1,
                    presence: landmark.presence?.doubleValue ?? 1
                )
            }
        }

        return PoseFrame(
            timestampMs: timestampMs,
            source: .mediaPipe,
            points: points,
            worldPoints: worldPoints,
            imageSize: submittedImageSizes.removeValue(forKey: timestampMs) ?? .zero,
            inferenceLatencyMs: latency(for: timestampMs)
        )
    }

    private func latency(for timestampMs: Int) -> Double? {
        guard let submitted = submittedAtMs.removeValue(forKey: timestampMs) else { return nil }
        return Date().timeIntervalSince1970 * 1_000 - submitted
    }

    private func sampleBufferImageSize(_ sampleBuffer: CMSampleBuffer) -> CGSize {
        guard let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return .zero }
        return CGSize(
            width: CVPixelBufferGetWidth(imageBuffer),
            height: CVPixelBufferGetHeight(imageBuffer)
        )
    }

    private func recordDroppedFrame(reason: String?) {
        stats.droppedFrameCount += 1
        stats.lastDropReason = reason
        onStats?(stats)
    }
}

extension MediaPipePoseProvider: PoseLandmarkerLiveStreamDelegate {
    func poseLandmarker(
        _ poseLandmarker: PoseLandmarker,
        didFinishDetection result: PoseLandmarkerResult?,
        timestampInMilliseconds: Int,
        error: Error?
    ) {
        isProcessingFrame = false
        if let activeInferenceSignpost {
            LocalSignpostLogger.endPoseInference(activeInferenceSignpost)
            self.activeInferenceSignpost = nil
        }

        if let error {
            onError?(.processingFailed(error.localizedDescription))
            return
        }

        let frame = makePoseFrame(from: result, timestampMs: timestampInMilliseconds)
        onFrame?(frame)
    }
}
