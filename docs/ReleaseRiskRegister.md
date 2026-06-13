# Release Risk Register

| Risk | Severity | Mitigation | Owner | Status |
| --- | --- | --- | --- | --- |
| Pose overlay misalignment | High | Validate `PreviewCoordinateMapper` on physical iPhones and adjust for preview layer cropping/orientation | TBD | Open |
| MediaPipe dependency or API changes | Medium | Pin pod version before release and run build/test on dependency updates | TBD | Open |
| App Store privacy manifest mistakes | High | Re-audit manifest after CocoaPods install and before submission | TBD | Open |
| False feedback from camera angle | High | Keep side-view setup guidance visible and document limitation | TBD | Open |
| Poor lighting | Medium | Add setup guidance and low-confidence cue handling | TBD | Open |
| Occlusion | Medium | Confidence gate and "Move fully into frame" cue | TBD | Open |
| Thermal throttling | Medium | Lower local pose FPS and show performance message | TBD | Open |
| User misunderstanding as medical advice | High | Required disclaimer in onboarding/settings and review notes | TBD | Open |
| Incomplete real-device validation | High | Execute beta test plan on physical iPhones before TestFlight expansion | TBD | Open |
| Missing bundled model | High | Runtime missing-model error and setup documentation | TBD | Open |
| Multi-exercise analyzer complexity | High | Keep analyzers conservative and expand synthetic plus beta testing | TBD | Open |
| Synthetic traces diverge from real movement | Medium | Use replay traces for regressions only and tune with `DeviceValidationProtocol` on physical iPhones | TBD | Open |
| Swift compile risks hidden by Windows-only review | High | Run XcodeGen, CocoaPods, build, XCTest, static audit, and Swift risk scan on macOS | TBD | Open |
| Setup quality false positives | Medium | Validate setup checker across distance, lighting, clothing, and body sizes | TBD | Open |
| Wrong camera view | Medium | Setup screen and `AnalyzerHealth.wrongView` feedback | TBD | Open |
| Unsupported exercise variation | Medium | Mark beta modes and document limitations | TBD | Open |
| Weighted exercise false confidence | High | Avoid load-safety claims and keep external-load feedback conservative | TBD | Open |
| Equipment occlusion | Medium | Confidence gates and setup guidance | TBD | Open |
| Clothing hiding joints | Medium | Beta test clothing scenarios and low-confidence cues | TBD | Open |
| Mirror or selfie confusion | Medium | Explicit front/side view labels and setup quality checker | TBD | Open |
| Audio or haptic over-cueing | Low | Haptics toggle and presenter cooldown | TBD | Open |
