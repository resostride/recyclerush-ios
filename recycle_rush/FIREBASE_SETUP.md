# Firebase + Google OAuth2 Setup Guide (From Scratch)

This guide migrates the app to direct in-app Google sign-in using Firebase.

## 1) Create Firebase Project

1. Open Firebase Console.
2. Click Add project.
3. Name it `Recycle Rush` (or your preferred name).
4. Enable Google Analytics (optional).

## 2) Register Android App

1. In Firebase project, click Add app > Android.
2. Android package name must be exactly:
   `com.vrcoin.recycle_rush`
3. App nickname: `Recycle Rush Android` (optional).
4. Click Register app.

## 3) Add SHA Certificates

Add both debug and Play signing fingerprints.

### Debug SHA-1 / SHA-256

Run in terminal:

```powershell
keytool -list -v -alias androiddebugkey -keystore "$env:USERPROFILE\.android\debug.keystore" -storepass android -keypass android
```

Copy SHA1 and SHA-256 values into Firebase Android app settings.

### Play Store SHA-1 / SHA-256

1. Open Play Console > your app.
2. Go to App integrity.
3. Copy App signing certificate SHA-1 and SHA-256.
4. Add those to Firebase Android app settings too.

## 4) Download and Place google-services.json

1. In Firebase Android app settings, click Download `google-services.json`.
2. Put it in:
   `android/app/google-services.json`

This file is required by the build scripts.

## 5) Enable Google Sign-In in Firebase Auth

1. Firebase Console > Authentication > Sign-in method.
2. Enable Google provider.
3. Set Project support email.
4. Save.

## 6) Configure OAuth Consent (Google Cloud)

1. Open Google Cloud Console for the same Firebase project.
2. Go to APIs & Services > OAuth consent screen.
3. Fill app name, support email, developer email.
4. Add scopes: `email`, `profile`, `openid`.
5. If Testing mode, add your Google account as a test user.

## 7) Get Google Sign-In Server Client ID (Android Required)

Android requires a `serverClientId` (web OAuth client ID) to initialize Google Sign-In. This is different from the Android client ID.

### Step 1: Locate Your Web OAuth Client ID

1. Open Google Cloud Console for your Firebase project.
2. Go to APIs & Services > Credentials.
3. Look for a credential of type **OAuth 2.0 Client ID** with Application type **Web application**.
4. Copy the **Client ID** (ends in `.apps.googleusercontent.com`).

Example: `873871753378-bfi9o04343pplbf40t33hanufo3d24lu.apps.googleusercontent.com`

### Step 2: Build Scripts Read It Automatically

No manual update is needed in scripts.

- `build_dev.ps1`
- `build_dev.sh`
- `build_release.sh`

These scripts read the first `oauth_client.client_id` directly from
`android/app/google-services.json` and pass it as:

`--dart-define=GOOGLE_SIGN_IN_SERVER_CLIENT_ID=<id>`

If this value is missing, re-download `google-services.json` from Firebase after enabling Google Sign-In.

### Step 3: Verify in AuthService

The app automatically passes this ID when calling `flutter run`:

```bash
flutter run --dart-define=GOOGLE_SIGN_IN_SERVER_CLIENT_ID=<id>
```

[AuthService](lib/services/auth_service.dart) reads this via `String.fromEnvironment()` and uses it to initialize GoogleSignIn.

## 8) Android Build Setup (already done in code)

The project already includes required plugin setup:

- `android/settings.gradle.kts` has `com.google.gms.google-services`
- `android/app/build.gradle.kts` applies `com.google.gms.google-services`

## 9) Install Dependencies

Run from `recycle_rush/`:

```powershell
flutter pub get
```

## 10) Run the App

Use PowerShell helper:

```powershell
.\build_dev.ps1
```

The helper checks `android/app/google-services.json`, extracts the OAuth client ID, and launches app.

## 11) Verify Login Flow

1. On first launch, the app shows mandatory Google sign-in screen.
2. Tap Sign in with Google.
3. You should see native Google account chooser.
4. On success, app navigates to main menu.
5. Future launches skip first-login gate (unless app data is cleared).

## 11) Backend Data Model (Firestore Recommended)

Suggested collections used by current Firebase service fallback logic:

- `profiles/{uid}`
  - `vrcoin_balance` (number)
  - `display_name` (string)
  - `games_played` (number)
  - `lifetime_total_score` (number)
  - `lifetime_total_items_sorted` (number)
  - `lifetime_total_coins_earned` (number)
  - `lifetime_best_combo` (number)
  - `leaderboard_best_score_recycle_rush` (number)
  - `leaderboard_best_score_recycle_rush_timed` (number)
  - `last_game_type` (string)
  - `last_score` (number)
  - `last_accuracy` (number)
  - `is_premium` (bool)
  - `premium_expires_at` (string timestamp)
- `shop_items/{docId}`
  - `id`, `name`, `description`, `price`, `effect_type`, `effect_value`, `is_active`
- `user_inventory/{uid}/items/{itemDocId}`
  - `item_id`, `user_id`, `quantity`, timestamps
- `user_subscriptions/{uid}/entries/{entryId}`
  - `plan_id`, `status`, `store_source`, `expires_at`, `auto_renew`
- `subscription_plans/{docId}`
  - `id`, `name`, `description`, `price_usd`, `duration`, `is_active`, store product IDs
- `leaderboards/{mode}/entries/{uid}`
  - `uid`, `display_name`, `best_score`, `game_type`, timestamps
  - `mode` is one of: `classic`, `timed`

## 12) Cloud Functions (Production)

For production parity, create callable functions:

- `submitGameResult`
- `purchaseItem`
- `getSubscriptionStatus`
- `verifySubscriptionPurchase`
- `createRazorpayOrder`
- `manageSubscriptionLink`

Current app includes client fallbacks, but production should enforce server validation.

## 13) Firestore Security Rules (Minimum)

Use rules that restrict user data by UID. Example baseline:

```rules
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /profiles/{uid} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }

    match /user_inventory/{uid}/items/{itemId} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }

    match /user_subscriptions/{uid}/entries/{entryId} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }

    match /shop_items/{itemId} {
      allow read: if true;
      allow write: if false;
    }

    match /subscription_plans/{planId} {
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

## 14) Troubleshooting

### "google-services.json not found"

Place the file at `android/app/google-services.json`.

### Google Sign-In error: "serverClientId must be provided on Android"

The build scripts automatically pass the web OAuth client ID. If you see this error:

1. Verify `android/app/google-services.json` contains `oauth_client -> client_id`.
2. Run `flutter clean` and rebuild.
3. Check console output during build — it should show `--dart-define=GOOGLE_SIGN_IN_SERVER_CLIENT_ID=...`.

If client ID is missing, re-download `google-services.json` from Firebase.

Then rebuild:
```powershell
flutter clean
flutter pub get
.\build_dev.ps1
```

### Google chooser opens then fails

- Confirm Google provider enabled in Firebase Auth.
- Confirm SHA certificates are added in Firebase Android app settings.
- Confirm test user is added on OAuth consent screen (if Testing mode).

### Build succeeds but login silently fails

- Check `flutter logs` for Firebase Auth exceptions.
- Verify package name exactly matches `com.vrcoin.recycle_rush`.

## 15) Cleanup Notes

- Legacy backend package/config has been removed from app runtime path.
- Keep backend secrets out of client files.
- Never store payment secret keys in app-side env files.
