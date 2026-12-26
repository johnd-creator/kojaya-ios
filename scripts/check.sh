#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift test
bash scripts/sync_branded_assets.sh
xcodebuild -project Kojaya.xcodeproj -scheme Kojaya -configuration Debug \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build -quiet
