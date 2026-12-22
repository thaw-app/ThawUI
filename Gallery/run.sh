#!/bin/sh
# Builds the gallery, wraps it in an app bundle so it gets a menu bar and keyboard focus, and opens it.
set -eu
cd "$(dirname "$0")"
swift build
app=".build/ThawUI Gallery.app"
bin="$(swift build --show-bin-path)"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin/Gallery" "$app/Contents/MacOS/Gallery"
cp -R "$bin"/*.bundle "$app/Contents/Resources/"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Gallery</string>
<key>CFBundleIdentifier</key><string>local.thawui.gallery</string>
<key>CFBundleName</key><string>ThawUI Gallery</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSMinimumSystemVersion</key><string>26.0</string>
<key>NSPrincipalClass</key><string>NSApplication</string>
</dict></plist>
PLIST
codesign --force --sign - "$app"
[ "${1:-}" = "--no-open" ] || open "$app"
