import Foundation
import os

struct PerformanceSnapshot {
    var cameraFPS: Double
    var poseFPS: Double
    var averageInferenceLatencyMs: Double
    var p50InferenceLatencyMs: Double
    var p95InferenceLatencyMs: Double
    var droppedFrames: Int
    var invalidPoseFrames: Int
    var lowConfidenceLandmarkCount: Int
    var thermalState: ProcessInfo.ThermalState
}

final class LocalPerformanceMonitor {
    private let lock = NSLock()
    private var cameraFrameTimes: [Date] = []
    private var poseFrameTimes: [Date] = []
    private var inferenceLatencies: [Double] = []
    private var droppedFrames = 0
    private var invalidPoseFrames = 0
    private var lowConfidenceLandmarkCount = 0

    func reset() {
        lock.withLock {
            cameraFrameTimes.removeAll()
            poseFrameTimes.removeAll()
            inferenceLatencies.removeAll()
            droppedFrames = 0
            invalidPoseFrames = 0
            lowConfidenceLandmarkCount = 0
        }
    }

    func recordCameraFrame(at date: Date = Date()) {
        lock.withLock {
            cameraFrameTimes.append(date)
            cameraFrameTimes = recent(cameraFrameTimes, now: date)
        }
    }

    func recordPoseFrame(latencyMs: Double?, at date: Date = Date()) {
        lock.withLock {
            poseFrameTimes.append(date)
            poseFrameTimes = recent(poseFrameTimes, now: date)
            if let latencyMs {
                inferenceLatencies.append(latencyMs)
                if inferenceLatencies.count > 240 {
                    inferenceLatencies.removeFirst(inferenceLatencies.count - 240)
                }
            }
        }
    }

    func recordDroppedFrame() {
        lock.withLock {
            droppedFrames += 1
        }
    }

    func recordInvalidPose(lowConfidenceCount: Int) {
        lock.withLock {
            invalidPoseFrames += 1
            lowConfidenceLandmarkCount += lowConfidenceCount
        }
    }

    func snapshot(now: Date = Date(), thermalState: ProcessInfo.ThermalState = ProcessInfo.processInfo.thermalState) -> PerformanceSnapshot {
        lock.withLock {
            cameraFrameTimes = recent(cameraFrameTimes, now: now)
            poseFrameTimes = recent(poseFrameTimes, now: now)
            let sortedLatencies = inferenceLatencies.sorted()
            return PerformanceSnapshot(
                cameraFPS: framesPerSecond(cameraFrameTimes, now: now),
                poseFPS: framesPerSecond(poseFrameTimes, now: now),
                averageInferenceLatencyMs: average(inferenceLatencies),
                p50InferenceLatencyMs: percentile(sortedLatencies, percentile: 0.50),
                p95InferenceLatencyMs: percentile(sortedLatencies, percentile: 0.95),
                droppedFrames: droppedFrames,
                invalidPoseFrames: invalidPoseFrames,
                lowConfidenceLandmarkCount: lowConfidenceLandmarkCount,
                thermalState: thermalState
            )
        }
    }

    private func recent(_ dates: [Date], now: Date) -> [Date] {
        dates.filter { now.timeIntervalSince($0) <= 1.0 }
    }

    private func framesPerSecond(_ dates: [Date], now: Date) -> Double {
        let recentDates = recent(dates, now: now)
        guard recentDates.count > 1 else { return Double(recentDates.count) }
        let elapsed = max(now.timeIntervalSince(recentDates.first ?? now), 0.001)
        return Double(recentDates.count - 1) / elapsed
    }

    private func average(_ values: [Double]) -> Double {
        guard !values.isEmpty else { return 0 }
        return values.reduce(0, +) / Double(values.count)
    }

    private func percentile(_ sortedValues: [Double], percentile: Double) -> Double {
        guard !sortedValues.isEmpty else { return 0 }
        let index = Int((Double(sortedValues.count - 1) * percentile).rounded())
        return sortedValues[PoseMath.clamp(index, min: 0, max: sortedValues.count - 1)]
    }
}

private extension NSLock {
    func withLock<T>(_ body: () throws -> T) rethrows -> T {
        lock()
        defer { unlock() }
        return try body()
    }
}
