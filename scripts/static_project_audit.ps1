$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$requiredDisclaimer = "This app provides exercise form feedback based on visible motion patterns. It is not medical advice."
$requiredCameraCopy = "PostureCoach uses your camera to analyze exercise form locally on your device. Video is not uploaded."

$requiredFiles = @(
  "project.yml",
  "Podfile",
  "README.md",
  "AGENTS.md",
  "Makefile",
  "PostureCoach/App/Info.plist",
  "PostureCoach/App/PrivacyInfo.xcprivacy",
  "PostureCoach/Resources/ModelManifest.json",
  "scripts/privacy_guard.ps1",
  "scripts/privacy_guard.sh",
  "scripts/cue_copy_guard.ps1",
  "scripts/cue_copy_guard.sh",
  "scripts/static_project_audit.ps1",
  "scripts/static_project_audit.sh",
  "scripts/swift_static_risk_scan.ps1",
  "scripts/swift_static_risk_scan.sh",
  "docs/VerificationReport.md",
  "docs/PrivacyAudit.md",
  "docs/SupportedExercises.md",
  "docs/AnalyzerArchitecture.md",
  "docs/ConcurrencyAndThreading.md",
  "docs/StaticCompileRiskReview.md",
  "docs/TraceCoverageReport.md",
  "docs/DeviceValidationProtocol.md",
  "docs/ExerciseTuningWorksheet.md",
  "docs/TestFlightFeedbackForm.md",
  "docs/MacFirstDayChecklist.md",
  "docs/CopyStyleGuide.md",
  "docs/ThirdPartyDependencyReview.md",
  "docs/AppPrivacyAnswersDraft.md"
)

$violations = @()

foreach ($relative in $requiredFiles) {
  if (-not (Test-Path (Join-Path $root $relative))) {
    $violations += "Missing required file: $relative"
  }
}

$projectText = if (Test-Path (Join-Path $root "project.yml")) { Get-Content -Raw (Join-Path $root "project.yml") } else { "" }
foreach ($snippet in @("path: PostureCoach", "path: PostureCoachTests", "PostureCoach/Resources", "PostureCoach/App/PrivacyInfo.xcprivacy", "path: PostureCoach/App/Info.plist")) {
  if (-not $projectText.Contains($snippet)) {
    $violations += "project.yml missing expected snippet: $snippet"
  }
}

$podfile = if (Test-Path (Join-Path $root "Podfile")) { Get-Content -Raw (Join-Path $root "Podfile") } else { "" }
$podMatches = @([regex]::Matches($podfile, "pod\s+['""]([^'""]+)['""]") | ForEach-Object { $_.Groups[1].Value })
foreach ($pod in $podMatches) {
  if ($pod -ne "MediaPipeTasksVision") {
    $violations += "Unexpected pod dependency: $pod"
  }
}
if ($podMatches.Count -ne 1 -or $podMatches[0] -ne "MediaPipeTasksVision") {
  $violations += "Podfile must contain exactly pod 'MediaPipeTasksVision'."
}

$allTextFiles = Get-ChildItem $root -Recurse -File -Include *.swift,*.plist,*.md,*.yml,*.json,*.ps1,*.sh,Podfile,Makefile
$allText = ($allTextFiles | ForEach-Object { Get-Content -LiteralPath $_.FullName -Raw }) -join "`n"
if (-not $allText.Contains($requiredDisclaimer)) {
  $violations += "Required disclaimer text not found."
}
if (-not $allText.Contains($requiredCameraCopy)) {
  $violations += "Required camera permission copy not found."
}

$bannedPaths = Get-ChildItem $root -Recurse -Force | Where-Object {
  $_.FullName -match "\\Pods($|\\)" -or
  $_.Name -like "*.xcodeproj" -or
  $_.Name -like "*.xcworkspace" -or
  $_.FullName -match "\\DerivedData($|\\)" -or
  $_.FullName -match "\\build($|\\)" -or
  $_.Extension -eq ".task"
}
foreach ($item in $bannedPaths) {
  $violations += "Banned generated/model artifact present: $($item.FullName)"
}

$strandedSwift = Get-ChildItem $root -Recurse -File -Include *.swift | Where-Object {
  $_.FullName -notmatch "\\PostureCoach\\" -and $_.FullName -notmatch "\\PostureCoachTests\\"
}
foreach ($file in $strandedSwift) {
  $violations += "Swift file outside target source directories: $($file.FullName)"
}

if ($violations.Count -gt 0) {
  $violations | ForEach-Object { Write-Error $_ }
  exit 1
}

Write-Host "Static project audit passed."
