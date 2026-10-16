#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MACOS_DIR="$ROOT/macos"
BUILD_DIR="$ROOT/.macos-build"
APP="$BUILD_DIR/NextPlan.app"
OUTPUT_DIR="${NEXTPLAN_OUTPUT_DIR:-$ROOT/../outputs}"

rm -rf "$BUILD_DIR"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/Web" "$OUTPUT_DIR"
export CLANG_MODULE_CACHE_PATH="$BUILD_DIR/module-cache"
mkdir -p "$CLANG_MODULE_CACHE_PATH"
export SWIFT_MODULECACHE_PATH="$BUILD_DIR/swift-module-cache"
mkdir -p "$SWIFT_MODULECACHE_PATH"

if ! swiftc \
    -target arm64-apple-macosx13.0 \
    -module-cache-path "$SWIFT_MODULECACHE_PATH" \
    -framework AppKit \
    -framework WebKit \
    "$MACOS_DIR/NextPlanApp.swift" \
    -o "$APP/Contents/MacOS/NextPlan" >"$BUILD_DIR/swiftc.log" 2>&1; then
  # Command Line Tools do not contain a complete AppKit toolchain. Keep the
  # same installable app shape by opening the deployed NextPlan as a Chrome app.
  cat > "$APP/Contents/MacOS/NextPlan" <<'APP'
#!/bin/bash
set -e
exec open -na "Google Chrome" --args --app="https://frontend-production-01383.up.railway.app"
APP
  chmod +x "$APP/Contents/MacOS/NextPlan"
  echo "Native WebKit build unavailable; created Chrome Web App wrapper. See $BUILD_DIR/swiftc.log" >&2
fi

cp "$ROOT/index.html" "$APP/Contents/Resources/Web/index.html"
cp "$ROOT/apple-web-v1.css" "$APP/Contents/Resources/Web/apple-web-v1.css"
cp "$ROOT/icon.svg" "$APP/Contents/Resources/Web/icon.svg"
cp "$ROOT/manifest.webmanifest" "$APP/Contents/Resources/Web/manifest.webmanifest"
cp "$ROOT/sw.js" "$APP/Contents/Resources/Web/sw.js"
cp "$ROOT/current-action.js" "$APP/Contents/Resources/Web/current-action.js"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDisplayName</key><string>NextPlan</string>
  <key>CFBundleExecutable</key><string>NextPlan</string>
  <key>CFBundleIdentifier</key><string>com.nextplan.lifeos</string>
  <key>CFBundleName</key><string>NextPlan</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSHumanReadableCopyright</key><string>NextPlan</string>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP" >/dev/null

rm -f "$OUTPUT_DIR/NextPlan-macOS.dmg"
hdiutil create -volname NextPlan -srcfolder "$APP" -ov -format UDZO "$OUTPUT_DIR/NextPlan-macOS.dmg" >/dev/null
cp -R "$APP" "$OUTPUT_DIR/NextPlan.app"

echo "Built: $OUTPUT_DIR/NextPlan.app"
echo "Built: $OUTPUT_DIR/NextPlan-macOS.dmg"
