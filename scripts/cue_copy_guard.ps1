$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$sourcePath = Join-Path $root "PostureCoach"
$requiredDisclaimer = "This app provides exercise form feedback based on visible motion patterns. It is not medical advice."
$banned = @(
  "injury prevention",
  "prevent injury",
  "diagnose",
  "diagnosis",
  "medical assessment",
  "unsafe spine",
  "guaranteed correct posture"
)

$files = Get-ChildItem $sourcePath -Recurse -File -Include *.swift,*.plist
$violations = @()
foreach ($file in $files) {
  $lines = Get-Content -LiteralPath $file.FullName
  foreach ($line in $lines) {
    if ($line.Contains($requiredDisclaimer)) {
      continue
    }
    foreach ($term in $banned) {
      if ($line.IndexOf($term, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
        $violations += "$($file.FullName): contains banned cue/copy term '$term'"
      }
    }
  }
}

if ($violations.Count -gt 0) {
  $violations | ForEach-Object { Write-Error $_ }
  exit 1
}

Write-Host "Cue copy guard passed."
