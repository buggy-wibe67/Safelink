#!/usr/bin/env bash
# Compile un APK Android (debug par défaut ; release exige une clé de signature).
source "$(dirname "$0")/common.sh"
MODE="${1:---debug}"
# Forcer le rustc de rustup : le rustc système (/usr/bin) n'a pas les
# bibliothèques Android et cargo peut le choisir dans l'environnement Gradle.
export PATH="$HOME/.cargo/bin:$PATH"
export RUSTC="$(rustup which rustc)"
for t in aarch64-linux-android armv7-linux-androideabi x86_64-linux-android; do
  rustup target list --installed | grep -q "^$t$" || rustup target add "$t"
done
(cd "$CLIENT" && "$FLUTTER" build apk "$MODE")
ls -la "$CLIENT/build/app/outputs/flutter-apk/"
