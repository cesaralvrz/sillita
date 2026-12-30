#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="Sillita"
BUNDLE_ID="com.cesaralvrz.sillita"
VERSION="${SILLITA_VERSION:-0.1.0}"
BUILD_NUMBER="${SILLITA_BUILD:-1}"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/${APP_NAME}.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

echo "🔨 Compilando ${APP_NAME} (release)..."
cd "$ROOT_DIR"
swift build -c release

BIN_DIR="$(swift build -c release --show-bin-path)"
EXECUTABLE="$BIN_DIR/SillitaApp"
RESOURCE_BUNDLE="$BIN_DIR/Sillita_SillitaApp.bundle"

if [[ ! -f "$EXECUTABLE" ]]; then
  echo "❌ No se encontró el binario en $EXECUTABLE" >&2
  exit 1
fi

echo "📦 Construyendo ${APP_BUNDLE}..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$EXECUTABLE" "$MACOS_DIR/$APP_NAME"
chmod +x "$MACOS_DIR/$APP_NAME"

if [[ -d "$RESOURCE_BUNDLE" ]]; then
  cp -R "$RESOURCE_BUNDLE" "$RESOURCES_DIR/"
  # SwiftPM Bundle.module looks at Bundle.main.bundleURL for Sillita_SillitaApp.bundle as well as Resources/
  cp -R "$RESOURCE_BUNDLE" "$APP_BUNDLE/"
fi

if [[ -f "$ROOT_DIR/Sources/SillitaApp/Resources/AppIcon.icns" ]]; then
  cp "$ROOT_DIR/Sources/SillitaApp/Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
fi

cat > "$CONTENTS_DIR/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>es</string>
    <key>CFBundleDisplayName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${BUILD_NUMBER}</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.productivity</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSDesktopFolderUsageDescription</key>
    <string>Sillita necesita acceso al Escritorio para capturar los archivos que decidas guardar en la silla.</string>
    <key>NSDocumentsFolderUsageDescription</key>
    <string>Sillita necesita acceso a Documentos para organizar tus archivos en carpetas cuando pulses Recoger.</string>
</dict>
</plist>
EOF

printf "APPL????" > "$CONTENTS_DIR/PkgInfo"

echo "✍️ Firmando ad-hoc para uso local/open-source..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "✅ App lista en: $APP_BUNDLE"
