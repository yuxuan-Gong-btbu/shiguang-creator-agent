#!/bin/zsh
set -euo pipefail
PROJECT_DIR="${0:A:h:h}"
APP_DIR="$PROJECT_DIR/dist/拾光 2.1.app"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources" "$PROJECT_DIR/.build/module-cache"
swiftc -swift-version 5 -O -module-cache-path "$PROJECT_DIR/.build/module-cache" -target arm64-apple-macosx14.0 "$PROJECT_DIR"/Sources/*.swift -o "$APP_DIR/Contents/MacOS/ShiGuang"
ICON_DIR="$PROJECT_DIR/.build/AppIcon.iconset"
mkdir -p "$ICON_DIR"
swift -module-cache-path "$PROJECT_DIR/.build/module-cache" "$PROJECT_DIR/scripts/icon.swift" "$ICON_DIR"
for SIZE in 16 32 128 256 512; do
  sips -z "$SIZE" "$SIZE" "$ICON_DIR/icon_512x512@2x.png" --out "$ICON_DIR/icon_${SIZE}x${SIZE}.png" >/dev/null
  DOUBLE_SIZE=$((SIZE * 2))
  if [[ "$SIZE" != "512" ]]; then
    sips -z "$DOUBLE_SIZE" "$DOUBLE_SIZE" "$ICON_DIR/icon_512x512@2x.png" --out "$ICON_DIR/icon_${SIZE}x${SIZE}@2x.png" >/dev/null
  fi
done
python3 "$PROJECT_DIR/scripts/bundle.py" "$PROJECT_DIR"
codesign --force --sign - "$APP_DIR"
echo "已构建：$APP_DIR"
