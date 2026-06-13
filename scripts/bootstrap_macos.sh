#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "bootstrap_macos.sh must be run on macOS."
  exit 1
fi

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "XcodeGen is required. Install it with: brew install xcodegen"
  exit 1
fi

if ! command -v pod >/dev/null 2>&1; then
  echo "CocoaPods is required. Install it with: sudo gem install cocoapods"
  exit 1
fi

xcodegen generate
pod install

echo "Bootstrap complete. Open PostureCoach.xcworkspace."
