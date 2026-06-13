# Third-Party Dependency Review

## Declared Runtime Dependency

The app target declares one runtime pod:

- `MediaPipeTasksVision`

The dependency is used for local MediaPipe Pose Landmarker inference with a bundled `.task` model file.

## Explicitly Not Added

- MediaPipe GenAI pods
- OpenAI SDKs
- Firebase
- Sentry
- Amplitude
- Mixpanel
- advertising SDKs
- analytics SDKs
- remote config SDKs
- account or login SDKs

## Pending macOS Review

This Windows workspace cannot run `pod install`. On macOS:

1. Run `pod install`.
2. Inspect `Podfile.lock`.
3. Review generated Pods for unexpected runtime networking, analytics, crash reporting, or web view dependencies.
4. Re-run privacy and copy guards.
5. Update this document with exact pod versions.

## Model Handling

- `pose_landmarker_lite.task` must be bundled locally.
- The app must not download the model at runtime.
- `PostureCoach/Resources/ModelManifest.json` stores expected model metadata.
- Add the model SHA256 before App Store submission if the final model file is stable.
