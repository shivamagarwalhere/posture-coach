# Beta Test Plan

## TestFlight Setup Checklist

- Generate the Xcode project with `xcodegen generate`.
- Run `pod install`.
- Add `pose_landmarker_lite.task` to app resources.
- Build and test the `PostureCoach` scheme.
- Archive from Xcode.
- Upload to App Store Connect.
- Add internal testers first.
- Expand to external testers only after camera, privacy, and stability checks pass.

## Internal Tester Plan

- 3 to 5 testers
- Known iPhone models
- Focus on setup, permission flow, missing model behavior, calibration, and live squat feedback
- Collect qualitative feedback manually outside the app

## External Tester Plan

- 20 to 50 testers after internal stability
- Explicitly state supported exercise/view limitations
- Include instructions for airplane mode verification
- Ask testers not to treat output as medical guidance

## Device Matrix

- Older supported iPhone running iOS 17
- Newer iPhone running latest iOS
- Small screen iPhone
- Large screen iPhone
- At least one device with lower thermal headroom

## OS Version Matrix

- iOS 17 latest patch
- iOS 18 latest patch, if supported by the local Xcode version

## Scenarios

- Bright indoor lighting
- Dim indoor lighting
- Backlit room
- Loose clothing
- Dark clothing
- Camera close to user
- Camera farther from user
- Side-view setup with full body visible
- User partially out of frame
- Airplane mode after installation
- Camera permission denied
- Camera permission granted
- Missing model file
- Long session of 10 minutes
- Thermal stress session
- App background and foreground during a session
- Calibration skipped
- Calibration reset
- Local data deletion

## Expected Known Limitations

- Some exercise analyzers are beta until real-device validation is complete
- Single-camera occlusion can degrade feedback
- Poor lighting can reduce landmark confidence
- Overlay alignment needs device-by-device visual QA
- Feedback is based on visible motion patterns, not clinical assessment
