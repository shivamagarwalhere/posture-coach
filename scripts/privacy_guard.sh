#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REQUIRED_DISCLAIMER="This app provides exercise form feedback based on visible motion patterns. It is not medical advice."

FORBIDDEN=(
  "URLSession"
  "import Network"
  "NWConnection"
  "NWPathMonitor"
  "WebView"
  "WKWebView"
  "Firebase"
  "Sentry"
  "Amplitude"
  "Mixpanel"
  "OpenAI"
  "MediaPipeTasksGenAI"
  "Alamofire"
  "AppAuth"
  "GoogleSignIn"
  "FBSDK"
  "remoteConfig"
  "telemetry"
  "analytics"
  "crashlytics"
  "injury prevention"
  "prevent injury"
  "diagnose"
  "diagnosis"
  "medical assessment"
  "unsafe spine"
  "guaranteed correct posture"
  "medical advice"
  "AVAssetWriter"
  "AVCaptureMovieFileOutput"
  "PHPhotoLibrary"
  "UIImageWriteToSavedPhotosAlbum"
  "startRecording"
)

mapfile -t FILES < <(
  {
    find "$ROOT/PostureCoach" -type f \( -name "*.swift" -o -name "*.plist" -o -name "*.xcprivacy" -o -name "*.json" \)
    printf "%s\n" "$ROOT/Podfile" "$ROOT/project.yml"
  } | sort
)

violations=()
for file in "${FILES[@]}"; do
  [[ -f "$file" ]] || continue
  while IFS= read -r line || [[ -n "$line" ]]; do
    for term in "${FORBIDDEN[@]}"; do
      if [[ "$term" == "medical advice" && "$line" == *"$REQUIRED_DISCLAIMER"* ]]; then
        continue
      fi
      if [[ "${line,,}" == *"${term,,}"* ]]; then
        violations+=("$file: contains forbidden term '$term'")
      fi
    done
  done < "$file"
done

if (( ${#violations[@]} > 0 )); then
  printf '%s\n' "${violations[@]}" >&2
  exit 1
fi

echo "Privacy guard passed."
