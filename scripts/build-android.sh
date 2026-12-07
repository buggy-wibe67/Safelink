#!/usr/bin/env bash
# Compile un APK Android (debug par défaut ; release exige une clé de signature).
source "$(dirname "$0")/common.sh"
MODE="${1:---debug}"
(cd "$CLIENT" && "$FLUTTER" build apk "$MODE")
ls -la "$CLIENT/build/app/outputs/flutter-apk/"
