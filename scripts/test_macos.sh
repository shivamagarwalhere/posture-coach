#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "test_macos.sh must be run on macOS."
  exit 1
fi

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "xcodebuild was not found. Install Xcode and select it with xcode-select."
  exit 1
fi

if [[ ! -d "PostureCoach.xcworkspace" ]]; then
  echo "PostureCoach.xcworkspace not found. Run ./scripts/bootstrap_macos.sh first."
  exit 1
fi

xcodebuild \
  -workspace PostureCoach.xcworkspace \
  -scheme PostureCoach \
  -destination 'platform=iOS Simulator,name=iPhone 15' \
  clean test
