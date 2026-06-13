#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REQUIRED_DISCLAIMER="This app provides exercise form feedback based on visible motion patterns. It is not medical advice."
REQUIRED_CAMERA_COPY="PostureCoach uses your camera to analyze exercise form locally on your device. Video is not uploaded."

required_files=(
  "project.yml"
  "Podfile"
  "README.md"
  "AGENTS.md"
  "Makefile"
  "PostureCoach/App/Info.plist"
  "PostureCoach/App/PrivacyInfo.xcprivacy"
  "PostureCoach/Resources/ModelManifest.json"
  "scripts/privacy_guard.ps1"
  "scripts/privacy_guard.sh"
  "scripts/cue_copy_guard.ps1"
  "scripts/cue_copy_guard.sh"
  "scripts/static_project_audit.ps1"
  "scripts/static_project_audit.sh"
  "scripts/swift_static_risk_scan.ps1"
  "scripts/swift_static_risk_scan.sh"
  "docs/VerificationReport.md"
  "docs/PrivacyAudit.md"
  "docs/SupportedExercises.md"
  "docs/AnalyzerArchitecture.md"
  "docs/ConcurrencyAndThreading.md"
  "docs/StaticCompileRiskReview.md"
  "docs/TraceCoverageReport.md"
  "docs/DeviceValidationProtocol.md"
  "docs/ExerciseTuningWorksheet.md"
  "docs/TestFlightFeedbackForm.md"
  "docs/MacFirstDayChecklist.md"
  "docs/CopyStyleGuide.md"
  "docs/ThirdPartyDependencyReview.md"
  "docs/AppPrivacyAnswersDraft.md"
)

violations=()
for file in "${required_files[@]}"; do
  [[ -e "$ROOT/$file" ]] || violations+=("Missing required file: $file")
done

if [[ -f "$ROOT/project.yml" ]]; then
  for snippet in "path: PostureCoach" "path: PostureCoachTests" "PostureCoach/Resources" "PostureCoach/App/PrivacyInfo.xcprivacy" "path: PostureCoach/App/Info.plist"; do
    grep -Fq "$snippet" "$ROOT/project.yml" || violations+=("project.yml missing expected snippet: $snippet")
  done
fi

if [[ -f "$ROOT/Podfile" ]]; then
  mapfile -t pods < <(grep -Eo "pod +['\"][^'\"]+['\"]" "$ROOT/Podfile" | sed -E "s/pod +['\"]([^'\"]+)['\"]/\1/")
  if [[ "${#pods[@]}" -ne 1 || "${pods[0]:-}" != "MediaPipeTasksVision" ]]; then
    violations+=("Podfile must contain exactly pod 'MediaPipeTasksVision'.")
  fi
fi

grep -R -Fq "$REQUIRED_DISCLAIMER" "$ROOT" --exclude-dir=.git || violations+=("Required disclaimer text not found.")
grep -R -Fq "$REQUIRED_CAMERA_COPY" "$ROOT" --exclude-dir=.git || violations+=("Required camera permission copy not found.")

while IFS= read -r -d '' item; do
  violations+=("Banned generated/model artifact present: $item")
done < <(find "$ROOT" \( -path "*/Pods/*" -o -name "*.xcodeproj" -o -name "*.xcworkspace" -o -path "*/DerivedData/*" -o -path "*/build/*" -o -name "*.task" \) -print0)

while IFS= read -r -d '' file; do
  case "$file" in
    "$ROOT/PostureCoach/"*|"$ROOT/PostureCoachTests/"*) ;;
    *) violations+=("Swift file outside target source directories: $file") ;;
  esac
done < <(find "$ROOT" -name "*.swift" -type f -print0)

if (( ${#violations[@]} > 0 )); then
  printf '%s\n' "${violations[@]}" >&2
  exit 1
fi

echo "Static project audit passed."
