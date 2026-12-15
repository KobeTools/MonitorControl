#!/usr/bin/env bash
set -euo pipefail

# Local source build of the KobeTools MonitorControl fork (same pattern as the
# dockdoor fork). Needs full Xcode (xcodebuild); the command-line tools alone
# can't build an .xcodeproj.

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="MonitorControl"
SCHEME="MonitorControl"
CONFIGURATION="${CONFIGURATION:-Release}"
DERIVED_DATA_PATH="${DERIVED_DATA_PATH:-$REPO_ROOT/.derivedData}"
INSTALL_DIR="${INSTALL_DIR:-/Applications}"
APP_PATH="$DERIVED_DATA_PATH/Build/Products/$CONFIGURATION/$PROJECT.app"
DEST_PATH="$INSTALL_DIR/$PROJECT.app"

if ! xcrun --find xcodebuild >/dev/null 2>&1; then
  echo "xcodebuild not found: install Xcode from the App Store, then run:"
  echo "  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer"
  exit 1
fi

# Stable local identity from mactools' scripts/create-signing-identity.sh keeps
# macOS privacy grants (Accessibility) across rebuilds; otherwise sign ad-hoc.
SIGN_IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning 2>/dev/null | grep -q '"KobeTools Dev"' && echo "KobeTools Dev" || echo -)}"

# No hardened runtime: library validation refuses frameworks not signed by the
# app's Team ID, and local builds have none (Sparkle is still linked, prebuilt
# and vendor-signed, but never started). Only needed for notarized releases.
echo "Building $PROJECT ($CONFIGURATION) (signing: $SIGN_IDENTITY)..."

xcodebuild \
  -project "$REPO_ROOT/$PROJECT.xcodeproj" \
  -scheme "$SCHEME" \
  -configuration "$CONFIGURATION" \
  -destination "platform=macOS" \
  -derivedDataPath "$DERIVED_DATA_PATH" \
  CODE_SIGN_IDENTITY="$SIGN_IDENTITY" \
  CODE_SIGN_STYLE=Manual \
  DEVELOPMENT_TEAM="" \
  PROVISIONING_PROFILE_SPECIFIER="" \
  ENABLE_HARDENED_RUNTIME=NO \
  build

if [[ ! -d "$APP_PATH" ]]; then
  echo "Build succeeded but app was not found at:"
  echo "  $APP_PATH"
  exit 1
fi

if pgrep -x "$PROJECT" >/dev/null 2>&1; then
  echo "Stopping running $PROJECT instance..."
  pkill -x "$PROJECT" || true
fi

# macOS ties privacy grants to the signature they were granted to; remember the
# installed build's so a change can be detected after installing.
OLD_REQ="$(codesign -d -r- "$DEST_PATH" 2>/dev/null | sed -n 's/^#* *designated => //p' || true)"

echo "Installing to $DEST_PATH..."
rm -rf "$DEST_PATH"
ditto "$APP_PATH" "$DEST_PATH"

# A different signature (first local build replacing the notarized release, or a
# new identity) leaves the old grant listed as allowed but ignored. Clear it so
# macOS asks again.
NEW_REQ="$(codesign -d -r- "$DEST_PATH" 2>/dev/null | sed -n 's/^#* *designated => //p' || true)"
if [[ -n "$OLD_REQ" && "$OLD_REQ" != "$NEW_REQ" ]]; then
  APP_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$DEST_PATH/Contents/Info.plist")"
  echo "Signature changed: resetting privacy grants for $APP_ID so macOS asks again."
  tccutil reset All "$APP_ID" >/dev/null 2>&1 || true
fi

echo "Opening installed app..."
open "$DEST_PATH"

echo
echo "Installed $PROJECT to:"
echo "  $DEST_PATH"
echo "Re-grant MonitorControl's Accessibility permission if the keys stop working (new signature)."
