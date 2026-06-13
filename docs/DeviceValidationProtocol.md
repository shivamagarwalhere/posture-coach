# Device Validation Protocol

Use this protocol on a physical iPhone after `pose_landmarker_lite.task` is bundled and the app builds from `PostureCoach.xcworkspace`.

## Global Checks

1. Install the app from Xcode.
2. Enable airplane mode after installation.
3. Launch the app and confirm onboarding, privacy copy, and camera permission copy.
4. Test missing-model behavior by temporarily removing the model from the bundle in a separate build.
5. Confirm no raw video is saved.
6. Confirm session summaries and cue counts are local.
7. Confirm settings deletion removes local summaries and calibrations.

## Per-Exercise Protocol

For every supported exercise and view:

1. Confirm the setup screen shows the expected camera view.
2. Place the phone at a distance where required landmarks are visible.
3. Test bright lighting, dim lighting, and partial occlusion.
4. Test calibration skipped.
5. Test calibration completed, if calibration is available for that exercise.
6. Perform a normal movement set.
7. Trigger the main cue scenarios listed in `docs/TraceCoverageReport.md`.
8. Step out of frame and confirm setup guidance appears.
9. Use the wrong camera view and confirm guidance appears where supported.
10. Stop the session and verify the summary.
11. Delete local data and verify the app returns to defaults.

## Exercise Notes

| Exercise | View | Required visible landmarks |
| --- | --- | --- |
| Squat | Side | shoulder, hip, knee, ankle, heel, toe marker |
| Squat | Front | shoulders, hips, knees, ankles |
| Push-up | Side | shoulder, elbow, wrist, hip, knee, ankle |
| Plank | Side | shoulder, elbow or wrist, hip, knee, ankle |
| Lunge | Side | torso, front leg, back knee and ankle |
| Hip Hinge | Side | shoulder, hip, knee, ankle, heel, toe marker |
| Overhead Press | Front | hands, elbows, shoulders, hips |
| Biceps Curl | Side | shoulder, elbow, wrist, hip |
