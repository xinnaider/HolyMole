#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="HolyMole"
APP_BUNDLE="/Applications/${APP_NAME}.app"

cd "$ROOT"
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/${APP_NAME}"

rm -rf "$APP_BUNDLE"
mkdir -p "${APP_BUNDLE}/Contents/MacOS" "${APP_BUNDLE}/Contents/Resources"
cp "$BIN_PATH" "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
# Bundle generated artwork and ambient loop video if present
if [[ -f "${ROOT}/assets/icon.png" ]]; then
    cp -p "${ROOT}/assets/icon.png" "${APP_BUNDLE}/Contents/Resources/app-icon.png"
fi
for asset in mascot.png kpi-disk.png kpi-memory.png kpi-cpu.png kpi-battery.png ambient-bg.png ambient-loop.mp4; do
    if [[ -f "${ROOT}/assets/${asset}" ]]; then
        cp -p "${ROOT}/assets/${asset}" "${APP_BUNDLE}/Contents/Resources/${asset}"
    fi
done
# Generate full-bleed 1024x1024 AppIcon.icns (prefer assets/icon.png, fallback to full-viewport SVG)
TMP_ICON="$(mktemp -d)"
ICONSET="${TMP_ICON}/AppIcon.iconset"
mkdir -p "$ICONSET"

if [[ -f "${ROOT}/assets/icon.png" ]]; then
    cp "${ROOT}/assets/icon.png" "${TMP_ICON}/base.png"
elif [[ -f "${ROOT}/assets/icon.svg" ]] && [[ -x "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ]]; then
    cat > "${TMP_ICON}/render.html" << HTML
<!DOCTYPE html>
<html>
<head><style>
  html, body { margin: 0; padding: 0; width: 1024px; height: 1024px; overflow: hidden; background: transparent; }
  img { width: 1024px; height: 1024px; display: block; }
</style></head>
<body><img src="file://${ROOT}/assets/icon.svg" /></body>
</html>
HTML
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
        --headless=new --disable-gpu --default-background-color=00000000 \
        --window-size=1024,1024 --screenshot="${TMP_ICON}/base.png" \
        "file://${TMP_ICON}/render.html" >/dev/null 2>&1 || true
fi

if [[ -f "${TMP_ICON}/base.png" ]]; then
    for sz in 16 32 128 256 512; do
        sips -z "$sz" "$sz" "${TMP_ICON}/base.png" --out "${ICONSET}/icon_${sz}x${sz}.png" >/dev/null 2>&1 || true
        dbl=$((sz * 2))
        sips -z "$dbl" "$dbl" "${TMP_ICON}/base.png" --out "${ICONSET}/icon_${sz}x${sz}@2x.png" >/dev/null 2>&1 || true
    done
    iconutil -c icns "$ICONSET" -o "${APP_BUNDLE}/Contents/Resources/AppIcon.icns" 2>/dev/null || true
fi
rm -rf "$TMP_ICON"

cat > "${APP_BUNDLE}/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>HolyMole</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.holymole.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>HolyMole</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSRequiresAquaSystemAppearance</key>
    <false/>
</dict>
</plist>
EOF

codesign --force --deep --sign - "$APP_BUNDLE"
echo "Installed: $APP_BUNDLE"
