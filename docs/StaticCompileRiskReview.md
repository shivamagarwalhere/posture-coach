# Static Compile Risk Review

## Purpose

`scripts/swift_static_risk_scan.ps1` and `scripts/swift_static_risk_scan.sh` provide a source-level risk scan for environments where Swift and Xcode are unavailable.

This is not a replacement for `xcodebuild` or XCTest. It is a preflight tool that catches common drift before the Mac validation pass.

## Checks

- duplicate top-level type names
- missing common imports for SwiftUI, AVFoundation, SwiftData, OSLog, XCTest
- app source importing XCTest
- direct MediaPipe references outside the MediaPipe pose provider
- banned network, analytics, LLM, WebView, and medical-claim terms
- TODO/FIXME markers
- obvious long-lived callback retain-cycle patterns
- ObservableObject files that need main-thread review
- Timer usage requiring invalidation review

## Current Risks Found And Fixed

- Static project audit and Swift risk scan scripts were added.
- Makefile preflight hooks were added.
- Verification docs now distinguish static checks from real Swift compilation.
- The PowerShell path-prefix check was corrected so `PostureCoachTests` is not mistaken for app source.
- Nested Swift declarations are no longer treated as duplicate top-level types.
- Replay builder wording was adjusted to avoid a privacy-guard false positive on an analytics vendor substring.
- Side-squat missing-pose analysis now reports out-of-frame health instead of default ready health.
- `CalibrationViewModel` and `LiveCoachViewModel` are now `@MainActor`.
- `CameraService` is documented and implemented as a queue-backed `ObservableObject`.
- The static risk scanner now recognizes queue-backed ObservableObject exceptions and warns on unjustified test AVFoundation imports.

## Current Warnings

The PowerShell static risk scan currently reports no warnings in this workspace.

`CameraService` remains intentionally not `@MainActor` because it owns AVFoundation session/capture work on dedicated queues.

## Deferred To Mac/Xcode

- Swift syntax/type-checking
- SwiftData macro expansion
- MediaPipe API compatibility
- XcodeGen project generation
- CocoaPods integration
- XCTest execution
- SwiftUI preview compilation
