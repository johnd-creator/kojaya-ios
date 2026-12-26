#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."
# Select the project before compilation so Xcode builds the icon and asset
# catalog in its normal resource phase. The default spec never includes build/.
if [[ -z "${KOJAYA_ANDROID_ASSETS_DIR:-}" ]]; then
  exec xcodegen generate --spec project.yml
fi
python3 scripts/verify_assets.py \
  --source "${KOJAYA_ANDROID_ASSETS_DIR}" \
  --xcassets build/Brand/Kojaya.xcassets
xcodegen generate --spec project-branded.yml
