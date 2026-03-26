# Text Input Fix for NSAlert Dialogs

## Problem

When running GitHub File Manager as a **command-line executable** (`.build/debug/GitHubFileManager`), NSAlert text fields cannot receive keyboard input. This happens because:

1. The app runs as a background process without proper activation
2. macOS doesn't grant it "active app" status
3. Text fields in NSAlert dialogs remain inactive

**Symptoms:**
- Can't type in "Check In Changes" commit message field
- Can't type in "Upload Wizard" commit message field
- Can't type in "Commit & Push" message field
- Text fields appear but don't respond to keyboard input

---

## Solution (3-Part Fix)

### **1. Activate App Before Showing Dialog**

Added `NSApp.activate(ignoringOtherApps: true)` before every dialog with text input.

**Before:**
```swift
let alert = NSAlert()
alert.messageText = "Check In Changes"
let inputField = NSTextField(frame: ...)
alert.runModal()
```

**After:**
```swift
// Ensure app is activated for text input to work
NSApp.activate(ignoringOtherApps: true)

let alert = NSAlert()
alert.messageText = "Check In Changes"
let inputField = NSTextField(frame: ...)

// Make text field first responder
DispatchQueue.main.async {
    inputField.becomeFirstResponder()
    alert.window.makeFirstResponder(inputField)
}

alert.runModal()
```

### **2. Set Default Text Values**

Added default text to all text fields so users can just press Enter if they want the default.

**Before:**
```swift
let inputField = NSTextField(frame: ...)
inputField.placeholderString = "Updated files"
```

**After:**
```swift
let inputField = NSTextField(frame: ...)
inputField.placeholderString = "Updated files"
inputField.stringValue = "Updated files" // Default value
```

### **3. Create Proper .app Bundle**

Created `create-app-bundle.sh` script to package the executable as a proper macOS application.

**Why this matters:**
- `.app` bundles are treated as first-class applications by macOS
- Proper activation status and keyboard focus
- Better integration with macOS windowing system
- Required for App Store and distribution

---

## How to Use

### **Option A: Run from App Bundle (Recommended)**

```bash
# Build and create bundle
./create-app-bundle.sh debug

# Run the app
open GitHubFileManager.app
```

Now text input will work properly!

### **Option B: Run from Command Line (Still Works)**

The code fixes also work when running from command line:

```bash
swift build
.build/debug/GitHubFileManager
```

The `NSApp.activate()` calls ensure the app gets proper focus even when running as CLI.

---

## Files Modified

### **MenuBarManager.swift**

Fixed 3 functions:

1. **`checkInFile(_:)`** - Lines 385-409
   - Added `NSApp.activate()`
   - Added `becomeFirstResponder()`
   - Added default text value

2. **`showUploadWizard()`** - Lines 522-531
   - Added `NSApp.activate()`
   - Added `becomeFirstResponder()`

3. **`showCommitDialog()`** - Lines 626-635
   - Added `NSApp.activate()`
   - Added `becomeFirstResponder()`

### **create-app-bundle.sh** (NEW)

Automated script that:
- Builds the project
- Creates proper `.app` bundle structure
- Copies Info.plist and resources
- Sets proper permissions
- Code signs the app (if certificate available)

---

## Testing the Fix

### **Test 1: Check In Changes**

1. Run: `open GitHubFileManager.app`
2. Check out a repository from menu bar
3. Menu bar → Check In Changes
4. **✅ You should be able to type in the commit message field**
5. Press Enter or click "Check In"

### **Test 2: Upload Wizard**

1. Menu bar → Upload Wizard
2. Select files to upload
3. **✅ You should be able to type commit message**
4. Click "Upload"

### **Test 3: Commit & Push**

1. Menu bar → Commit & Push Changes
2. Select project
3. **✅ You should be able to type commit message**
4. Click "Commit & Push"

---

## App Bundle Structure

```
GitHubFileManager.app/
├── Contents/
│   ├── Info.plist          # App metadata
│   ├── PkgInfo             # Package type (APPL)
│   ├── MacOS/
│   │   └── GitHubFileManager    # Executable
│   ├── Resources/
│   │   ├── AppIcon.icns         # App icon
│   │   └── GitHubFileManager.entitlements
│   └── _CodeSignature/          # Code signature (if signed)
```

---

## Distribution

### **For Development:**
```bash
./create-app-bundle.sh debug
open GitHubFileManager.app
```

### **For Release:**
```bash
./create-app-bundle.sh release
open GitHubFileManager.app
```

### **For Distribution:**
```bash
# Create release bundle
./create-app-bundle.sh release

# Create DMG
hdiutil create -volname "GitHub File Manager" \
  -srcfolder GitHubFileManager.app \
  -ov -format UDZO \
  GitHubFileManager.dmg

# Users can now:
# 1. Open the DMG
# 2. Drag GitHubFileManager.app to Applications
# 3. Run from Applications folder
```

---

## Why This Happens

macOS has different app activation modes:

| Run Method | Activation | Text Input |
|------------|-----------|------------|
| Command line (`./GitHubFileManager`) | Background | ❌ Broken |
| App bundle (`open GitHubFileManager.app`) | Foreground | ✅ Works |
| With `NSApp.activate()` | Forced foreground | ✅ Works |

**Our solution uses both:**
1. `NSApp.activate()` - Forces activation (works in both modes)
2. `.app` bundle - Proper macOS app (recommended)

---

## Debugging

If text input still doesn't work:

```bash
# Check if app is properly activated
ps aux | grep GitHubFileManager
# Should NOT show as background process

# Check app bundle structure
ls -la GitHubFileManager.app/Contents/

# Check code signature
codesign -dv GitHubFileManager.app

# Run with debug output
open GitHubFileManager.app
# Then check Console.app for activation logs
```

---

## For App Store Submission

The `.app` bundle structure is **required** for:
- ✅ App Store submission
- ✅ Notarization
- ✅ Distribution outside App Store
- ✅ Proper macOS integration

Use the release bundle:
```bash
./create-app-bundle.sh release
```

Then follow App Store submission process in `APP_STORE_SUBMISSION_GUIDE.md`.

---

## Summary

✅ **Root Cause:** Running as CLI executable without proper app activation
✅ **Fix 1:** Added `NSApp.activate()` to all dialogs with text input
✅ **Fix 2:** Added `becomeFirstResponder()` to focus text fields
✅ **Fix 3:** Created proper `.app` bundle structure
✅ **Result:** Text input now works in all NSAlert dialogs

**Recommendation:** Always run as `.app` bundle for best macOS integration!