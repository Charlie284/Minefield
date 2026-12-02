#!/bin/zsh

set -euo pipefail

PROJECT_ROOT="${0:A:h:h}"
APP_BUNDLE="$PROJECT_ROOT/dist/Minefield.app"
CONTENTS="$APP_BUNDLE/Contents"

cd "$PROJECT_ROOT"

swift build -c release

rm -rf "$APP_BUNDLE"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources"
cp "$PROJECT_ROOT/.build/release/Minefield" "$CONTENTS/MacOS/Minefield"
cp "$PROJECT_ROOT/Support/Info.plist" "$CONTENTS/Info.plist"
cp "$PROJECT_ROOT/Support/Minefield.icns" "$CONTENTS/Resources/Minefield.icns"

codesign --force --deep --sign - "$APP_BUNDLE"
codesign --verify --deep --strict "$APP_BUNDLE"

echo "$APP_BUNDLE"
