#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_ROOT="$ROOT/PostureCoach"
TEST_ROOT="$ROOT/PostureCoachTests"
REQUIRED_DISCLAIMER="This app provides exercise form feedback based on visible motion patterns. It is not medical advice."

BANNED=(
  "URLSession" "import Network" "NWConnection" "NWPathMonitor" "WKWebView" "WebView"
  "Firebase" "Sentry" "Amplitude" "Mixpanel" "OpenAI" "MediaPipeTasksGenAI"
  "remoteConfig" "telemetry" "analytics" "crashlytics"
  "injury prevention" "prevent injury" "diagnose" "diagnosis" "medical assessment"
  "medical recommendation" "unsafe spine" "guaranteed correct posture"
)

violations=()
warnings=()
declare -A type_locations

while IFS= read -r -d '' file; do
  text="$(cat "$file")"
  while IFS= read -r name; do
    [[ -n "$name" ]] || continue
    type_locations["$name"]+="$file|"
  done < <(grep -E "^(public|internal|private|fileprivate)?[[:space:]]*(final[[:space:]]+)?(class|struct|enum|protocol|actor)[[:space:]]+[A-Za-z_][A-Za-z0-9_]*" "$file" | sed -E "s/.*(class|struct|enum|protocol|actor)[[:space:]]+([A-Za-z_][A-Za-z0-9_]*).*/\2/")

  has_import() { grep -Eq "^[[:space:]]*import[[:space:]]+$1\b" "$file"; }

  if grep -Eq "(:[[:space:]]*View\b|some[[:space:]]+View\b|\bNavigationStack\b|\bList\b|\bText[[:space:]]*\(|\bButton[[:space:]]*\(|\bToggle[[:space:]]*\(|\bLabel[[:space:]]*\(|\bCanvas\b|@State\b|@StateObject\b|@Environment\b|@AppStorage\b|@Query\b)" "$file" && ! has_import SwiftUI; then
    violations+=("$file: uses SwiftUI symbols but does not import SwiftUI")
  fi
  if grep -Eq "\b(AVCapture|AVFoundation|CMSampleBuffer|CMTime|AVLayerVideoGravity)\b" "$file" && ! has_import AVFoundation; then
    violations+=("$file: uses AVFoundation symbols but does not import AVFoundation")
  fi
  if grep -Eq "@Model|ModelContext|ModelContainer|FetchDescriptor|@Query" "$file" && ! has_import SwiftData; then
    violations+=("$file: uses SwiftData symbols but does not import SwiftData")
  fi
  if grep -Eq "\b(Logger|OSSignposter|OSSignpostIntervalState)\b" "$file" && ! has_import OSLog && ! has_import os; then
    violations+=("$file: uses OSLog symbols but does not import OSLog/os")
  fi
  if grep -Eq "XCTestCase|XCTAssert" "$file" && ! has_import XCTest; then
    violations+=("$file: uses XCTest symbols but does not import XCTest")
  fi
  if [[ "$file" == "$APP_ROOT/"* ]] && grep -q "import XCTest" "$file"; then
    violations+=("$file: app source imports XCTest")
  fi
  if [[ "$file" == "$TEST_ROOT/"* ]] && grep -q "import MediaPipeTasksVision" "$file"; then
    warnings+=("$file: test imports MediaPipeTasksVision directly")
  fi
  if [[ "$file" == "$TEST_ROOT/"* ]] && grep -q "import AVFoundation" "$file" && ! grep -q "AVFoundation test import:" "$file"; then
    warnings+=("$file: test imports AVFoundation without an explicit justification comment")
  fi
  if [[ "$file" != *"/Pose/MediaPipePoseProvider.swift" ]] && grep -Eq "MediaPipeTasksVision|PoseLandmarker|MPImage" "$file"; then
    violations+=("$file: MediaPipe type/reference outside MediaPipePoseProvider")
  fi
  grep -Eq "TODO|FIXME" "$file" && warnings+=("$file: contains TODO/FIXME")
  grep -q "Timer." "$file" && warnings+=("$file: Timer usage requires invalidation review")
  is_queue_backed=0
  if grep -Eq "queue-backed ObservableObject|queue backed ObservableObject|QueueBackedObservable" "$file"; then
    is_queue_backed=1
  fi
  if grep -q "ObservableObject" "$file" && ! grep -q "@MainActor" "$file" && (( is_queue_backed == 0 )); then
    warnings+=("$file: ObservableObject/ViewModel is not @MainActor and is not documented as queue-backed")
  fi
  if (( is_queue_backed == 1 )) && ! grep -Eq "sessionQueue|captureQueue" "$file"; then
    warnings+=("$file: queue-backed ObservableObject is documented but no session/capture queue was found")
  fi
  if grep -q "@Published" "$file" &&
    grep -Eq "(captureOutput|onSampleBuffer[[:space:]]*=|onFrame[[:space:]]*=|onError[[:space:]]*=|onStats[[:space:]]*=)" "$file" &&
    ! grep -Eq "Task[[:space:]]*\{[[:space:]]*@MainActor|DispatchQueue\.main\.async|MainActor\.run" "$file"; then
    warnings+=("$file: @Published/UI state appears near background callbacks without an obvious MainActor/main-queue hop")
  fi
  if grep -q "@MainActor" "$file" && grep -Eq "\.(startRunning|stopRunning)[[:space:]]*\(|beginConfiguration[[:space:]]*\(" "$file"; then
    warnings+=("$file: AVFoundation session operations appear in a @MainActor type; keep capture/session work on dedicated queues")
  fi

  if [[ "$file" == "$APP_ROOT/"* ]]; then
    while IFS= read -r line || [[ -n "$line" ]]; do
      [[ "$line" == *"$REQUIRED_DISCLAIMER"* ]] && continue
      for term in "${BANNED[@]}"; do
        if [[ "${line,,}" == *"${term,,}"* ]]; then
          violations+=("$file: contains banned/risky term '$term'")
        fi
      done
    done < "$file"
  fi
done < <(find "$APP_ROOT" "$TEST_ROOT" -type f -name "*.swift" -print0)

for name in "${!type_locations[@]}"; do
  IFS='|' read -r -a locations <<< "${type_locations[$name]}"
  mapfile -t unique < <(printf '%s\n' "${locations[@]}" | grep -v '^$' | sort -u)
  if (( ${#unique[@]} > 1 )); then
    violations+=("Duplicate top-level type name '$name' in: ${unique[*]}")
  fi
done

if (( ${#warnings[@]} > 0 )); then
  echo "Static Swift risk warnings:"
  printf 'WARN: %s\n' "${warnings[@]}"
fi

if (( ${#violations[@]} > 0 )); then
  printf '%s\n' "${violations[@]}" >&2
  exit 1
fi

echo "Swift static risk scan passed."
