#!/bin/bash
# Release build helper script for Play Store
# Usage: ./build_release.sh
# Google Sign-In requires GOOGLE_SIGN_IN_SERVER_CLIENT_ID.
# This script reads it from android/app/google-services.json.

echo "📦 Recycle Rush Release Build"
echo "======================================"

# Validate Firebase config
if [ ! -f "android/app/google-services.json" ]; then
    echo "❌ Missing android/app/google-services.json"
    echo "Add your Firebase Android config file first"
    exit 1
fi

echo "✓ Configuration validated"
echo ""

# Google Sign-In server/web client ID from google-services.json (client_type 3)
SERVER_CLIENT_ID=$(sed -n '/"oauth_client"/,/"api_key"/p' android/app/google-services.json | grep -B1 '"client_type"[[:space:]]*:[[:space:]]*3' | grep '"client_id"' | head -n1 | sed -E 's/.*"client_id"\s*:\s*"([^"]+)".*/\1/')

if [ -z "$SERVER_CLIENT_ID" ]; then
    echo "❌ No oauth client_id found in android/app/google-services.json"
    echo "Re-download the file from Firebase after enabling Google Sign-In"
    exit 1
fi

# Build APK with dart-define
echo "Building APK..."
flutter build apk --release --dart-define=GOOGLE_SIGN_IN_SERVER_CLIENT_ID=$SERVER_CLIENT_ID

echo ""
echo "✓ Build complete!"
echo "APK location: build/app/outputs/flutter-apk/app-release.apk"
