#!/usr/bin/env bash
# Compile la version Web (nécessite les fichiers vodozemac Web, voir client/scripts/prepare-web.sh).
source "$(dirname "$0")/common.sh"
(cd "$CLIENT" && "$FLUTTER" build web --release "$@")
echo "Sortie : $CLIENT/build/web"
