# J&J Messenger - connect this project to Firebase (Windows PowerShell).
#
# Before you run this, in https://console.firebase.google.com do:
#   1. Create the project. Name it WITHOUT special characters, e.g. "JJ Messenger"
#      (Firebase does not accept "&"). Its Project ID looks like jj-messenger-xxxxx.
#   2. Build > Authentication > Get started > Email/Password > Enable.
#   3. Build > Realtime Database > Create Database (Singapore, "locked mode").
#      Do this BEFORE running this script, so the database url is picked up.
#   4. (optional) Build > Storage > Get started, for photos / voice / files.
#
# Run:
#   powershell -ExecutionPolicy Bypass -File .\firebase_setup.ps1 -ProjectId jj-messenger-xxxxx
#   add -DeployStorage and/or -DeployFunctions if you enabled Storage / Blaze plan.
param(
  [Parameter(Mandatory = $true)][string]$ProjectId,
  [switch]$DeployStorage,
  [switch]$DeployFunctions
)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

# A Firebase Project ID: lowercase letters, numbers and hyphens only.
if ($ProjectId -notmatch '^[a-z0-9][a-z0-9-]{4,28}[a-z0-9]$') {
  Write-Host "Project ID '$ProjectId' is not valid." -ForegroundColor Red
  Write-Host "Use the Project ID shown in Firebase > Project settings (lowercase letters, numbers, hyphens; no spaces, no & or other symbols)."
  exit 1
}

foreach ($tool in 'flutter', 'dart', 'node', 'npm') {
  if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
    Write-Host "$tool was not found. Install it first (Flutter: https://flutter.dev, Node: https://nodejs.org)." -ForegroundColor Red
    exit 1
  }
}

# 1. Firebase CLI + FlutterFire CLI
if (-not (Get-Command firebase -ErrorAction SilentlyContinue)) {
  Write-Host '>> Installing Firebase CLI...'
  npm install -g firebase-tools
}
Write-Host '>> Installing FlutterFire CLI...'
dart pub global activate flutterfire_cli

# 2. Log in (opens the browser)
Write-Host '>> Log in with the Google account that owns the Firebase project...'
firebase login

# 3. Flutter packages
flutter pub get

# 4. Create lib/firebase_options.dart + android/app/google-services.json
Write-Host '>> Connecting the app to Firebase...'
dart pub global run flutterfire_cli:flutterfire configure `
  --project=$ProjectId `
  --platforms=android,web `
  --android-package-name=com.jj.messenger `
  --yes

# 5. Check the Google services Gradle plugin (flutterfire adds it in most cases)
$gradleFiles = Get-ChildItem 'android' -Recurse -Include 'build.gradle', 'build.gradle.kts', 'settings.gradle', 'settings.gradle.kts' -ErrorAction SilentlyContinue
$hasPlugin = $false
foreach ($g in $gradleFiles) {
  if (Select-String -Path $g.FullName -Pattern 'google-services' -Quiet) { $hasPlugin = $true }
}
if (-not $hasPlugin) {
  Write-Host ''
  Write-Host 'Add these 2 lines by hand (the Google services plugin was not found):' -ForegroundColor Yellow
  Write-Host '  android/settings.gradle.kts  -> inside plugins { }:'
  Write-Host '      id("com.google.gms.google-services") version "4.4.2" apply false'
  Write-Host '  android/app/build.gradle.kts -> inside plugins { }:'
  Write-Host '      id("com.google.gms.google-services")'
}

# 6. Deploy the database rules (and optionally storage + functions)
firebase use $ProjectId
Write-Host '>> Deploying database rules...'
firebase deploy --only database --project $ProjectId

if ($DeployStorage) {
  Write-Host '>> Deploying storage rules...'
  firebase deploy --only storage --project $ProjectId
}
if ($DeployFunctions) {
  Write-Host '>> Installing and deploying Cloud Functions (needs the Blaze plan)...'
  Push-Location functions
  npm install
  Pop-Location
  firebase deploy --only functions --project $ProjectId
}

Write-Host ''
Write-Host 'Done. Run the app:  flutter run   (or: flutter run -d chrome)' -ForegroundColor Green
