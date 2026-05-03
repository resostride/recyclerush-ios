# Google Play Store Submission Checklist

This document guides the final steps before releasing Recycle Rush to Google Play Store.

## Pre-Submission (Development)

### 1. Code & Build Preparation
- [ ] Update version in `pubspec.yaml` (semantic versioning, e.g., 1.0.0+1)
  - First number: major.minor.patch (1.0.0)
  - Second number: Android build version (1)
- [ ] Run `flutter clean && flutter pub get`
- [ ] Run `flutter analyze` — fix any warnings
- [ ] Test all game screens on emulator (Splash → Menu → Game → GameOver)
- [ ] Verify Google Sign-In flow:
  - [ ] Sign-in screen appears on first launch
  - [ ] Google chooser opens
  - [ ] User authenticated successfully
  - [ ] Profile persists across app restarts

### 2. Device & Platform Testing
**Test on minimum 2 real Android devices (API 21+):**
- [ ] Samsung phone (6.0"+, 4GB+ RAM)
- [ ] Pixel phone (smaller screen test)
- [ ] Tablet (if targeting tablets)

**Per device, verify:**
- [ ] App launches without crashes
- [ ] Audio plays (menu music, SFX)
- [ ] Game runs smoothly (60fps target)
- [ ] Touch input works (item dragging)
- [ ] Google Sign-In completes
- [ ] Scoring logic works
- [ ] Game persists data across restarts

### 3. Firebase Preparation
- [ ] Ensure `google-services.json` is in `android/app/`
- [ ] Verify Firebase project name matches Play Store app name
- [ ] Confirm Google Sign-In provider enabled in Firebase Auth
- [ ] Add Play Store SHA-1 and SHA-256 to Firebase Android app settings
  - Get from Play Console > App integrity once you create the listing
- [ ] Configure Firestore security rules (from FIREBASE_SETUP.md section 13)
  ```rules
  rules_version = '2';
  service cloud.firestore {
    match /databases/{database}/documents {
      match /profiles/{uid} {
        allow read, write: if request.auth != null && request.auth.uid == uid;
      }
      match /shop_items/{itemId} {
        allow read: if true;
        allow write: if false;
      }
      match /leaderboards/{mode}/entries/{uid} {
        allow read: if true;
        allow write: if request.auth != null && request.auth.uid == uid;
      }
    }
  }
  ```

### 4. Build Signed APK
```bash
cd recycle_rush/

# Option A: Use helper script (recommended)
./build_release.sh

# Option B: Manual build (requires GOOGLE_SIGN_IN_SERVER_CLIENT_ID from google-services.json)
flutter build apk --release \
  --dart-define=GOOGLE_SIGN_IN_SERVER_CLIENT_ID=<your-web-client-id>
```

**Verify build:**
- [ ] APK created at `build/app/outputs/flutter-apk/app-release.apk`
- [ ] Size reasonable (~55-65MB)
- [ ] Test on real device before uploading

### 5. Test Signed APK on Device
```bash
# Install on device
adb install build/app/outputs/flutter-apk/app-release.apk

# Or transfer via USB cable and install from Files app
```

**Verify on device:**
- [ ] App launches from Play Store icon (not just "Run")
- [ ] Google Sign-In works without errors
- [ ] Game is playable end-to-end
- [ ] No crashes in logs: `adb logcat | grep -i crash`

---

## Play Store Setup

### 1. Create Developer Account
- [ ] Go to https://play.google.com/console
- [ ] Sign in with Google account (use project account)
- [ ] Accept Developer Agreement
- [ ] Pay $25 registration fee

### 2. Create New App Listing
- [ ] Click "Create app"
- [ ] App name: **Recycle Rush**
- [ ] Language: English
- [ ] App type: Game
- [ ] Free/Paid: Free
- [ ] Category: Casual
- [ ] Content rating: Everyone (ESRB)
- [ ] Target audience: Unrated (casual games)

### 3. App Listing Details

**On the Overview page:**
- [ ] Short description (80 chars max):
  > "Sort waste into 4 bins in this addictive reflex game. Earn VRcoins!"

- [ ] Full description (4000 chars max):
  ```
  🌍 WELCOME TO RECYCLE RUSH 🌍
  
  Put your reflexes to the test in Recycle Rush, an exciting waste-sorting 
  game that's both fun AND educational!
  
  🎮 GAMEPLAY:
  • Sort falling waste items into 4 colored bins (Paper, Organic, Plastic, Metal)
  • React quickly as items fall faster in higher waves
  • Build combos for bonus points
  • Try to beat your personal best!
  
  💰 EARN & COLLECT:
  • Earn VRcoins with every successful sort
  • Purchase power-ups and cosmetics
  • Climb the leaderboards
  
  🏆 FEATURES:
  • Beautiful, colorful graphics
  • Smooth gameplay optimized for all devices
  • Global leaderboards
  • Progressive difficulty (casual to hardcore)
  • No ads — play uninterrupted
  
  Perfect for quick 5-minute sessions or extended gameplay. Download now 
  and see how high you can score!
  ```

---

## Screenshots & Media

### Screenshots (Required)
- **Dimensions**: 1440×2560 pixels (portrait)
- **Quantity**: 2-8 screenshots (3-5 recommended)
- **Format**: PNG or JPG

**Suggested screenshots:**
1. Main menu (with "PLAY" button visible)
2. Early game (easy waste items, low score)
3. Mid-game (multiple items falling, higher score)
4. Late game (chaotic, high-speed items)
5. Game over screen (final score, leaderboard)

**Capture on real device or emulator:**
```bash
# Take screenshot from emulator
adb shell screencap -p /sdcard/screenshot.png
adb pull /sdcard/screenshot.png
```

Then crop/edit in image editor to match 1440×2560.

### Preview Video (Optional but Recommended)
- **Duration**: 30 seconds max
- **Format**: MP4
- **Resolution**: 1440×2560 or higher

Shows:
- 5 seconds: Title screen
- 10 seconds: Gameplay footage
- 10 seconds: High-action gameplay
- 5 seconds: Final score + leaderboard

---

## Store Listing Form

### Content Rating
- Go to "Content rating"
- Fill out questionnaire (mostly "No")
- Rating returned: **Everyone** (typical for casual games)

### Monetization
- [ ] App type: Free
- [ ] Ads: No (unless adding later)
- [ ] In-app purchases: Yes (enable if VRcoin purchases planned)
  - Set up in-app products in "Monetization" → "Products"

### Pricing & Distribution
- [ ] Countries: Select target markets (default: worldwide)
- [ ] Price: Free
- [ ] Minimum API level: 21 (Android 5.0)

### Target Audience
- [ ] Kids? No
- [ ] Designed for families? No
- [ ] Installs from external sources? No (you choose)

---

## Final Submission

### Pre-Launch Checklist
- [ ] App name correct
- [ ] Icon uploaded (512×512 PNG, no rounded corners)
- [ ] Feature graphic uploaded (1024×500 PNG)
- [ ] Minimum 2 screenshots uploaded
- [ ] Full description written
- [ ] Privacy policy URL provided
  - Create and host a privacy policy for your app
  - Example: Use Google Sites for free hosting
  - Link: https://yourprivacypolicy.com
- [ ] Content rating submitted
- [ ] APK signed and tested on real device

### Submit for Review
1. Click "Save and continue" through all sections
2. On "Review" page, click "Submit app for review"
3. Accept Play Store policies (yes to all)
4. **Submit for Review**

### Wait for Approval
- **Timeline**: 1 hour to 1 week (usually 24-48 hours)
- **Status**: Check "Release" → "Production" in Play Console
- **Notifications**: Email updates on approval/rejection

### If Rejected
- Check rejection reason in Play Console message
- Common issues:
  - Misleading description
  - Non-functional gameplay
  - Missing privacy policy
  - Insufficient content for rating
- Fix issues and re-submit (no additional fee)

---

## Post-Launch

### Monitor & Maintain
- [ ] Check Firebase Console daily for the first week
  - Watch for crashes
  - Monitor error logs
- [ ] Monitor Play Console for reviews/ratings
- [ ] Respond to user reviews (positive & critical)
- [ ] Track daily active users (DAU) in Firebase Analytics

### Updates & Iterations
- For bug fixes: increment patch version (1.0.1+2)
- For new features: increment minor version (1.1.0+3)
- Rebuild APK with new version
- Upload to Play Console as new release
- Review process typically faster for updates

### Plan Next Features
- [ ] Leaderboards integration
- [ ] More waste categories
- [ ] Seasonal themes
- [ ] Multiplayer mode
- [ ] Sound customization

---

## Resources

- **Google Play Console**: https://play.google.com/console
- **Google Play Policy**: https://play.google.com/about/privacy-security/
- **Firebase Console**: https://console.firebase.google.com
- **Flutter Docs**: https://flutter.dev/docs
- **Flame Docs**: https://flame.blue

---

**Estimated Time to Completion:**
- Preparation: 4-8 hours
- Play Store setup: 1-2 hours
- Submission to approval: 24-48 hours
- **Total: 2-3 days from start to live app**

---

Last Updated: April 25, 2026
