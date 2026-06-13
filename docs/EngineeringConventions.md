# Engineering Conventions

## SwiftUI

- Keep screens small and state ownership explicit.
- Use registry-driven navigation for exercises.
- Keep live coaching exercise-agnostic.
- Avoid marketing pages; the app should open into usable flows.

## MainActor And Threading

- UI state updates happen on the main actor or main queue.
- Camera capture and pose inference stay off the main thread.
- MediaPipe types remain in the pose provider layer.
- Views stop camera and inference when disappearing or entering background.
- `CalibrationViewModel` and `LiveCoachViewModel` are `@MainActor`.
- `CameraService` is queue-backed and publishes observed state back to the main queue.
- See `docs/ConcurrencyAndThreading.md` for the full policy.

## Camera And Backpressure

- Camera frames must never block on inference.
- Pose analysis target is local and configurable, currently 15 FPS.
- If inference is busy or throttled, drop frames and count the drop locally.
- Keep debug counters local only.

## Analyzer Fixtures

- Prefer normalized landmark coordinates.
- Include normal movement, main cue cases, low confidence, out of frame, jitter, partial reps, and no double-counting.
- Use Swift builders when JSON parsing does not add value.

## Storage

- Store local calibration snapshots and local session summaries.
- Do not store raw `PoseFrame` history by default.
- Do not store raw camera frames, images, or videos.
- Do not sync to cloud.

## Copywriting

- Use conservative, movement-focused language.
- Do not make medical, clinical, universal, or certainty-heavy claims.
- Keep the required disclaimer visible in onboarding/settings.

## Privacy Guards

- Run `scripts/privacy_guard.ps1` on Windows.
- Run `scripts/privacy_guard.sh` on macOS/Linux.
- Run cue copy guards after changing exercise cues.
- Never weaken guards to pass.
