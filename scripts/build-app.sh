#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="DockLatch"
BUNDLE_ID="${BUNDLE_ID:-io.github.docklatch}"
APP_VERSION="${APP_VERSION:-1.3.0}"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
INSTALL_TO_APPLICATIONS=false
BUILD_UNIVERSAL=true

for arg in "$@"; do
    case "$arg" in
        --install)
            INSTALL_TO_APPLICATIONS=true
            ;;
        --native)
            BUILD_UNIVERSAL=false
            ;;
        --universal)
            BUILD_UNIVERSAL=true
            ;;
        *)
            echo "Unknown argument: $arg" >&2
            echo "Usage: $0 [--universal|--native] [--install]" >&2
            exit 1
            ;;
    esac
done

# Validate Info.plist interpolated values to prevent malformed XML.
if [[ ! "$BUNDLE_ID" =~ ^[A-Za-z0-9.-]+$ ]]; then
    echo "Invalid BUNDLE_ID: $BUNDLE_ID" >&2
    exit 1
fi
if [[ ! "$APP_VERSION" =~ ^[0-9]+(\.[0-9]+){0,2}(-[A-Za-z0-9.-]+)?$ ]]; then
    echo "Invalid APP_VERSION: $APP_VERSION" >&2
    exit 1
fi

cd "$ROOT_DIR"

BUNDLE_DIR="$ROOT_DIR/dist/$APP_NAME.app"
rm -rf "$BUNDLE_DIR"
mkdir -p "$BUNDLE_DIR/Contents/MacOS" "$BUNDLE_DIR/Contents/Resources"

if [ "$BUILD_UNIVERSAL" = true ]; then
    TMP_ARCH_DIR="$(mktemp -d)"
    trap 'rm -rf "$TMP_ARCH_DIR"' EXIT

    echo "==> Building arm64 release slice..."
    # shellcheck disable=SC2086
    swift build -c release --arch arm64 ${SWIFT_BUILD_FLAGS:-}
    # shellcheck disable=SC2086
    ARM64_BIN="$(swift build -c release --arch arm64 ${SWIFT_BUILD_FLAGS:-} --show-bin-path)/$APP_NAME"
    cp "$ARM64_BIN" "$TMP_ARCH_DIR/$APP_NAME-arm64"

    echo "==> Building x86_64 release slice..."
    # shellcheck disable=SC2086
    swift build -c release --arch x86_64 ${SWIFT_BUILD_FLAGS:-}
    # shellcheck disable=SC2086
    X86_64_BIN="$(swift build -c release --arch x86_64 ${SWIFT_BUILD_FLAGS:-} --show-bin-path)/$APP_NAME"
    cp "$X86_64_BIN" "$TMP_ARCH_DIR/$APP_NAME-x86_64"

    echo "==> Creating Universal Binary (arm64 + x86_64)..."
    lipo -create \
        "$TMP_ARCH_DIR/$APP_NAME-arm64" \
        "$TMP_ARCH_DIR/$APP_NAME-x86_64" \
        -output "$BUNDLE_DIR/Contents/MacOS/$APP_NAME"

    ARCHS="$(lipo -archs "$BUNDLE_DIR/Contents/MacOS/$APP_NAME")"
    echo "==> Verified architectures: $ARCHS"
    if [[ "$ARCHS" != *"arm64"* || "$ARCHS" != *"x86_64"* ]]; then
        echo "Expected universal binary containing arm64 and x86_64, got: $ARCHS" >&2
        exit 1
    fi
else
    echo "==> Building native release binary with SwiftPM..."
    # shellcheck disable=SC2086
    swift build -c release ${SWIFT_BUILD_FLAGS:-}
    # shellcheck disable=SC2086
    BIN_PATH="$(swift build -c release ${SWIFT_BUILD_FLAGS:-} --show-bin-path)/$APP_NAME"
    cp "$BIN_PATH" "$BUNDLE_DIR/Contents/MacOS/$APP_NAME"
fi

echo "==> Generating AppIcon.icns..."
if [ -f "$ROOT_DIR/Assets/AppIcon.png" ]; then
    swift "$ROOT_DIR/scripts/generate-icon.swift" "$BUNDLE_DIR/Contents/Resources/AppIcon.icns" "$ROOT_DIR/Assets/AppIcon.png"
else
    swift "$ROOT_DIR/scripts/generate-icon.swift" "$BUNDLE_DIR/Contents/Resources/AppIcon.icns"
fi

echo "==> Writing Info.plist..."
cat > "$BUNDLE_DIR/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon.icns</string>
    <key>CFBundleIconName</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$APP_VERSION</string>
    <key>CFBundleVersion</key>
    <string>6</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSSupportsAutomaticGraphicsSwitching</key>
    <true/>
</dict>
</plist>
EOF

echo "==> Code signing bundle (identity: $SIGN_IDENTITY)..."
if [ "$SIGN_IDENTITY" = "-" ]; then
    codesign --force --deep --sign - "$BUNDLE_DIR"
else
    # Enable Apple Hardened Runtime + secure timestamp when signing with a real certificate.
    codesign --force --deep --options runtime --timestamp --sign "$SIGN_IDENTITY" "$BUNDLE_DIR"
fi

echo "==> Verifying signature..."
codesign --verify --deep --strict "$BUNDLE_DIR"

# Touch bundle root so macOS Finder / IconServices immediately refreshes the app icon.
touch "$BUNDLE_DIR"

echo "==> Built successfully: $BUNDLE_DIR"

if [ "$INSTALL_TO_APPLICATIONS" = true ]; then
    echo "==> Installing to /Applications/$APP_NAME.app..."
    rm -rf "/Applications/$APP_NAME.app"
    cp -R "$BUNDLE_DIR" "/Applications/$APP_NAME.app"
    echo "==> Installed to /Applications/$APP_NAME.app"
fi
