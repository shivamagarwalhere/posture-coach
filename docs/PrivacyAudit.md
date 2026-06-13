# Privacy Audit

## Scope

PostureCoach is an offline multi-exercise form feedback app. Camera frames are processed on-device with MediaPipe Pose Landmarker. The app uses deterministic rules for movement feedback and stores only local summaries.

## Data Processed On Device

- Live camera frames from `AVCaptureVideoDataOutput`
- Pose landmarks produced locally by MediaPipe
- Derived exercise metrics such as angles, relative movement, tempo, rep count, and hold duration
- Local calibration values
- Local debug counters when debug metrics are enabled

## Data Stored Locally

- Calibration summary:
  - standing knee angle
  - standing hip height
  - standing torso lean
  - foot position
  - torso length
  - comfortable bottom depth
  - comfortable bottom torso lean
  - timestamp
  - app version
  - rules version
- Workout session summary:
  - date
  - exercise
  - rep count
  - cue counts
  - optional average tempo
  - optional duration
  - rules version

## Data Not Collected Or Transmitted

- Camera frames are not stored.
- Raw videos are not stored.
- Pose landmarks are not persisted.
- Session details are not transmitted off-device.
- Diagnostics are local in-memory counters only.
- No account, login, backend, cloud sync, or remote configuration is used.
- No analytics SDK is used.
- No crash reporting SDK is used.
- No LLM or OpenAI API is used.
- No cloud inference is used.
- No WebView is used.
- No runtime network client is present in app source.

## MediaPipeTasksVision Dependency Review

The only third-party runtime dependency declared in the Podfile is `MediaPipeTasksVision`. It is used for local pose landmark inference with a bundled `.task` model. The app does not add MediaPipe GenAI pods.

## Privacy Manifest Notes

`PostureCoach/App/PrivacyInfo.xcprivacy` declares:

- tracking: false
- tracking domains: empty
- collected data types: empty
- accessed API types: empty

No required reason API entry has been added because this scaffold does not intentionally use Apple required-reason APIs beyond standard app runtime behavior. This should be re-audited on macOS after CocoaPods integration, dependency updates, and before App Store submission.

## App Store Privacy Answer Draft

- Data collected: none
- Tracking: no
- Third-party advertising: no
- Analytics: no
- Crash data collection: no
- User content upload: no
- Health data: no
- Precise location: no
- Camera frames: processed locally, not collected

## Limitations And Assumptions

- This audit covers source currently in this repository.
- CocoaPods transitive dependencies should be reviewed after `pod install`.
- Real-device packet inspection has not been performed in this environment.
- The model file is expected to be bundled locally and not downloaded at runtime.
- App Store privacy answers must be reviewed by the release owner before submission.
