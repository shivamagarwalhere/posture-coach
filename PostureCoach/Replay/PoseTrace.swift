import Foundation

enum PoseTraceScenario: String, CaseIterable, Equatable {
    case normal
    case lowConfidence
    case outOfFrame
    case partialNoRep
    case mainCue
    case wrongView
    case jitter
    case frameDrop
    case timestampGap
}

struct PoseTraceDurationRange: Equatable {
    var lowerBoundMs: Int
    var upperBoundMs: Int

    func contains(_ value: Int) -> Bool {
        value >= lowerBoundMs && value <= upperBoundMs
    }
}

struct PoseTraceExpectedOutcome: Equatable {
    var expectedRepCount: Int?
    var expectedHoldDurationRange: PoseTraceDurationRange?
    var expectedCueIds: Set<String>
    var prohibitedCueIds: Set<String>
    var expectedAnalyzerHealth: AnalyzerHealth?
    var expectedPhaseSequence: [ExercisePhase]?

    init(
        expectedRepCount: Int? = nil,
        expectedHoldDurationRange: PoseTraceDurationRange? = nil,
        expectedCueIds: Set<String> = [],
        prohibitedCueIds: Set<String> = [],
        expectedAnalyzerHealth: AnalyzerHealth? = nil,
        expectedPhaseSequence: [ExercisePhase]? = nil
    ) {
        self.expectedRepCount = expectedRepCount
        self.expectedHoldDurationRange = expectedHoldDurationRange
        self.expectedCueIds = expectedCueIds
        self.prohibitedCueIds = prohibitedCueIds
        self.expectedAnalyzerHealth = expectedAnalyzerHealth
        self.expectedPhaseSequence = expectedPhaseSequence
    }
}

struct PoseTraceFrame: Equatable {
    var timestampMs: Int
    var landmarks: [BodyLandmark: PosePoint]
    var worldLandmarks: [BodyLandmark: PosePoint3D]
    var isValid: Bool
    var invalidReason: String?
    var confidenceOverrides: [BodyLandmark: Double]
    var metadata: [String: String]

    init(
        timestampMs: Int,
        landmarks: [BodyLandmark: PosePoint],
        worldLandmarks: [BodyLandmark: PosePoint3D] = [:],
        isValid: Bool = true,
        invalidReason: String? = nil,
        confidenceOverrides: [BodyLandmark: Double] = [:],
        metadata: [String: String] = [:]
    ) {
        self.timestampMs = timestampMs
        self.landmarks = landmarks
        self.worldLandmarks = worldLandmarks
        self.isValid = isValid
        self.invalidReason = invalidReason
        self.confidenceOverrides = confidenceOverrides
        self.metadata = metadata
    }

    func poseFrame(source: PoseSource = .synthetic) -> PoseFrame {
        PoseFrame(
            timestampMs: timestampMs,
            source: source,
            points: landmarks.mapValues { point in
                guard let confidence = confidenceOverrides[point.landmark] else { return point }
                return PosePoint(
                    landmark: point.landmark,
                    x: point.x,
                    y: point.y,
                    z: point.z,
                    visibility: confidence,
                    presence: confidence
                )
            },
            worldPoints: worldLandmarks,
            isValid: isValid,
            invalidReason: invalidReason
        )
    }
}

struct PoseTrace: Identifiable, Equatable {
    var id: String
    var exerciseId: String
    var viewMode: CameraViewMode
    var frameRate: Double
    var scenario: PoseTraceScenario
    var frames: [PoseTraceFrame]
    var expectedOutcomes: [PoseTraceExpectedOutcome]
    var notes: String
}

enum PoseTraceReplayMode: Equatable {
    case normalSpeed
    case fast
    case frameByFrame
}

struct PoseTraceReplayResult: Equatable {
    var traceId: String
    var results: [ExerciseAnalysisResult]
    var failures: [String]

    var finalResult: ExerciseAnalysisResult? {
        results.last
    }

    var matchedExpectations: Bool {
        failures.isEmpty
    }

    var markdownReport: String {
        var lines = [
            "# Pose Trace Replay",
            "",
            "- Trace: `\(traceId)`",
            "- Frames: \(results.count)",
            "- Result: \(matchedExpectations ? "passed" : "failed")"
        ]
        if let finalResult {
            lines.append("- Final phase: `\(finalResult.phase.rawValue)`")
            lines.append("- Final reps: \(finalResult.repCount)")
            if let hold = finalResult.holdDurationMs {
                lines.append("- Final hold: \(hold) ms")
            }
            let cueIds = finalResult.cues.map(\.id).joined(separator: ", ")
            lines.append("- Final cues: \(cueIds.isEmpty ? "none" : cueIds)")
        }
        if !failures.isEmpty {
            lines.append("")
            lines.append("## Failures")
            lines.append(contentsOf: failures.map { "- \($0)" })
        }
        return lines.joined(separator: "\n")
    }
}

enum PoseTracePlayer {
    static func replay(
        trace: PoseTrace,
        analyzer: inout any ExerciseAnalyzer,
        mode: PoseTraceReplayMode = .fast,
        resetAnalyzer: Bool = true
    ) -> PoseTraceReplayResult {
        if resetAnalyzer {
            analyzer.reset()
        }

        var results: [ExerciseAnalysisResult] = []
        for frame in orderedFrames(trace.frames, mode: mode) {
            results.append(analyzer.analyze(frame: frame.poseFrame()))
        }

        return PoseTraceReplayResult(
            traceId: trace.id,
            results: results,
            failures: validate(trace: trace, results: results)
        )
    }

    private static func orderedFrames(_ frames: [PoseTraceFrame], mode: PoseTraceReplayMode) -> [PoseTraceFrame] {
        switch mode {
        case .normalSpeed, .fast:
            return frames.sorted { $0.timestampMs < $1.timestampMs }
        case .frameByFrame:
            return frames
        }
    }

    private static func validate(trace: PoseTrace, results: [ExerciseAnalysisResult]) -> [String] {
        guard let final = results.last else {
            return ["Trace has no replayable frames."]
        }

        let allCueIds = Set(results.flatMap { $0.cues.map(\.id) })
        let phases = results.map(\.phase)
        var failures: [String] = []

        for expected in trace.expectedOutcomes {
            if let expectedRepCount = expected.expectedRepCount, final.repCount != expectedRepCount {
                failures.append("Expected \(expectedRepCount) reps, got \(final.repCount).")
            }
            if let range = expected.expectedHoldDurationRange {
                let hold = final.holdDurationMs ?? 0
                if !range.contains(hold) {
                    failures.append("Expected hold in \(range.lowerBoundMs)-\(range.upperBoundMs) ms, got \(hold) ms.")
                }
            }
            if let health = expected.expectedAnalyzerHealth, final.analyzerHealth != health {
                failures.append("Expected analyzer health \(health.rawValue), got \(final.analyzerHealth.rawValue).")
            }
            let missingCueIds = expected.expectedCueIds.subtracting(allCueIds)
            if !missingCueIds.isEmpty {
                failures.append("Missing expected cues: \(missingCueIds.sorted().joined(separator: ", ")).")
            }
            let prohibitedCueIds = expected.prohibitedCueIds.intersection(allCueIds)
            if !prohibitedCueIds.isEmpty {
                failures.append("Prohibited cues appeared: \(prohibitedCueIds.sorted().joined(separator: ", ")).")
            }
            if let expectedPhaseSequence = expected.expectedPhaseSequence,
               !contains(sequence: expectedPhaseSequence, in: phases) {
                failures.append("Expected phase sequence was not observed.")
            }
        }

        return failures
    }

    private static func contains(sequence: [ExercisePhase], in phases: [ExercisePhase]) -> Bool {
        guard !sequence.isEmpty else { return true }
        var cursor = 0
        for phase in phases where phase == sequence[cursor] {
            cursor += 1
            if cursor == sequence.count {
                return true
            }
        }
        return false
    }
}

struct PoseReplayHarnessReport: Equatable {
    var traceId: String
    var result: PoseTraceReplayResult
    var analyzerAvailable: Bool

    var markdown: String {
        guard analyzerAvailable else {
            return "# Pose Trace Replay\n\n- Trace: `\(traceId)`\n- Result: analyzer unavailable"
        }
        return result.markdownReport
    }
}

enum PoseReplayTestHarness {
    static func run(trace: PoseTrace) -> PoseReplayHarnessReport {
        guard var analyzer = ExerciseAnalyzerFactory.makeAnalyzer(
            exerciseId: trace.exerciseId,
            viewMode: trace.viewMode
        ) else {
            return PoseReplayHarnessReport(
                traceId: trace.id,
                result: PoseTraceReplayResult(traceId: trace.id, results: [], failures: ["Analyzer unavailable."]),
                analyzerAvailable: false
            )
        }

        let result = PoseTracePlayer.replay(trace: trace, analyzer: &analyzer)
        return PoseReplayHarnessReport(traceId: trace.id, result: result, analyzerAvailable: true)
    }
}
