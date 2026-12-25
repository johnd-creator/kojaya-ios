#!/bin/bash
set -euo pipefail

# Packages verified Android artwork into the temporary Xcode build products
# directory during local branded builds. Clean CI builds without
# KOJAYA_ANDROID_ASSETS_DIR stay unbranded without failing.
if [[ -z "${KOJAYA_ANDROID_ASSETS_DIR:-}" ]]; then
  echo "Info: KOJAYA_ANDROID_ASSETS_DIR not set; building unbranded demo."
  exit 0
fi

XCASSETS_DIR="${DERIVED_FILE_DIR}/KojayaBranded.xcassets"
APP_RESOURCES_DIR="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}"

python3 "${SRCROOT}/scripts/verify_assets.py" \
  --source "${KOJAYA_ANDROID_ASSETS_DIR}" \
  --xcassets "${XCASSETS_DIR}"

mkdir -p "${APP_RESOURCES_DIR}"

xcrun actool \
  --output-format human-readable-text \
  --compile "${APP_RESOURCES_DIR}" \
  --platform "${PLATFORM_NAME:-iphonesimulator}" \
  --minimum-deployment-target "${IPHONEOS_DEPLOYMENT_TARGET:-17.0}" \
  --target-device iphone \
  --compress-pngs \
  "${XCASSETS_DIR}"
