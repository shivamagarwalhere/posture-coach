# Trace Coverage Report

This report documents the deterministic synthetic pose traces included for PostureCoach. These traces reduce regression risk before Mac and iPhone validation, but they do not replace live camera testing.

## Coverage Matrix

| Exercise | View | Required trace categories | Status |
| --- | --- | --- | --- |
| Squat | Side | normal, low confidence, out of frame, partial/no rep, main cue, jitter | Added |
| Squat | Front | normal, low confidence, out of frame, partial/no rep, main cue, wrong view, jitter | Added |
| Push-up | Side | normal, low confidence, out of frame, partial/no rep, main cue, jitter | Added |
| Plank | Side | stable hold, low confidence, out of frame, short hold, main cue | Added |
| Lunge | Side | normal, low confidence, out of frame, partial/no rep, main cue, jitter | Added |
| Hip Hinge | Side | normal, low confidence, out of frame, partial/no rep, main cue, jitter | Added |
| Overhead Press | Front | normal, low confidence, out of frame, partial/no rep, main cue, hands out of frame, jitter | Added |
| Biceps Curl | Side | normal, low confidence, out of frame, partial/no rep, main cue, hand out of frame, jitter | Added |

## Source of Truth

- Trace models: `PostureCoach/Replay/PoseTrace.swift`
- Trace builders: `PostureCoach/Replay/PoseTraceBuilder.swift`
- Trace pack: `PostureCoach/Replay/PoseTraceLibrary.swift`
- Replay provider: `PostureCoach/Pose/PoseReplayProvider.swift`
- Coverage tests: `PostureCoachTests/TraceCoverageTests.swift`

## Current Limitations

- Synthetic traces are intentionally simple and deterministic.
- Expected cue IDs are coverage metadata until XCTest is run on macOS.
- Real camera angle, clothing, lighting, occlusion, and body proportion variation still require physical iPhone validation.
- Trace pass/fail results must be updated after `xcodebuild test` runs successfully.
