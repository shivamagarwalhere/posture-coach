$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$appRoot = Join-Path $root "PostureCoach"
$testRoot = Join-Path $root "PostureCoachTests"
$appRootPrefix = [System.IO.Path]::GetFullPath($appRoot).TrimEnd([System.IO.Path]::DirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar
$testRootPrefix = [System.IO.Path]::GetFullPath($testRoot).TrimEnd([System.IO.Path]::DirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar
$requiredDisclaimer = "This app provides exercise form feedback based on visible motion patterns. It is not medical advice."
$bannedTerms = @(
  "URLSession",
  "import Network",
  "NWConnection",
  "NWPathMonitor",
  "WKWebView",
  "WebView",
  "Firebase",
  "Sentry",
  "Amplitude",
  "Mixpanel",
  "OpenAI",
  "MediaPipeTasksGenAI",
  "remoteConfig",
  "telemetry",
  "analytics",
  "crashlytics",
  "injury prevention",
  "prevent injury",
  "diagnose",
  "diagnosis",
  "medical assessment",
  "medical recommendation",
  "unsafe spine",
  "guaranteed correct posture"
)

$warnings = @()
$violations = @()
$files = Get-ChildItem $appRoot, $testRoot -Recurse -File -Include *.swift

$typeMap = @{}
foreach ($file in $files) {
  $text = Get-Content -LiteralPath $file.FullName -Raw
  $lines = $text -split "`n"
  foreach ($match in [regex]::Matches($text, "(?m)^(?:public|internal|private|fileprivate)?\s*(?:final\s+)?(?:class|struct|enum|protocol|actor)\s+([A-Za-z_][A-Za-z0-9_]*)")) {
    $name = $match.Groups[1].Value
    if (-not $typeMap.ContainsKey($name)) { $typeMap[$name] = @() }
    $typeMap[$name] += $file.FullName
  }

  $imports = @{}
  foreach ($line in $lines) {
    if ($line -match "^\s*import\s+([A-Za-z0-9_]+)") {
      $imports[$Matches[1]] = $true
    }
  }
  $has = { param($module) $imports.ContainsKey($module) }

  if ($text -match "(:\s*View\b|some\s+View\b|\bNavigationStack\b|\bList\b|\bText\s*\(|\bButton\s*\(|\bToggle\s*\(|\bLabel\s*\(|\bCanvas\b|@State\b|@StateObject\b|@Environment\b|@AppStorage\b|@Query\b)" -and -not (& $has "SwiftUI")) {
    $violations += "$($file.FullName): uses SwiftUI symbols but does not import SwiftUI"
  }
  if ($text -match "\b(AVCapture|AVFoundation|CMSampleBuffer|CMTime|AVLayerVideoGravity)\b" -and -not (& $has "AVFoundation")) {
    $violations += "$($file.FullName): uses AVFoundation symbols but does not import AVFoundation"
  }
  if ($text -match "@Model|ModelContext|ModelContainer|FetchDescriptor|@Query" -and -not (& $has "SwiftData")) {
    $violations += "$($file.FullName): uses SwiftData symbols but does not import SwiftData"
  }
  if ($text -match "\b(Logger|OSSignposter|OSSignpostIntervalState)\b" -and -not ((& $has "OSLog") -or (& $has "os"))) {
    $violations += "$($file.FullName): uses OSLog symbols but does not import OSLog/os"
  }
  if ($text -match "XCTestCase|XCTAssert" -and -not (& $has "XCTest")) {
    $violations += "$($file.FullName): uses XCTest symbols but does not import XCTest"
  }
  if ($file.FullName.StartsWith($appRootPrefix) -and $text -match "import XCTest") {
    $violations += "$($file.FullName): app source imports XCTest"
  }
  if ($file.FullName.StartsWith($testRootPrefix) -and $text -match "import MediaPipeTasksVision") {
    $warnings += "$($file.FullName): test imports MediaPipeTasksVision directly"
  }
  if ($file.FullName.StartsWith($testRootPrefix) -and $text -match "import AVFoundation" -and -not ($text -match "AVFoundation test import:")) {
    $warnings += "$($file.FullName): test imports AVFoundation without an explicit justification comment"
  }
  if ($file.FullName -notmatch "\\Pose\\MediaPipePoseProvider.swift$" -and $text -match "MediaPipeTasksVision|PoseLandmarker|MPImage") {
    $violations += "$($file.FullName): MediaPipe type/reference outside MediaPipePoseProvider"
  }
  if ($text -match "TODO|FIXME") {
    $warnings += "$($file.FullName): contains TODO/FIXME"
  }
  if ($text -match "Timer\.") {
    $warnings += "$($file.FullName): Timer usage requires invalidation review"
  }
  $isQueueBackedObservable = $text -match "queue-backed ObservableObject|queue backed ObservableObject|QueueBackedObservable"
  if ($text -match "ObservableObject" -and -not ($text -match "@MainActor") -and -not $isQueueBackedObservable) {
    $warnings += "$($file.FullName): ObservableObject/ViewModel is not @MainActor and is not documented as queue-backed"
  }
  if ($isQueueBackedObservable -and -not ($text -match "sessionQueue|captureQueue")) {
    $warnings += "$($file.FullName): queue-backed ObservableObject is documented but no session/capture queue was found"
  }
  if ($text -match "@Published" -and
      $text -match "(captureOutput|onSampleBuffer\s*=|onFrame\s*=|onError\s*=|onStats\s*=)" -and
      -not ($text -match "Task\s*\{\s*@MainActor|DispatchQueue\.main\.async|MainActor\.run")) {
    $warnings += "$($file.FullName): @Published/UI state appears near background callbacks without an obvious MainActor/main-queue hop"
  }
  if ($text -match "@MainActor" -and $text -match "\.(startRunning|stopRunning)\s*\(|beginConfiguration\s*\(") {
    $warnings += "$($file.FullName): AVFoundation session operations appear in a @MainActor type; keep capture/session work on dedicated queues"
  }
  if ($text -match "onSampleBuffer\s*=\s*\{\s*self|onFrame\s*=\s*\{\s*self|onError\s*=\s*\{\s*self") {
    $warnings += "$($file.FullName): long-lived callback may capture self strongly"
  }

  if ($file.FullName.StartsWith($appRootPrefix)) {
    foreach ($term in $bannedTerms) {
      foreach ($line in $lines) {
        if ($line.Contains($requiredDisclaimer)) { continue }
        if ($line.IndexOf($term, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
          $violations += "$($file.FullName): contains banned/risky term '$term'"
        }
      }
    }
  }
}

foreach ($key in $typeMap.Keys) {
  $locations = @($typeMap[$key])
  $uniqueLocations = $locations | Sort-Object -Unique
  if ($uniqueLocations.Count -gt 1) {
    $violations += "Duplicate top-level type name '$key' in: $($uniqueLocations -join ', ')"
  }
}

if ($warnings.Count -gt 0) {
  Write-Host "Static Swift risk warnings:"
  $warnings | ForEach-Object { Write-Host "WARN: $_" }
}

if ($violations.Count -gt 0) {
  $violations | ForEach-Object { Write-Error $_ }
  exit 1
}

Write-Host "Swift static risk scan passed."
