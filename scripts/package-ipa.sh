#!/bin/bash
# Builds an unsigned device IPA. iOS will not install it until a tool such as Sideloadly or
# AltStore signs it.
#
#   scripts/package-ipa.sh       build/UNDISCOVERED-unsigned.ipa      the production app
#   scripts/package-ipa.sh dev   build/UNDISCOVERED-dev-unsigned.ipa  with developer test tools
#
# The dev app has its own name and bundle ID, so iOS keeps its data apart from the production app.
set -euo pipefail
cd "$(dirname "$0")/.."

name=UNDISCOVERED
settings=()
if [[ "${1:-}" == "dev" ]]; then
  name=UNDISCOVERED-dev
  settings=(
    SWIFT_ACTIVE_COMPILATION_CONDITIONS=DEVELOPER_TOOLS
    PRODUCT_BUNDLE_IDENTIFIER=com.undiscovered.app.dev
    "APP_DISPLAY_NAME=Undiscovered Dev"
  )
fi

rm -rf "build/$name"
mkdir -p "build/$name/Payload"

xcodebuild build \
  -project UNDISCOVERED.xcodeproj \
  -scheme UNDISCOVERED \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "build/$name/derived" \
  CODE_SIGNING_ALLOWED=NO \
  ${settings[@]+"${settings[@]}"}

cp -R "build/$name/derived/Build/Products/Release-iphoneos/UNDISCOVERED.app" "build/$name/Payload/"
(cd "build/$name" && zip -qry "../$name-unsigned.ipa" Payload)
echo "Created build/$name-unsigned.ipa"
