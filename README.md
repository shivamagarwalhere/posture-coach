# PostureCoach

PostureCoach is a privacy-first offline iOS app foundation for real-time exercise form feedback. It uses the iPhone camera, a local MediaPipe Pose Landmarker `.task` model, a skeleton overlay, and deterministic biomechanics rules. It does not use an LLM, cloud inference, analytics SDKs, telemetry, or runtime internet access.

This app provides exercise form feedback based on visible motion patterns. It is not medical advice.

## Current Scope

- Exercises: squat, push-up, plank, lunge, hip hinge, overhead press, biceps curl
- Camera modes: side and front depending on exercise
- Feedback: rep counting or hold duration, movement-specific form cues, setup/camera-view guidance
- Storage: local SwiftData session summaries only
- Not included: clinical assessment, universal perfect-posture claims, raw video storage, cloud sync

## Supported Exercises

- Squat: side and front
- Push-up: side
- Plank: side
- Lunge: side
- Hip Hinge: side
- Overhead Press: front
- Biceps Curl: side

Most non-squat analyzers are marked beta while real-device validation is pending.

## macOS Project Setup

This repository uses XcodeGen for a reproducible Xcode project and CocoaPods for MediaPipe.

Install prerequisites on macOS:

```sh
brew install xcodegen
sudo gem install cocoapods
```

Bootstrap the project:

```sh
./scripts/bootstrap_macos.sh
open PostureCoach.xcworkspace
```

Equivalent Make command:

```sh
make bootstrap
```

The generated project has:

- App target: `PostureCoach`
- Test target: `PostureCoachTests`
- iOS deployment target: 17.0
- SwiftUI lifecycle
- SwiftData models
- `PostureCoach/App/Info.plist`
- `PostureCoach/App/PrivacyInfo.xcprivacy`
- `PostureCoach/Resources/ModelManifest.json`
- Unit test scheme

The `Podfile` intentionally includes only:

```ruby
target 'PostureCoach' do
  use_frameworks!
  pod 'MediaPipeTasksVision'
end
```

Do not add MediaPipe GenAI pods, OpenAI SDKs, Firebase, Sentry, Amplitude, Mixpanel, ad SDKs, or analytics SDKs.

## Local Pose Model

MediaPipe requires a local model bundle. Add `pose_landmarker_lite.task` to the app target:

1. Place the file in `PostureCoach/Resources/pose_landmarker_lite.task`.
2. In Xcode, drag it into the project.
3. Enable target membership for `PostureCoach`.
4. Confirm it appears in Build Phases > Copy Bundle Resources.

If the model file is missing, the app shows a clear runtime error and does not fake successful inference.

## Running

- Run on a physical iPhone. The simulator cannot provide the same live camera path.
- After installation, the app remains useful with airplane mode enabled.
- Start with calibration from a side view, or choose defaults from the calibration screen.

## Tests

Run from macOS:

```sh
./scripts/test_macos.sh
```

Equivalent Make command:

```sh
make test
```

The XCTest target includes:

- `PoseMathTests`
- `RuleDebouncerTests`
- `SquatAnalyzerTests`
- `MultiExerciseAnalyzerTests`
- `ExerciseRegistryTests`
- `CueCatalogTests`
- `CalibrationServiceTests`
- `PreviewCoordinateMapperTests`
- `FrameThrottlerTests`
- `LocalPerformanceMonitorTests`
- `PrivacyCopyTests`

Run local preflight checks:

```sh
make preflight
```

Or run each guard directly:

```sh
./scripts/static_project_audit.sh
./scripts/privacy_guard.sh
./scripts/cue_copy_guard.sh
./scripts/swift_static_risk_scan.sh
make static-audit
make privacy-guard
make cue-copy-guard
make swift-risk-scan
```

PowerShell equivalent:

```powershell
.\scripts\static_project_audit.ps1
.\scripts\privacy_guard.ps1
.\scripts\cue_copy_guard.ps1
.\scripts\swift_static_risk_scan.ps1
```

It fails if app source or the Podfile contains forbidden runtime dependencies or APIs such as network clients, analytics SDKs, web views, OpenAI SDKs, or MediaPipe GenAI.

Clean DerivedData, if needed:

```sh
make clean-derived-data
```

## Architecture

- `CameraService`: AVFoundation capture, permission handling, live preview, BGRA sample buffers, dedicated queues
- `PoseProvider`: provider abstraction for MediaPipe now and Apple Vision later
- `MediaPipePoseProvider`: live-stream Pose Landmarker, local model loading, async inference, frame dropping
- `PoseNormalizer`, `PoseSmoother`, `ConfidenceGate`: coordinate handling, EMA smoothing, low-confidence rejection
- `SquatAnalyzer`: deterministic side-view squat state machine and form feedback rules
- multi-exercise analyzers under `PostureCoach/Analysis`
- `ExerciseRegistry` and `ExerciseAnalyzerFactory`: exercise/view registration and analyzer creation
- `PoseTrace`, `PoseTraceBuilder`, `PoseTracePlayer`: deterministic synthetic pose replay for analyzer testing
- `PoseReplayProvider`: debug-only synthetic pose provider for local testing
- `RuleDebouncer`: 300 ms persistence, 1500 ms cooldown, one highest-priority cue at a time
- `SwiftData` models: calibration, workout session summaries, cue-count summaries

## Production Docs

- [Project status](PROJECT_STATUS.md)
- [Agent guidance](AGENTS.md)
- [Engineering conventions](docs/EngineeringConventions.md)
- [Concurrency and threading](docs/ConcurrencyAndThreading.md)
- [Supported exercises](docs/SupportedExercises.md)
- [Analyzer architecture](docs/AnalyzerArchitecture.md)
- [Testing without Mac](docs/TestingWithoutMac.md)
- [Mac validation checklist](docs/MacValidationChecklist.md)
- [Mac first-day checklist](docs/MacFirstDayChecklist.md)
- [Beta exercise test plan](docs/BetaExerciseTestPlan.md)
- [Device validation protocol](docs/DeviceValidationProtocol.md)
- [Exercise tuning worksheet](docs/ExerciseTuningWorksheet.md)
- [TestFlight feedback form](docs/TestFlightFeedbackForm.md)
- [Trace coverage report](docs/TraceCoverageReport.md)
- [Static compile risk review](docs/StaticCompileRiskReview.md)
- [Copy style guide](docs/CopyStyleGuide.md)
- [Third-party dependency review](docs/ThirdPartyDependencyReview.md)
- [App privacy answers draft](docs/AppPrivacyAnswersDraft.md)
- [Verification report](docs/VerificationReport.md)
- [Privacy audit](docs/PrivacyAudit.md)
- [Beta test plan](docs/BetaTestPlan.md)
- [App Store review notes](docs/AppStoreReviewNotes.md)
- [Production readiness checklist](docs/ProductionReadinessChecklist.md)
- [Release risk register](docs/ReleaseRiskRegister.md)

## Privacy

- No internet connection is required after installation.
- No camera frames, images, pose landmarks, session logs, or raw video are uploaded.
- Raw frames and raw video are not stored by default.
- Stored data is limited to local session summaries: date, exercise, rep count, cue counts, and optional average tempo.
- iCloud sync is not used for the MVP.

## Limitations

- Supported camera views depend on the selected exercise.
- Several non-squat analyzers are beta foundations pending real-device tuning.
- Single-camera pose estimation can be wrong when joints are hidden, cropped, or poorly lit.
- Feedback is based on visible motion patterns and calibration, not a clinical assessment.
- Apple Vision fallback is represented by `VisionPoseProvider` but is not enabled in this MVP.
