# Testing Without Mac

## What Can Be Done On Windows Or Linux

- Edit Swift source and docs.
- Run PowerShell privacy guard on Windows.
- Run source text scans with `rg`.
- Validate JSON and plist syntax.
- Author synthetic fixtures and tests.
- Review project.yml and Podfile.

## What Cannot Be Verified Without Mac

- XcodeGen generation
- CocoaPods install
- Swift compilation
- XCTest execution
- SwiftUI previews
- iOS simulator behavior
- Physical iPhone camera behavior
- MediaPipe runtime integration

## Static Commands

```powershell
.\scripts\privacy_guard.ps1
.\scripts\cue_copy_guard.ps1
Get-Content -Raw PostureCoach\Resources\ModelManifest.json | ConvertFrom-Json
[xml](Get-Content -Raw PostureCoach\App\Info.plist)
[xml](Get-Content -Raw PostureCoach\App\PrivacyInfo.xcprivacy)
```

## Mac Validation Checklist

Run the checklist in `docs/MacValidationChecklist.md`.
