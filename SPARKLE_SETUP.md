# Sparkle Auto-Update Setup Guide

## Overview

GitHub File Manager now includes **Sparkle** - the industry-standard auto-update framework for macOS apps distributed outside the Mac App Store.

**Features:**
- ✅ Automatic background update checks
- ✅ Secure cryptographic signature verification
- ✅ Delta updates (only download what changed)
- ✅ User-friendly update notifications
- ✅ Configurable update schedule
- ✅ Silent background downloads

---

## Initial Setup (One-Time)

### 1. Generate EdDSA Signing Keys

Sparkle uses EdDSA (ed25519) signatures to verify updates are authentic.

```bash
# Install Sparkle tools (if not already installed)
brew install sparkle

# Generate your signing keys
cd /Users/lukekist/GitHubFileManager
sparkle-generate-keys

# Output will show:
# Public key (add to Info.plist): YOUR_PUBLIC_KEY
# Private key (keep secret!): YOUR_PRIVATE_KEY
```

**⚠️ SECURITY:**
- **NEVER commit your private key to git**
- Store private key in password manager or secure keychain
- Only share public key (goes in Info.plist)

### 2. Add Public Key to Info.plist

Edit `Info.plist` and add:

```xml
<key>SUPublicEDKey</key>
<string>YOUR_PUBLIC_KEY_HERE</string>

<key>SUFeedURL</key>
<string>https://your-domain.com/appcast.xml</string>
```

### 3. Host Appcast Feed

Upload `appcast.xml` to a publicly accessible URL:

**Options:**
- GitHub Pages: `https://yourusername.github.io/githubfilemanager/appcast.xml`
- Your domain: `https://your-company.com/updates/appcast.xml`
- S3 bucket: `https://your-bucket.s3.amazonaws.com/appcast.xml`

**Example (GitHub Pages):**

```bash
# Create gh-pages branch
git checkout --orphan gh-pages
git rm -rf .
cp appcast.xml .
git add appcast.xml
git commit -m "Add Sparkle appcast"
git push origin gh-pages

# Enable GitHub Pages in repo settings
# URL will be: https://yourusername.github.io/your-repo/appcast.xml
```

---

## Releasing an Update

### Step 1: Build Release

```bash
cd /Users/lukekist/GitHubFileManager
swift build --configuration release
```

### Step 2: Create App Bundle

```bash
# Create proper .app structure
mkdir -p GitHubFileManager.app/Contents/MacOS
mkdir -p GitHubFileManager.app/Contents/Resources

# Copy binary
cp .build/release/GitHubFileManager GitHubFileManager.app/Contents/MacOS/

# Copy resources
cp Info.plist GitHubFileManager.app/Contents/
cp AppIcon.icns GitHubFileManager.app/Contents/Resources/
cp GitHubFileManager.entitlements GitHubFileManager.app/Contents/Resources/
```

### Step 3: Create ZIP Archive

```bash
# Create a .zip that preserves macOS metadata
ditto -c -k --sequesterRsrc --keepParent \
  GitHubFileManager.app \
  GitHubFileManager-1.1.0.zip
```

### Step 4: Sign the Update

```bash
# Sign with your private key
sparkle-sign-update GitHubFileManager-1.1.0.zip

# Output will show:
# sparkle:edSignature="abc123def456..."
# Copy this signature value
```

### Step 5: Get File Size

```bash
ls -l GitHubFileManager-1.1.0.zip
# Note the size in bytes (e.g., 50000000)
```

### Step 6: Update appcast.xml

Add new `<item>` block at the top:

```xml
<item>
    <title>Version 1.1.0</title>
    <link>https://your-domain.com/downloads/GitHubFileManager-1.1.0.zip</link>
    <sparkle:version>1.1.0</sparkle:version>
    <sparkle:shortVersionString>1.1.0</sparkle:shortVersionString>
    <description><![CDATA[
        <h2>What's New</h2>
        <ul>
            <li>Your changes here</li>
        </ul>
    ]]></description>
    <pubDate>Mon, 30 Sep 2025 00:00:00 +0000</pubDate>
    <enclosure
        url="https://your-domain.com/downloads/GitHubFileManager-1.1.0.zip"
        sparkle:version="1.1.0"
        sparkle:shortVersionString="1.1.0"
        sparkle:edSignature="YOUR_SIGNATURE_FROM_STEP_4"
        length="50000000"
        type="application/octet-stream" />
    <sparkle:minimumSystemVersion>13.0</sparkle:minimumSystemVersion>
</item>
```

### Step 7: Upload Files

```bash
# Upload the .zip to your server/CDN
# Upload the updated appcast.xml

# Example using scp:
scp GitHubFileManager-1.1.0.zip user@your-server.com:/var/www/downloads/
scp appcast.xml user@your-server.com:/var/www/

# Or using GitHub Releases:
gh release create v1.1.0 GitHubFileManager-1.1.0.zip
```

### Step 8: Update Info.plist Version

```xml
<key>CFBundleShortVersionString</key>
<string>1.1.0</string>
<key>CFBundleVersion</key>
<string>2</string>
```

---

## Testing Auto-Update

### Test in Development

```bash
# Build and run
swift build --configuration release
.build/release/GitHubFileManager

# Go to Settings → Updates → Check for Updates
```

### Test Update Flow

1. Install version 1.0.0 on test Mac
2. Release version 1.1.0 with appcast
3. Launch app
4. Should see "Update available" notification
5. Click "Install Update"
6. App restarts with new version

---

## Configuration Options

### In SparkleUpdaterManager.swift:

```swift
// Change update check interval
updater.updateCheckInterval = 86400  // 24 hours (in seconds)

// Enable/disable automatic checks
updater.automaticallyChecksForUpdates = true

// Enable/disable automatic downloads
updater.automaticallyDownloadsUpdates = true
```

### Update Channels

Support beta and stable channels:

```swift
func allowedChannels(for updater: SPUUpdater) -> Set<String> {
    #if DEBUG
    return ["beta", "stable"]
    #else
    return ["stable"]
    #endif
}
```

In appcast.xml:
```xml
<sparkle:channel>beta</sparkle:channel>  <!-- Add to item -->
```

---

## Menu Integration

Sparkle is already integrated in the menu bar:

```swift
// In MenuBarManager.swift (add this):
let updateMenuItem = sparkleUpdater.createUpdateMenuItem()
menu.addItem(updateMenuItem)
```

---

## User Experience

### What Users See:

1. **Update Available:**
   - Small notification: "A new version of GitHub File Manager is available!"
   - "Install Update" button

2. **Downloading:**
   - Progress bar: "Downloading update..."
   - Can continue using app

3. **Ready to Install:**
   - "Update downloaded. Restart to install?"
   - "Install and Relaunch" button

4. **Installing:**
   - App quits
   - Update installs
   - App relaunches automatically

---

## Security Best Practices

### ✅ DO:
- Sign all releases with EdDSA
- Use HTTPS for appcast and downloads
- Keep private key secure (never commit)
- Verify signatures before installing
- Use hardened runtime
- Enable app sandbox

### ❌ DON'T:
- Distribute unsigned updates
- Use HTTP (unencrypted)
- Share private key
- Skip signature verification
- Allow downgrades without warning

---

## Troubleshooting

### Update Check Fails

```bash
# Check appcast URL is accessible
curl https://your-domain.com/appcast.xml

# Check SSL certificate is valid
curl -v https://your-domain.com/appcast.xml

# Check signature is correct
sparkle-verify-signature GitHubFileManager-1.1.0.zip YOUR_PUBLIC_KEY
```

### Update Won't Install

- Check code signing is correct
- Verify entitlements include update permissions
- Check app is not quarantined
- Look in Console.app for Sparkle logs

### Users Not Getting Updates

- Verify appcast.xml is publicly accessible
- Check version numbers are higher than current
- Ensure `SUFeedURL` in Info.plist is correct
- Confirm `automaticallyChecksForUpdates` is enabled

---

## Monitoring Updates

### Track Update Adoption

Add analytics to Sparkle delegate:

```swift
func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
    // Track: User saw update notification
    Analytics.track("update_available", version: item.displayVersionString)
}

func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) {
    // Track: User clicked "Install"
    Analytics.track("update_accepted", version: update.displayVersionString)
}
```

---

## Resources

- **Sparkle Documentation:** https://sparkle-project.org/documentation/
- **GitHub Repo:** https://github.com/sparkle-project/Sparkle
- **Signing Guide:** https://sparkle-project.org/documentation/signing/
- **Appcast Format:** https://sparkle-project.org/documentation/publishing/

---

## Quick Reference

### Generate Keys
```bash
sparkle-generate-keys
```

### Sign Update
```bash
sparkle-sign-update YourApp.zip
```

### Create Archive
```bash
ditto -c -k --sequesterRsrc --keepParent YourApp.app YourApp.zip
```

### Update Info.plist
```xml
<key>SUPublicEDKey</key>
<string>YOUR_PUBLIC_KEY</string>
<key>SUFeedURL</key>
<string>https://your-domain.com/appcast.xml</string>
```

---

## Support

For issues with Sparkle:
- GitHub Issues: https://github.com/sparkle-project/Sparkle/issues
- Documentation: https://sparkle-project.org/documentation/

For issues with GitHub File Manager updates:
- Contact: support@your-domain.com
- GitHub: https://github.com/yourusername/githubfilemanager/issues