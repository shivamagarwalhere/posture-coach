# Concurrency And Threading

This document defines the current pre-Mac actor and queue policy for PostureCoach. It is a source-level readiness guide, not proof of Swift compiler success.

## MainActor Policy

- SwiftUI view models that own `@Published` UI state are `@MainActor`.
- `CalibrationViewModel` is `@MainActor`.
- `LiveCoachViewModel` is `@MainActor`.
- UI-observed state such as current frame, active cue, analyzer result, model error text, session state, and performance snapshot is mutated on the main actor.

## CameraService Queue Policy

- `CameraService` is intentionally not `@MainActor`.
- It is a queue-backed `ObservableObject`.
- `AVCaptureSession` configuration and `startRunning` / `stopRunning` stay on `sessionQueue`.
- `AVCaptureVideoDataOutputSampleBufferDelegate` callbacks run on `captureQueue`.
- Published state changes are routed through the main queue before SwiftUI observes them.
- Sample buffer callbacks must return quickly and must not perform pose analysis or UI work.

## MediaPipe Inference Callback Policy

- `MediaPipePoseProvider` owns local MediaPipe inference and frame throttling.
- It may call `onFrame`, `onError`, and `onStats` from non-main callback contexts.
- View models treat provider callbacks as background-origin events and hop back to `MainActor` before touching UI state.
- MediaPipe API types should remain inside `MediaPipePoseProvider`.

## LiveCoachViewModel Policy

- `LiveCoachViewModel` is `@MainActor` because it owns UI state.
- Camera frame callbacks capture the pose provider and thread-safe performance monitor directly, avoiding a view-model hop on the capture queue.
- Pose frame callbacks enqueue a `Task { @MainActor ... }`.
- Analyzer work is currently synchronous and lightweight for the pre-Mac build. It runs after the callback has crossed to the main actor and does not block the camera queue.
- If analyzer work grows expensive, move normalization/smoothing/analyzer state into a serial analysis worker and publish only final UI state back to `MainActor`.
- The view model does not persist raw frames or raw pose histories.

## CalibrationViewModel Policy

- `CalibrationViewModel` is `@MainActor` because calibration progress, status text, current frame, errors, and completed calibration are UI-bound.
- Camera sample buffers are passed directly to the pose provider without UI work.
- Pose callback handling crosses to `MainActor` before smoothing, sampling, and status updates.
- Calibration stores only local calibration values, not raw frames or video.

## Pose Replay And Debug Policy

- `PoseReplayProvider` is compiled behind `#if DEBUG`.
- Replay traces are synthetic `PoseFrame` sequences.
- Replay is for deterministic tests and debug previews only.
- Replay must not become a production user-facing camera mode without a separate privacy and UX review.

## OSLog Policy

- OSLog signposts are local development instrumentation.
- They must not upload frames, landmarks, workouts, diagnostics, or logs.
- Do not add remote logging, crash reporting, or analytics SDKs.

## Must Not Run On Main Actor

- `AVCaptureSession.startRunning()`
- `AVCaptureSession.stopRunning()`
- camera session configuration
- sample buffer capture delegate work
- MediaPipe inference
- future heavy analyzer batches

## Must Mutate On Main Actor

- SwiftUI `@Published` state
- onboarding, permission, live coach, calibration, settings, and summary UI state
- active feedback cue
- model error message
- session active state
- performance snapshot displayed by the UI

## Remaining Xcode Validation Risks

- Swift actor isolation diagnostics still need `xcodebuild`.
- SwiftData macro expansion still needs Xcode.
- AVFoundation runtime threading behavior still needs a physical iPhone.
- MediaPipe callback threading still needs real inference validation.
- Replay provider integration should be verified in a Debug build on macOS.
