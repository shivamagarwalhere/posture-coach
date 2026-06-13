# AGENTS.md

## Project Purpose

PostureCoach is an offline iOS exercise form feedback app. It uses the device camera, local pose estimation, skeleton overlays, deterministic analyzers, replay traces, and local summaries to provide conservative movement feedback for common exercises.

## Offline And Privacy Rules

- No runtime network clients.
- No LLMs, OpenAI APIs, cloud inference, remote config, accounts, login, backend services, subscriptions, ads, analytics SDKs, or crash SDKs.
- No WebKit or web views.
- No raw video persistence.
- No raw camera-frame persistence.
- Do not upload frames, images, landmarks, workouts, diagnostics, or logs.
- Store only local calibration, local app settings, local exercise summaries, and local aggregated cue counts.

## Architecture Summary

- SwiftUI app lifecycle.
- AVFoundation camera layer.
- `CameraService` is queue-backed; do not move AVFoundation session/capture work to `@MainActor`.
- MediaPipeTasksVision pose provider behind `PoseProvider`.
- Internal `PoseFrame` model isolates app code from MediaPipe types.
- Deterministic synthetic traces live under `PostureCoach/Replay`.
- Debug-only pose replay uses `PoseReplayProvider` behind `#if DEBUG`.
- Exercise definitions live in `ExerciseRegistry`.
- Analyzer creation goes through `ExerciseAnalyzerFactory`.
- Exercise-specific analyzers implement `ExerciseAnalyzer`.
- Calibration defaults and saved calibration snapshots go through `CalibrationService`.
- Session summaries are SwiftData local-only records.
- Concurrency policy is documented in `docs/ConcurrencyAndThreading.md`.

## Analyzer Conventions

- Start with confidence gating and required landmark checks.
- Normalize distances by body-relative lengths such as torso, hip width, ankle width, or shoulder width.
- Prefer conservative rules over overconfident interpretation.
- Use debounced cues with one active cue at a time.
- Return `AnalyzerHealth` when pose, view, or confidence is not suitable.
- Do not leak MediaPipe API types outside the pose provider layer.
- Add or update pose traces when changing analyzer thresholds, phases, cue IDs, or supported views.

## Feedback Wording Rules

- Use "movement feedback" or "form feedback."
- Keep cues short, practical, and non-medical.
- Required user-facing disclaimer must remain:

  `This app provides exercise form feedback based on visible motion patterns. It is not medical advice.`

- Required camera copy must remain:

  `PostureCoach uses your camera to analyze exercise form locally on your device. Video is not uploaded.`

## Test Expectations

- Add synthetic fixture coverage for every analyzer.
- Add replay trace coverage for every supported exercise/view.
- Add analyzer invariant tests when changing shared analyzer contracts.
- Add registry/factory tests when adding exercises.
- Add cue catalog tests for wording and uniqueness.
- Add calibration fallback/reset tests when changing calibration behavior.
- Keep privacy and cue-copy guards passing.

## Verification Expectations

- Run PowerShell guards on this Windows workspace when possible.
- Run `static_project_audit` and `swift_static_risk_scan` before Mac validation when possible.
- Run macOS build/test commands only on macOS.
- Do not claim Xcode, CocoaPods, Swift, or XCTest success unless those commands actually ran and passed.
- Update `docs/VerificationReport.md` when verification is blocked by environment.
