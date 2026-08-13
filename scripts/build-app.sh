#!/bin/zsh

set -euo pipefail

PROJECT_ROOT="${0:A:h:h}"
APP_BUNDLE="$PROJECT_ROOT/dist/Minefield.app"
CONTENTS="$APP_BUNDLE/Contents"
SWIFT_CACHE="/private/tmp/minefield-swiftpm-cache"
CLANG_CACHE="/private/tmp/minefield-clang-cache"

cd "$PROJECT_ROOT"

env \
    SWIFTPM_MODULECACHE_OVERRIDE="$SWIFT_CACHE" \
    CLANG_MODULE_CACHE_PATH="$CLANG_CACHE" \
    swift build -c release --disable-sandbox

rm -rf "$APP_BUNDLE"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources"
cp "$PROJECT_ROOT/.build/release/Minefield" "$CONTENTS/MacOS/Minefield"
cp "$PROJECT_ROOT/Support/Info.plist" "$CONTENTS/Info.plist"

codesign --force --deep --sign - "$APP_BUNDLE"
codesign --verify --deep --strict "$APP_BUNDLE"

echo "$APP_BUNDLE"
