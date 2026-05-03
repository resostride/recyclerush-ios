# Recycle Rush development run helper for PowerShell.
# Firebase config is loaded through android/app/google-services.json.
# Google Sign-In requires GOOGLE_SIGN_IN_SERVER_CLIENT_ID.
# This script reads it from android/app/google-services.json.

$ErrorActionPreference = 'Stop'

Write-Host 'Recycle Rush Development Run (PowerShell)' -ForegroundColor Green
Write-Host '=========================================='

$projectRoot = $PSScriptRoot

$googleServicesPath = Join-Path $projectRoot 'android\app\google-services.json'
if (-not (Test-Path $googleServicesPath)) {
    Write-Error 'android/app/google-services.json not found. Follow the Firebase setup guide first.'
}

# Google Sign-In server/web client ID from google-services.json
$googleServices = Get-Content $googleServicesPath -Raw | ConvertFrom-Json
$oauthClient = $googleServices.client[0].oauth_client | Where-Object { $_.client_type -eq 3 } | Select-Object -First 1
$serverClientId = $oauthClient.client_id

if ([string]::IsNullOrWhiteSpace($serverClientId)) {
    Write-Error 'No oauth client_id found in android/app/google-services.json. Re-download it from Firebase after enabling Google Sign-In.'
}

Set-Location $projectRoot

flutter run --dart-define=GOOGLE_SIGN_IN_SERVER_CLIENT_ID=$serverClientId
