#!/usr/bin/env bash
# Run the app in Chrome (Mac / Linux):  ./run.sh
cd "$(dirname "$0")"
flutter run -d chrome "$@"
