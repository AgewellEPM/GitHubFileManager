#!/bin/bash

# Create proper .app bundle for GitHub File Manager
# This fixes text input issues with NSAlert dialogs

set -e

echo "🚀 Creating GitHub File Manager.app bundle..."

# Build configuration (debug or release)
CONFIG="${1:-debug}"
echo "📦 Building in $CONFIG mode..."

# Clean and build
swift build --configuration $CONFIG

# Paths - Swift Package Manager uses architecture-specific directories
BUILD_DIR=".build/arm64-apple-macosx/$CONFIG"

APP_NAME="GitHubFileManager.app"
CONTENTS="$APP_NAME/Contents"
MACOS="$CONTENTS/MacOS"
RESOURCES="$CONTENTS/Resources"
FRAMEWORKS="$CONTENTS/Frameworks"

# Remove old bundle if exists
if [ -d "$APP_NAME" ]; then
    echo "🗑️  Removing old app bundle..."
    rm -rf "$APP_NAME"
fi

# Create bundle structure
echo "📁 Creating bundle structure..."
mkdir -p "$MACOS"
mkdir -p "$RESOURCES"
mkdir -p "$FRAMEWORKS"

# Copy executable
echo "📦 Copying executable..."
cp "$BUILD_DIR/GitHubFileManager" "$MACOS/"
chmod +x "$MACOS/GitHubFileManager"

# Copy Sparkle framework
echo "📦 Copying Sparkle framework..."
if [ "$CONFIG" = "release" ]; then
    SPARKLE_PATH=".build/arm64-apple-macosx/release/Sparkle.framework"
else
    SPARKLE_PATH=".build/arm64-apple-macosx/debug/Sparkle.framework"
fi

if [ -d "$SPARKLE_PATH" ]; then
    cp -R "$SPARKLE_PATH" "$FRAMEWORKS/"
    echo "   ✅ Copied from: $SPARKLE_PATH"
else
    # Fallback: search for it
    SPARKLE_PATH=$(find .build -name "Sparkle.framework" -type d -path "*/macos-*" | head -1)
    if [ -n "$SPARKLE_PATH" ]; then
        cp -R "$SPARKLE_PATH" "$FRAMEWORKS/"
        echo "   ✅ Copied from: $SPARKLE_PATH"
    else
        echo "   ⚠️  Warning: Sparkle framework not found!"
    fi
fi

# Copy Info.plist
echo "📄 Copying Info.plist..."
cp Info.plist "$CONTENTS/"

# Copy app icon if exists
if [ -f "AppIcon.icns" ]; then
    echo "🎨 Copying app icon..."
    cp AppIcon.icns "$RESOURCES/"
fi

# Copy entitlements if exists
if [ -f "GitHubFileManager.entitlements" ]; then
    echo "🔐 Copying entitlements..."
    cp GitHubFileManager.entitlements "$RESOURCES/"
fi

# Create PkgInfo
echo "📝 Creating PkgInfo..."
echo -n "APPL????" > "$CONTENTS/PkgInfo"

# Set proper permissions
echo "🔒 Setting permissions..."
chmod -R 755 "$APP_NAME"

# Fix rpath for Sparkle framework
echo "🔧 Fixing rpath for frameworks..."
install_name_tool -add_rpath "@executable_path/../Frameworks" "$MACOS/GitHubFileManager" 2>/dev/null || echo "   ℹ️  rpath already set"

# Code sign (if developer ID available)
if security find-identity -v -p codesigning | grep -q "Developer ID Application"; then
    echo "✍️  Code signing..."
    codesign --force --deep --sign "Developer ID Application" "$APP_NAME" 2>/dev/null || echo "⚠️  Code signing skipped (no valid certificate)"
else
    echo "⚠️  No Developer ID found, skipping code signing"
fi

echo ""
echo "✅ App bundle created: $APP_NAME"
echo ""
echo "📍 Location: $(pwd)/$APP_NAME"
echo ""
echo "To run:"
echo "  open $APP_NAME"
echo ""
echo "To test text input:"
echo "  1. Open the app"
echo "  2. Use menu bar → Check In Changes"
echo "  3. You should now be able to type in the commit message field"
echo ""