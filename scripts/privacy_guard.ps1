$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$requiredDisclaimer = "This app provides exercise form feedback based on visible motion patterns. It is not medical advice."

$forbidden = @(
  "URLSession",
  "import Network",
  "NWConnection",
  "NWPathMonitor",
  "WebView",
  "WKWebView",
  "Firebase",
  "Sentry",
  "Amplitude",
  "Mixpanel",
  "OpenAI",
  "MediaPipeTasksGenAI",
  "Alamofire",
  "AppAuth",
  "GoogleSignIn",
  "FBSDK",
  "remoteConfig",
  "telemetry",
  "analytics",
  "crashlytics",
  "injury prevention",
  "prevent injury",
  "diagnose",
  "diagnosis",
  "medical assessment",
  "unsafe spine",
  "guaranteed correct posture",
  "medical advice",
  "AVAssetWriter",
  "AVCaptureMovieFileOutput",
  "PHPhotoLibrary",
  "UIImageWriteToSavedPhotosAlbum",
  "startRecording"
)

$files = @()
$files += Get-ChildItem (Join-Path $root "PostureCoach") -Recurse -File -Include *.swift,*.plist,*.xcprivacy,*.json
$files += Get-Item (Join-Path $root "Podfile") -ErrorAction SilentlyContinue
$files += Get-Item (Join-Path $root "project.yml") -ErrorAction SilentlyContinue

$violations = @()
foreach ($file in $files) {
  $lines = Get-Content -LiteralPath $file.FullName
  foreach ($term in $forbidden) {
    foreach ($line in $lines) {
      if ($term -eq "medical advice" -and $line.Contains($requiredDisclaimer)) {
        continue
      }
      if ($line.IndexOf($term, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
        $violations += "$($file.FullName): contains forbidden term '$term'"
      }
    }
  }
}

if ($violations.Count -gt 0) {
  $violations | ForEach-Object { Write-Error $_ }
  exit 1
}

Write-Host "Privacy guard passed."
