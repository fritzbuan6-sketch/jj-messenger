#!/usr/bin/env bash
# J&J Messenger - connect this project to Firebase (Mac / Linux).
#
# Before you run this, in https://console.firebase.google.com:
#   1. Create the project with a name WITHOUT special characters (e.g. "JJ Messenger").
#   2. Build > Authentication > Get started > Email/Password > Enable.
#   3. Build > Realtime Database > Create Database (Singapore, "locked mode").
#   4. (optional) Build > Storage > Get started.
#
# Run:  ./firebase_setup.sh jj-messenger-xxxxx [--storage] [--functions]
set -e
cd "$(dirname "$0")"

PROJECT_ID="$1"
shift || true
if ! [[ "$PROJECT_ID" =~ ^[a-z0-9][a-z0-9-]{4,28}[a-z0-9]$ ]]; then
  echo "Usage: ./firebase_setup.sh <project-id> [--storage] [--functions]"
  echo "The Project ID has lowercase letters, numbers and hyphens only (no spaces, no & or other symbols)."
  exit 1
fi
DEPLOY_STORAGE=0; DEPLOY_FUNCTIONS=0
for a in "$@"; do
  [ "$a" = "--storage" ] && DEPLOY_STORAGE=1
  [ "$a" = "--functions" ] && DEPLOY_FUNCTIONS=1
done

for t in flutter dart node npm; do
  command -v "$t" >/dev/null 2>&1 || { echo "$t was not found. Install it first."; exit 1; }
done

command -v firebase >/dev/null 2>&1 || npm install -g firebase-tools
dart pub global activate flutterfire_cli
firebase login
flutter pub get

dart pub global run flutterfire_cli:flutterfire configure \
  --project="$PROJECT_ID" \
  --platforms=android,web \
  --android-package-name=com.jj.messenger \
  --yes

if ! grep -rqs "google-services" android --include=*.gradle --include=*.kts; then
  echo
  echo "Add these 2 lines by hand (the Google services plugin was not found):"
  echo '  android/settings.gradle.kts  -> inside plugins { }:  id("com.google.gms.google-services") version "4.4.2" apply false'
  echo '  android/app/build.gradle.kts -> inside plugins { }:  id("com.google.gms.google-services")'
fi

firebase use "$PROJECT_ID"
firebase deploy --only database --project "$PROJECT_ID"
[ "$DEPLOY_STORAGE" = 1 ] && firebase deploy --only storage --project "$PROJECT_ID"
if [ "$DEPLOY_FUNCTIONS" = 1 ]; then
  (cd functions && npm install)
  firebase deploy --only functions --project "$PROJECT_ID"
fi
echo
echo "Done. Run the app:  flutter run   (or: flutter run -d chrome)"
