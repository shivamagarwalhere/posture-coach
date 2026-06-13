# PostureCoach Project Status

## Summary

PostureCoach is a SwiftUI iOS 17+ offline, privacy-first exercise form feedback app foundation. It uses AVFoundation camera capture, a local MediaPipe Pose Landmarker model, normalized pose landmarks, deterministic analyzers, skeleton overlay UI, local session summaries, synthetic replay traces, and static guard scripts.

This app provides exercise form feedback based on visible motion patterns. It is not medical advice.

## Current Project State

- Xcode project source of truth: `project.yml`
- App target: `PostureCoach`
- Test target: `PostureCoachTests`
- Deployment target: iOS 17.0
- Dependency manager: CocoaPods
- Runtime pose dependency: `MediaPipeTasksVision`
- Model expected in bundle: `pose_landmarker_lite.task`
- Model metadata: `PostureCoach/Resources/ModelManifest.json`
- Privacy manifest: `PostureCoach/App/PrivacyInfo.xcprivacy`
- No committed `.xcodeproj` or `.xcworkspace`; generate on macOS with XcodeGen and CocoaPods
- Current product scope: offline multi-exercise movement feedback with local-only summaries

## Supported Exercise Foundation

| Exercise | View | Validation level |
| --- | --- | --- |
| Squat | Side, front | Synthetic tested |
| Push-up | Side | Needs device validation |
| Plank | Side | Needs device validation |
| Lunge | Side | Needs device validation |
| Hip Hinge | Side | Needs device validation |
| Overhead Press | Front | Needs device validation |
| Biceps Curl | Side | Needs device validation |

Several non-squat analyzers are beta foundations until real-device validation and tuning are completed.

## Implemented Foundation

- AVFoundation camera service with permission handling, session states, interruption/failure handling, capture queue, BGRA buffers, and live preview
- MediaPipe live-stream pose provider behind `PoseProvider`
- Local model loading with clear missing-model behavior
- Monotonic timestamps, frame throttling, and dropped-frame reporting
- Pose provider abstraction with Apple Vision placeholder
- Debug-only `PoseReplayProvider` behind `#if DEBUG`
- Main-actor isolated `CalibrationViewModel` and `LiveCoachViewModel`
- Queue-backed `CameraService` with SwiftUI-observed state published on the main queue
- Normalized internal `PoseFrame` model to keep MediaPipe types out of analyzer/UI layers
- Coordinate mapper for aspect-fill skeleton overlay alignment
- Pose smoothing, confidence gating, and skeleton overlay
- Local performance monitor for camera FPS, pose FPS, latency, dropped frames, invalid poses, low-confidence counts, and thermal state
- OSLog signpost hooks for local debugging only
- Thermal adaptation that lowers target pose FPS when needed
- Multi-exercise registry, analyzer factory, cue catalog, setup quality checker, and unsupported-view analyzer
- Conservative deterministic analyzers for the supported exercises listed above
- Shared movement utilities: repetition state machine, hold state machine, velocity estimator, range tracker, and frame validity window
- Deterministic replay models, builder, player, harness, and trace library under `PostureCoach/Replay`
- Exercise-specific calibration snapshots, default thresholds, lookup/reset service, and legacy squat calibration compatibility
- SwiftData local storage for calibration records, workout summaries, and aggregated cue counts only
- Local data schema version constants
- Settings controls for debug metrics, haptics, calibration reset, workout summary deletion, and all-local-data deletion
- Registry-driven exercise selection and setup screens with validation-level labels
- Exercise-agnostic live coach screen and session summary screen
- Optional local haptics through `FeedbackPresenter`

## Test Source Coverage Added

- Pose math
- Rule debouncing
- Squat analyzer fixtures
- Multi-exercise analyzer smoke coverage
- Exercise registry and factory
- Cue catalog and copy safety
- Calibration service
- Coordinate mapping
- Frame throttling
- Local performance monitor
- Local data deletion
- Feedback presenter
- Setup quality checker
- Pose trace builder
- Pose trace player
- Debug replay provider
- Analyzer invariants
- Trace coverage
- Movement state-machine utilities

XCTest source exists, but XCTest execution is not verified in this Windows workspace.

## Scripts And Guards

- `scripts/static_project_audit.ps1`
- `scripts/static_project_audit.sh`
- `scripts/privacy_guard.ps1`
- `scripts/privacy_guard.sh`
- `scripts/cue_copy_guard.ps1`
- `scripts/cue_copy_guard.sh`
- `scripts/swift_static_risk_scan.ps1`
- `scripts/swift_static_risk_scan.sh`
- `scripts/bootstrap_macos.sh`
- `scripts/test_macos.sh`
- `Makefile` targets: `bootstrap`, `test`, `static-audit`, `privacy-guard`, `cue-copy-guard`, `swift-risk-scan`, `preflight`, `clean-derived-data`

## Key Documentation

- `README.md`
- `AGENTS.md`
- `docs/EngineeringConventions.md`
- `docs/SupportedExercises.md`
- `docs/AnalyzerArchitecture.md`
- `docs/ConcurrencyAndThreading.md`
- `docs/TestingWithoutMac.md`
- `docs/MacValidationChecklist.md`
- `docs/MacFirstDayChecklist.md`
- `docs/BetaExerciseTestPlan.md`
- `docs/TraceCoverageReport.md`
- `docs/DeviceValidationProtocol.md`
- `docs/ExerciseTuningWorksheet.md`
- `docs/TestFlightFeedbackForm.md`
- `docs/CopyStyleGuide.md`
- `docs/ThirdPartyDependencyReview.md`
- `docs/AppPrivacyAnswersDraft.md`
- `docs/StaticCompileRiskReview.md`
- `docs/PrivacyAudit.md`
- `docs/VerificationReport.md`
- `docs/ProductionReadinessChecklist.md`
- `docs/ReleaseRiskRegister.md`

## Verified In This Workspace

This workspace is Windows-based and does not include Apple build tooling. The following checks were actually run here:

- `.\scripts\static_project_audit.ps1` passed
- `.\scripts\swift_static_risk_scan.ps1` passed with no warnings
- `.\scripts\privacy_guard.ps1` passed
- `.\scripts\cue_copy_guard.ps1` passed
- `PostureCoach/App/Info.plist` parsed as XML
- `PostureCoach/App/PrivacyInfo.xcprivacy` parsed as XML
- `PostureCoach/Resources/ModelManifest.json` parsed as JSON
- Source scan found no `TODO` or `FIXME` in `PostureCoach` or `PostureCoachTests`
- Source scan found no runtime network, LLM/OpenAI, analytics, crash SDK, WebView, or MediaPipe GenAI terms in app source, Podfile, or project config
- Source scan found no raw video/photo persistence APIs in app source
- Source scan found no banned user-facing claim terms in app source
- `pose_landmarker_lite.task` is currently missing, so the documented missing-model runtime path is still required

## Concurrency Status

- `CalibrationViewModel` is `@MainActor`.
- `LiveCoachViewModel` is `@MainActor`.
- `CameraService` is intentionally not `@MainActor`; AVFoundation session work runs on `sessionQueue`, capture delegate work runs on `captureQueue`, and observed state is published back to the main queue.
- MediaPipe and replay provider callbacks hop back to `MainActor` before mutating UI state.
- `docs/ConcurrencyAndThreading.md` documents remaining Mac/Xcode validation risks.

## Not Verified In This Workspace

This environment does not have Xcode, Swift, CocoaPods, XcodeGen, bash, make, or a physical iPhone available. The following still require macOS and/or device validation:

- `xcodegen generate`
- `pod install`
- `xcodebuild build`
- `xcodebuild test`
- XCTest execution
- SwiftUI previews
- CocoaPods transitive dependency review
- Physical iPhone camera preview
- MediaPipe inference with bundled model
- Debug replay provider integration in a running app
- Skeleton overlay alignment on the real preview layer
- Airplane mode validation after installation
- Real-device smoke tests for every supported exercise and camera view
- Thermal behavior validation
- Local data deletion validation in the running app

## Required macOS Commands

```sh
brew install xcodegen
sudo gem install cocoapods
./scripts/bootstrap_macos.sh
./scripts/static_project_audit.sh
./scripts/privacy_guard.sh
./scripts/cue_copy_guard.sh
./scripts/swift_static_risk_scan.sh
./scripts/test_macos.sh
```

Or:

```sh
make bootstrap
make preflight
make test
```

## Required Physical iPhone Validation

- Add `pose_landmarker_lite.task` to the app bundle
- Confirm missing-model error appears when the model is absent
- Confirm camera permission states: undetermined, denied, granted
- Confirm airplane mode behavior after installation
- Validate camera preview and skeleton overlay alignment
- Smoke test each supported exercise/view:
  - Squat side
  - Squat front
  - Push-up side
  - Plank side
  - Lunge side
  - Hip Hinge side
  - Overhead Press front
  - Biceps Curl side
- Verify rep counting or hold duration behavior
- Verify one debounced cue at a time
- Verify setup guidance and wrong-view handling
- Verify local session summaries and deletion controls
- Verify debug performance counters and thermal behavior

## Remaining Production Blockers

- Run and fix any XcodeGen, CocoaPods, Swift compile, or XCTest issues on macOS
- Add `pose_landmarker_lite.task` to the app bundle
- Optionally add the model SHA256 to `ModelManifest.json`
- Validate overlay mapping and camera orientation on physical iPhones
- Tune every analyzer with real-device movement across lighting, clothing, body proportions, camera distance, and occlusion scenarios
- Keep beta labels on analyzers until real-world validation is complete
- Re-audit generated Pods and privacy manifest before App Store submission
- Add final privacy policy URL before App Store submission
- Complete TestFlight and App Store review readiness checks

## Privacy Status

- No runtime network client code is present in app source
- No LLM/OpenAI runtime code is present in app source
- No MediaPipe GenAI dependency is present
- No analytics, telemetry upload, crash SDK, remote config, accounts, backend, WebView, ads, or subscriptions are present in app source
- No raw camera frames or raw video are stored by default
- Stored data is limited to local calibration records, local app settings, local workout summaries, and aggregated cue counts
- Current user-facing exercise cues avoid prohibited medical and harm-prevention claims
