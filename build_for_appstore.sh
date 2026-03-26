#!/bin/bash

# App Store Build Script for GitHub File Manager
# Roll SEO LLC (Team ID: VN5845CUT7)

set -e

APP_NAME="GitHubFileManager"
BUNDLE_ID="com.agewellepm.githubfilemanager"
TEAM_ID="VN5845CUT7"
BUNDLE_DIR="${APP_NAME}.app"
ARCHIVE_DIR="${APP_NAME}.xcarchive"

echo "=== Building GitHub File Manager for App Store ==="

# Step 1: Build
echo "[1/5] Building release binary..."
swift build -c release

# Step 2: Create app bundle
echo "[2/5] Creating app bundle..."
rm -rf "$BUNDLE_DIR"
mkdir -p "${BUNDLE_DIR}/Contents/MacOS"
mkdir -p "${BUNDLE_DIR}/Contents/Resources"

cp ".build/release/${APP_NAME}" "${BUNDLE_DIR}/Contents/MacOS/"
cp Info.plist "${BUNDLE_DIR}/Contents/"
cp AppIcon.icns "${BUNDLE_DIR}/Contents/Resources/"
cp PrivacyInfo.xcprivacy "${BUNDLE_DIR}/Contents/Resources/"

# Step 3: Sign
echo "[3/5] Code signing..."

# Try Apple Distribution first (App Store), fall back to Apple Development (testing)
if security find-identity -v -p codesigning | grep -q "Apple Distribution"; then
    SIGN_IDENTITY="Apple Distribution: Roll SEO LLC (${TEAM_ID})"
    echo "    Using: Apple Distribution certificate"
elif security find-identity -v -p codesigning | grep -q "3rd Party Mac Developer Application"; then
    SIGN_IDENTITY="3rd Party Mac Developer Application: Roll SEO LLC (${TEAM_ID})"
    echo "    Using: 3rd Party Mac Developer Application certificate"
elif security find-identity -v -p codesigning | grep -q "Apple Development"; then
    SIGN_IDENTITY="Apple Development: luke kist (BSB58U2BBV)"
    echo "    Using: Apple Development certificate (NOT valid for App Store — see instructions below)"
else
    echo "ERROR: No valid signing certificate found."
    echo "Create one at https://developer.apple.com/account/resources/certificates"
    exit 1
fi

codesign --force \
    --sign "$SIGN_IDENTITY" \
    --entitlements GitHubFileManager.entitlements \
    --options runtime \
    --timestamp \
    "${BUNDLE_DIR}"

# Step 4: Verify
echo "[4/5] Verifying..."
codesign --verify --verbose "${BUNDLE_DIR}"

# Step 5: Package for upload
echo "[5/5] Creating installer package..."
productbuild --component "${BUNDLE_DIR}" /Applications \
    --sign "$SIGN_IDENTITY" \
    "${APP_NAME}.pkg" 2>/dev/null || \
productbuild --component "${BUNDLE_DIR}" /Applications \
    "${APP_NAME}.pkg"

echo ""
echo "=== Build Complete ==="
echo "  App:     ${BUNDLE_DIR}"
echo "  Package: ${APP_NAME}.pkg"
echo ""

if echo "$SIGN_IDENTITY" | grep -q "Apple Development"; then
    echo "*** NOT READY FOR APP STORE ***"
    echo ""
    echo "You need to create these certificates at:"
    echo "  https://developer.apple.com/account/resources/certificates/list"
    echo ""
    echo "  1. 'Apple Distribution' certificate — signs the app"
    echo "  2. 'Mac Installer Distribution' certificate — signs the .pkg"
    echo ""
    echo "Then re-run this script."
else
    echo "Ready to upload! Use one of:"
    echo "  1. Transporter app (from Mac App Store)"
    echo "  2. xcrun altool --upload-app -f ${APP_NAME}.pkg -t macos -u YOUR_APPLE_ID -p APP_SPECIFIC_PASSWORD"
    echo "  3. xcrun notarytool submit ${APP_NAME}.pkg --apple-id YOUR_APPLE_ID --team-id ${TEAM_ID} --password APP_SPECIFIC_PASSWORD"
fi
