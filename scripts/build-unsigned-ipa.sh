#!/usr/bin/env bash
#
# Build an unsigned iOS IPA on macOS.
#
# Used by GitHub Actions and Codemagic, and it can also be run manually on any
# Mac with Xcode and Node installed:
#
#   bash scripts/build-unsigned-ipa.sh
#
# The result is written to:
#   artifacts/ios/Yumak-<version>-unsigned.ipa
#   artifacts/ios/Yumak-<version>-build-info.txt
#
# Signing is intentionally disabled. Sideloadly, Xcode or another signing tool
# must sign the IPA before it can be installed on a device.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "error: xcodebuild not found. An unsigned iOS IPA can only be built on macOS." >&2
  exit 1
fi

if ! command -v node >/dev/null 2>&1; then
  echo "error: Node.js is required to read version.json and check the release." >&2
  exit 1
fi

node scripts/version.mjs check

VERSION="$(node -p "require('./version.json').marketingVersion")"
BASE_BUILD="$(node -p "require('./version.json').buildNumber")"

if [[ -n "${BUILD_NUMBER:-}" ]]; then
  BUILD_COUNTER="$BUILD_NUMBER"
elif [[ -n "${GITHUB_RUN_NUMBER:-}" ]]; then
  BUILD_COUNTER="$GITHUB_RUN_NUMBER"
else
  BUILD_COUNTER="1"
fi

case "$BUILD_COUNTER" in
  ''|*[!0-9]*)
    echo "error: build counter must be numeric, got '$BUILD_COUNTER'." >&2
    exit 1
    ;;
esac

APP_BUILD=$((BASE_BUILD + BUILD_COUNTER - 1))

BUILD_DIR="$ROOT/ios/App/build"
ARTIFACT_DIR="$ROOT/artifacts/ios"
IPA_PATH="$ARTIFACT_DIR/Yumak-${VERSION}-unsigned.ipa"
INFO_PATH="$ARTIFACT_DIR/Yumak-${VERSION}-build-info.txt"

echo "Building Yumak $VERSION (build $APP_BUILD)"
xcodebuild \
  -project ios/App/App.xcodeproj \
  -scheme App \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$BUILD_DIR" \
  MARKETING_VERSION="$VERSION" \
  CURRENT_PROJECT_VERSION="$APP_BUILD" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build

shopt -s nullglob
APP_CANDIDATES=("$BUILD_DIR"/Build/Products/Release-iphoneos/*.app)
shopt -u nullglob

if (( ${#APP_CANDIDATES[@]} == 0 )); then
  echo "error: no .app bundle found under $BUILD_DIR/Build/Products/Release-iphoneos" >&2
  exit 1
fi

APP_PATH="${APP_CANDIDATES[0]}"
mkdir -p "$ARTIFACT_DIR"
rm -rf "$ARTIFACT_DIR/Payload" "$IPA_PATH" "$INFO_PATH"
mkdir -p "$ARTIFACT_DIR/Payload"
cp -R "$APP_PATH" "$ARTIFACT_DIR/Payload/"
(
  cd "$ARTIFACT_DIR"
  zip -qry "$(basename "$IPA_PATH")" Payload
)
rm -rf "$ARTIFACT_DIR/Payload"

COMMIT="$(git rev-parse HEAD 2>/dev/null || echo unknown)"
BRANCH="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo unknown)"
BUILT_AT="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"

if [[ -n "${GITHUB_ACTIONS:-}" ]]; then
  CI_NAME="github-actions"
elif [[ -n "${CM_BUILD_ID:-}" ]]; then
  CI_NAME="codemagic"
else
  CI_NAME="local"
fi

{
  echo "name=Yumak"
  echo "version=$VERSION"
  echo "build=$APP_BUILD"
  echo "commit=$COMMIT"
  echo "branch=$BRANCH"
  echo "provider=$CI_NAME"
  echo "builtAt=$BUILT_AT"
} > "$INFO_PATH"

echo "IPA:  $IPA_PATH"
echo "Info: $INFO_PATH"
ls -lh "$IPA_PATH" "$INFO_PATH"
