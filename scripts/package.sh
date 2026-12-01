#!/bin/bash
# Gera build/CCMonitor.app (app de barra de menu, sem ícone no Dock).
# Uso: scripts/package.sh [--install]   (--install copia para ~/Applications)
set -e
cd "$(dirname "$0")/.."
swift build -c release
APP=build/CCMonitor.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp scripts/statusline-capture.sh "$APP/Contents/Resources/statusline.sh"
cp .build/release/CCMonitor "$APP/Contents/MacOS/CCMonitor"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleLocalizations</key><array><string>en</string><string>pt-BR</string></array>
  <key>CFBundleName</key><string>CCMonitor</string>
  <key>CFBundleDisplayName</key><string>CCMonitor</string>
  <key>CFBundleIdentifier</key><string>io.github.thiagotks2.ccmonitor</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleExecutable</key><string>CCMonitor</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$APP" 2>/dev/null || true
echo "Gerado: $APP"
if [ "$1" = "--install" ]; then
  mkdir -p ~/Applications && rm -rf ~/Applications/CCMonitor.app && cp -R "$APP" ~/Applications/
  echo "Instalado em ~/Applications/CCMonitor.app"
fi
