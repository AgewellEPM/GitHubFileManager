#!/bin/bash

# Create Mac app bundle for GitHubFileManager

echo "Creating Mac app bundle for GitHubFileManager..."

# Clean up old bundle if it exists
if [ -d "GitHubFileManager.app" ]; then
    echo "Removing old app bundle..."
    rm -rf GitHubFileManager.app
fi

# Create app bundle structure
echo "Creating app bundle structure..."
mkdir -p GitHubFileManager.app/Contents/MacOS
mkdir -p GitHubFileManager.app/Contents/Resources

# Copy executable
echo "Copying executable..."
cp .build/release/GitHubFileManager GitHubFileManager.app/Contents/MacOS/

# Copy Info.plist
echo "Copying Info.plist..."
cp Info.plist GitHubFileManager.app/Contents/

# Copy icon file
echo "Copying app icon..."
if [ -f "AppIcon.icns" ]; then
    cp AppIcon.icns GitHubFileManager.app/Contents/Resources/
else
    echo "Warning: AppIcon.icns not found"
fi

# Copy entitlements
echo "Copying entitlements..."
if [ -f "GitHubFileManager.entitlements" ]; then
    cp GitHubFileManager.entitlements GitHubFileManager.app/Contents/
fi

# Copy privacy manifest
echo "Copying privacy manifest..."
if [ -f "PrivacyInfo.xcprivacy" ]; then
    cp PrivacyInfo.xcprivacy GitHubFileManager.app/Contents/Resources/
fi

# Sign the app bundle (will fail if no signing identity is available)
echo "Attempting to sign app bundle..."
if security find-identity -p codesigning | grep -q "Developer ID Application"; then
    echo "Found Developer ID certificate, signing app..."
    codesign --deep --force --verify --verbose --sign "Developer ID Application" GitHubFileManager.app
    echo "Verifying signature..."
    codesign --verify --verbose GitHubFileManager.app
else
    echo "No Developer ID certificate found. App will not be signed."
    echo "To sign for Mac App Store, you need:"
    echo "  1. An Apple Developer account"
    echo "  2. Developer ID Application certificate installed"
    echo "  3. Proper provisioning profile"
fi

echo ""
echo "✅ App bundle created at: $(pwd)/GitHubFileManager.app"
echo ""
echo "Next steps for Mac App Store deployment:"
echo "  1. Open the project in Xcode (double-click Package.swift)"
echo "  2. Select your development team in project settings"
echo "  3. Choose 'Product > Archive' from the menu"
echo "  4. Click 'Distribute App' in the Organizer"
echo "  5. Follow the Mac App Store submission wizard"
echo ""
echo "The app is ready for Mac App Store submission once properly signed!"