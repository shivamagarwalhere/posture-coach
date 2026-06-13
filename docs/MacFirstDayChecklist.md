# Mac First-Day Checklist

Run this sequence on the first macOS validation day.

1. Install the latest stable Xcode.
2. Install command line tools with `xcode-select --install` if needed.
3. Run `brew install xcodegen`.
4. Run `sudo gem install cocoapods`.
5. Add `pose_landmarker_lite.task` to `PostureCoach/Resources`.
6. Run `./scripts/bootstrap_macos.sh`.
7. Run `./scripts/static_project_audit.sh`.
8. Run `./scripts/privacy_guard.sh`.
9. Run `./scripts/cue_copy_guard.sh`.
10. Run `./scripts/swift_static_risk_scan.sh`.
11. Run `./scripts/test_macos.sh`.
12. Open `PostureCoach.xcworkspace`.
13. Build the app target.
14. Build the test target.
15. Run XCTest on an available simulator.
16. Run on a physical iPhone.
17. Test missing-model behavior.
18. Test camera permission states.
19. Test squat side view first.
20. Test every other supported exercise and view.
21. Check skeleton overlay alignment.
22. Enable airplane mode and rerun a short session.
23. Verify local deletion controls.
24. Update `docs/VerificationReport.md`.
25. Update `PROJECT_STATUS.md`.
