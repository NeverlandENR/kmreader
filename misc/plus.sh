#!/bin/sh
# KMReader+: this fork, built for this Mac only, next to the App Store KMReader (own name and bundle id, signed to run locally).
set -e
cd "$(dirname "$0")/.."
OUT="$HOME/Developer/build/kmreaderplus"
xcodebuild -project KMReader.xcodeproj -scheme KMReader -configuration Release -destination platform=macOS \
  -derivedDataPath "$OUT" -quiet build \
  PRODUCT_BUNDLE_IDENTIFIER=com.moha.kmreaderplus INFOPLIST_KEY_CFBundleDisplayName="KMReader+" \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER=
APP="$OUT/Build/Products/Release/KMReader.app"
# Zoom sharpening models (Real-ESRGAN, BSD-3-Clause), converted on this Mac into ~/Developer/upscale-tools;
# compiled into the app here so the weights stay out of git. Missing models just turn the feature off.
MODELS="$HOME/Developer/upscale-tools"
for model in RealESRGAN_x4plus_anime_6B RealESRGAN_x4plus; do
  if [ -d "$MODELS/$model.mlpackage" ]; then
    xcrun coremlcompiler compile "$MODELS/$model.mlpackage" "$APP/Contents/Resources/" >/dev/null
  fi
done
codesign --force --sign - --preserve-metadata=entitlements,requirements,flags,runtime "$APP"
if [ "$1" = "install" ]; then
  osascript -e "quit app \"KMReader+\"" 2>/dev/null || true
  rm -rf "/Applications/KMReader+.app" && cp -R "$APP" "/Applications/KMReader+.app" && echo "installed /Applications/KMReader+.app"
fi
