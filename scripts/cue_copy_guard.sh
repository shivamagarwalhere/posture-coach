#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REQUIRED_DISCLAIMER="This app provides exercise form feedback based on visible motion patterns. It is not medical advice."
BANNED=(
  "injury prevention"
  "prevent injury"
  "diagnose"
  "diagnosis"
  "medical assessment"
  "unsafe spine"
  "guaranteed correct posture"
)

violations=()
while IFS= read -r -d '' file; do
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ "$line" == *"$REQUIRED_DISCLAIMER"* ]] && continue
    for term in "${BANNED[@]}"; do
      if [[ "${line,,}" == *"${term,,}"* ]]; then
        violations+=("$file: contains banned cue/copy term '$term'")
      fi
    done
  done < "$file"
done < <(find "$ROOT/PostureCoach" -type f \( -name "*.swift" -o -name "*.plist" \) -print0)

if (( ${#violations[@]} > 0 )); then
  printf '%s\n' "${violations[@]}" >&2
  exit 1
fi

echo "Cue copy guard passed."
