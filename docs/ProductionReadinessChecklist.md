# Production Readiness Checklist

## Build

- [ ] Generate Xcode project with XcodeGen
- [ ] Run `pod install`
- [ ] Open `PostureCoach.xcworkspace`
- [ ] Build app target
- [ ] Build test target
- [ ] Review `docs/ConcurrencyAndThreading.md` against compiler diagnostics
- [ ] Confirm `PrivacyInfo.xcprivacy` is in app bundle
- [ ] Confirm `ModelManifest.json` is in app bundle
- [ ] Confirm `pose_landmarker_lite.task` is in app bundle

## Tests

- [ ] Run XCTest
- [ ] Run static project audit
- [ ] Run static Swift risk scan
- [ ] Run privacy guard
- [ ] Run cue-copy guard
- [ ] Run pose replay tests
- [ ] Run analyzer invariant tests
- [ ] Run trace coverage tests
- [ ] Run coordinate mapper tests
- [ ] Run frame throttler tests
- [ ] Run performance monitor tests
- [ ] Run squat analyzer fixture tests

## Privacy

- [ ] Review Podfile
- [ ] Review generated Pods
- [ ] Review privacy manifest
- [ ] Confirm no runtime network client in app code
- [ ] Confirm no analytics SDK
- [ ] Confirm no LLM or OpenAI SDK
- [ ] Confirm no raw video storage
- [ ] Confirm local data deletion works

## Security

- [ ] Confirm model is bundled, not downloaded
- [ ] Optional: fill SHA256 in `ModelManifest.json`
- [ ] Verify app behavior with airplane mode enabled

## UX

- [ ] Camera permission denied state
- [ ] Missing model state
- [ ] Pose not detected state
- [ ] Calibration retry
- [ ] Calibration skip/defaults
- [ ] Session summary
- [ ] Settings deletion controls

## Performance

- [ ] Camera FPS visible in debug mode
- [ ] Pose FPS visible in debug mode
- [ ] Inference latency visible in debug mode
- [ ] Dropped frames visible in debug mode
- [ ] Thermal adaptation tested
- [ ] Long session tested

## Accessibility

- [ ] VoiceOver labels reviewed
- [ ] Dynamic Type reviewed
- [ ] Color contrast reviewed
- [ ] Feedback does not rely only on color
- [ ] Reduce Motion behavior reviewed

## Beta Testing

- [ ] Internal TestFlight pass
- [ ] External TestFlight pass
- [ ] Device matrix complete
- [ ] Lighting and clothing scenarios complete
- [ ] Known limitations documented
- [ ] Complete `docs/DeviceValidationProtocol.md`
- [ ] Complete `docs/ExerciseTuningWorksheet.md` for each exercise/view
- [ ] Collect tester responses with `docs/TestFlightFeedbackForm.md`

## App Review

- [ ] App Store review notes complete
- [ ] Privacy policy URL prepared
- [ ] App privacy answers reviewed
- [ ] Physical-device testing instructions included

## Known Blockers

- [ ] macOS/Xcode build not yet verified in this workspace
- [ ] Static replay tests added but not yet executed by XCTest in this workspace
- [ ] Physical iPhone camera and overlay alignment not yet verified
- [ ] MediaPipe model file not present in repository
- [ ] Multi-exercise analyzers require real-device beta validation
- [ ] Beta exercise false-positive risks need tester review
