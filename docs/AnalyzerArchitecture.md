# Analyzer Architecture

## Registry

`ExerciseRegistry` is the central list of supported exercises. Each `ExerciseDefinition` declares supported views, equipment, instructions, calibration types, primary landmarks, and limitations.

## Factory

`ExerciseAnalyzerFactory` creates an analyzer for an exercise id and camera view. Unsupported combinations return `UnsupportedExerciseAnalyzer` instead of guessing.

## Protocol

Analyzers implement:

```swift
mutating func reset()
mutating func analyze(frame: PoseFrame) -> ExerciseAnalysisResult
```

Results include exercise id, camera view, phase, reps, hold duration, metrics, cues, analyzer health, confidence summary, and optional recommended action.

## Calibration

`ExerciseCalibrationSnapshot` stores exercise/view-specific local calibration. `CalibrationService` looks up saved snapshots and falls back to `DefaultThresholdsProvider`.

## Fixtures

`PoseFixtureBuilder` creates normalized camera-free synthetic frames for tests. Fixture tests should cover normal movement, main cue cases, low confidence, out of frame, jitter, and no double-counting.

## Debouncing

Rules use `RuleDebouncer` with persistence and cooldown. UI shows one highest-priority cue at a time.

## Setup Quality

`ExerciseSetupQualityChecker` inspects selected exercise/view geometry and returns deterministic setup suggestions. It does not auto-switch exercises.

## Session Storage

`WorkoutSession` stores local summaries only. Raw frames, images, videos, and raw landmark histories are not stored by default.
