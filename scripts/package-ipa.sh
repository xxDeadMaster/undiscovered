#!/bin/bash
# Builds an unsigned device IPA at build/UNDISCOVERED-unsigned.ipa.
# iOS will not install it until a tool such as Sideloadly or AltStore signs it.
set -euo pipefail
cd "$(dirname "$0")/.."

rm -rf build/ipa
mkdir -p build/ipa/Payload

xcodebuild build \
  -project UNDISCOVERED.xcodeproj \
  -scheme UNDISCOVERED \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build/device \
  CODE_SIGNING_ALLOWED=NO

cp -R build/device/Build/Products/Release-iphoneos/UNDISCOVERED.app build/ipa/Payload/
(cd build/ipa && zip -qry ../UNDISCOVERED-unsigned.ipa Payload)
echo "Created build/UNDISCOVERED-unsigned.ipa"
