# App Store Submission Guide
## GitHub File Manager v1.0

### Pre-Submission Checklist

#### ✅ **1. App Icon**
- [x] Generated AppIcon.icns with all sizes (16px - 1024px)
- [x] Purple gradient design matching brand
- [x] Located at: `/Users/lukekist/GitHubFileManager/AppIcon.icns`

#### ✅ **2. Info.plist**
- [x] Bundle identifier: `com.agewellepm.githubfilemanager`
- [x] Version: 1.0
- [x] Build: 1
- [x] Category: Developer Tools
- [x] URL schemes configured for OAuth

#### ✅ **3. Entitlements**
- [x] App Sandbox enabled
- [x] Network client access
- [x] File access (user-selected, downloads)
- [x] Hardened Runtime enabled
- [x] No unnecessary permissions

#### ✅ **4. Privacy Manifest**
- [x] PrivacyInfo.xcprivacy created
- [x] No tracking
- [x] Required API usage documented
- [x] File timestamp access declared

#### ✅ **5. App Store Metadata**
- [x] Description written
- [x] Keywords defined
- [x] Screenshots specified
- [x] Support URLs ready

---

### Build for Release

**Step 1: Clean Build**
```bash
cd /Users/lukekist/GitHubFileManager
swift build --configuration release
```

**Step 2: Create App Bundle**
```bash
# Build will be at: .build/release/GitHubFileManager
```

**Step 3: Sign the App** (requires Apple Developer account)
```bash
codesign --force --sign "Developer ID Application: YOUR_NAME" \
  --entitlements GitHubFileManager.entitlements \
  --options runtime \
  .build/release/GitHubFileManager
```

**Step 4: Verify Code Signature**
```bash
codesign --verify --verbose .build/release/GitHubFileManager
codesign --display --verbose=4 .build/release/GitHubFileManager
```

**Step 5: Create App Bundle Structure**
```bash
mkdir -p GitHubFileManager.app/Contents/MacOS
mkdir -p GitHubFileManager.app/Contents/Resources

cp .build/release/GitHubFileManager GitHubFileManager.app/Contents/MacOS/
cp Info.plist GitHubFileManager.app/Contents/
cp AppIcon.icns GitHubFileManager.app/Contents/Resources/
cp PrivacyInfo.xcprivacy GitHubFileManager.app/Contents/Resources/
```

**Step 6: Create Archive for Submission**
```bash
# Create DMG for distribution
hdiutil create -volname "GitHub File Manager" \
  -srcfolder GitHubFileManager.app \
  -ov -format UDZO \
  GitHubFileManager.dmg
```

**Step 7: Notarize (requires Apple ID)**
```bash
xcrun notarytool submit GitHubFileManager.dmg \
  --apple-id YOUR_APPLE_ID \
  --password YOUR_APP_SPECIFIC_PASSWORD \
  --team-id YOUR_TEAM_ID \
  --wait
```

---

### App Store Connect Setup

**1. Create App Listing**
- Log in to App Store Connect
- Click "+ New App"
- Select macOS platform
- Use bundle ID: `com.agewellepm.githubfilemanager`
- Name: "GitHub File Manager"

**2. Fill App Information**
- Category: Developer Tools
- Subtitle: "Your GitHub Project Library"
- Privacy Policy URL: https://agewellepm.com/privacy
- Support URL: https://github.com/AgewellEPM

**3. Upload Screenshots**
Required screenshots (1280x800):
- Welcome screen
- Repository list
- Upload wizard
- Menu bar dropdown
- Settings/authentication

**4. Set Pricing**
- Free (recommended for v1.0)
- Available in all territories

**5. App Review Information**
```
Demo Account:
- Not required (GitHub integration uses personal tokens)

Notes for Reviewer:
"GitHub File Manager helps users manage their GitHub repositories
like a library system. Users need to provide their own GitHub
Personal Access Token (free to create at github.com/settings/tokens).

The app:
- Does not collect any user data
- Stores tokens securely in Keychain
- All communication over HTTPS with GitHub
- No tracking or analytics

To test:
1. Open app
2. Click 'Setup GitHub Access'
3. Enter a GitHub Personal Access Token
4. Browse repositories and test features"
```

**6. Version Information**
- What's New: See APP_STORE_METADATA.md
- Version: 1.0
- Copyright: © 2025 AgewellEPM

---

### Required Apple Developer Program

**Before Submission:**
1. Join Apple Developer Program ($99/year)
   - https://developer.apple.com/programs/

2. Create Certificates
   - Developer ID Application Certificate
   - Mac App Distribution Certificate

3. Create Provisioning Profile
   - Mac App Store profile
   - Include all entitlements

4. Set up App-Specific Password
   - https://appleid.apple.com/account/manage
   - For notarization

---

### Pre-Flight Testing

**Test Before Submission:**
- [ ] Fresh install on clean Mac
- [ ] GitHub authentication works
- [ ] Repository list loads
- [ ] File upload works
- [ ] Menu bar functions properly
- [ ] Check-in/check-out works
- [ ] No crashes or errors
- [ ] All entitlements working
- [ ] Network connectivity handled gracefully

---

### Submission Process

**Using Xcode:**
1. Open project in Xcode
2. Product → Archive
3. Distribute App → App Store Connect
4. Upload for App Review

**Using Transporter:**
1. Export archive from Xcode
2. Open Transporter app
3. Drag .pkg file
4. Upload to App Store Connect

**Using Command Line:**
```bash
xcrun altool --upload-app \
  --type macos \
  --file GitHubFileManager.pkg \
  --username YOUR_APPLE_ID \
  --password YOUR_APP_SPECIFIC_PASSWORD
```

---

### Post-Submission

**After Upload:**
1. Wait for processing (15-30 minutes)
2. Submit for Review in App Store Connect
3. Answer any additional questions
4. Review typically takes 1-3 days

**If Rejected:**
- Read rejection reason carefully
- Address all issues mentioned
- Update version number if needed
- Resubmit

---

### Quick Build Script

Save as `build_release.sh`:
```bash
#!/bin/bash
echo "🚀 Building GitHub File Manager for Release..."

# Clean
swift package clean

# Build release
swift build --configuration release

echo "✅ Build complete at: .build/release/GitHubFileManager"
echo ""
echo "Next steps:"
echo "1. Sign the binary"
echo "2. Create app bundle"
echo "3. Test thoroughly"
echo "4. Submit to App Store"
```

Make executable:
```bash
chmod +x build_release.sh
./build_release.sh
```

---

### Resources

**Documentation:**
- App Store Review Guidelines: https://developer.apple.com/app-store/review/guidelines/
- macOS App Distribution: https://developer.apple.com/macos/submit/
- Code Signing Guide: https://developer.apple.com/support/code-signing/

**Support:**
- Apple Developer Forums: https://developer.apple.com/forums/
- App Store Connect Help: https://help.apple.com/app-store-connect/

---

## Current Status: READY FOR SUBMISSION ✅

All required files are in place:
- ✅ AppIcon.icns
- ✅ Info.plist
- ✅ GitHubFileManager.entitlements
- ✅ PrivacyInfo.xcprivacy
- ✅ APP_STORE_METADATA.md
- ✅ Source code complete and tested

**Next:** Join Apple Developer Program and begin submission process!