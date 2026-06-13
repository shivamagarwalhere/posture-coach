# App Store Review Notes

## App Purpose

PostureCoach provides offline exercise form feedback for common movements such as squats, push-ups, planks, lunges, hip hinges, overhead presses, and biceps curls. It uses the device camera and local MediaPipe pose estimation to draw a skeleton overlay, count reps or hold duration, and show movement cues.

## Offline Operation

The app does not require an account, backend, or internet connection after installation. Pose inference uses a model bundled in the app.

## Medical Scope

The app does not provide medical advice, injury diagnosis, injury prediction, or universal claims about perfect posture. User-facing copy says:

`This app provides exercise form feedback based on visible motion patterns. It is not medical advice.`

## Review Testing Notes

- Test on a physical iPhone because live camera pose estimation is required.
- Place the phone in the exercise's requested side or front view with the required body parts visible.
- Grant camera permission.
- Run calibration or use defaults.
- Start a squat session.
- Perform the selected movement slowly.
- Verify rep counting, skeleton overlay, and form cue banner.
- Disable network access after installation to verify offline operation.

## Privacy Notes

- Camera frames are not uploaded.
- Raw video is not stored.
- Raw pose landmarks are not persisted.
- Local summaries can be deleted in Settings.
- Privacy policy link should be added before App Store submission.

## Model Notes

`pose_landmarker_lite.task` must be bundled in app resources. The app shows a clear missing-model error if it is absent.
