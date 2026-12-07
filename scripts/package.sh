#!/usr/bin/env bash
# Rassemble les binaires RÉELLEMENT produits dans dist/ avec empreintes.
source "$(dirname "$0")/common.sh"
V="$(grep -m1 '^## \[' "$ROOT/CHANGELOG.md" | sed 's/.*\[\(.*\)\].*/\1/')"
D="$ROOT/dist/safelink-$V"; mkdir -p "$D"
L="$CLIENT/build/linux/x64/release/bundle"
[[ -x "$L/safelink" ]] && tar -C "$L/.." -czf "$D/safelink-$V-linux-x64.tar.gz" bundle && echo "Linux : ok"
A="$CLIENT/build/app/outputs/flutter-apk/app-debug.apk"
[[ -f "$A" ]] && cp "$A" "$D/safelink-$V-android-debug.apk" && echo "Android : ok"
W="$CLIENT/build/web"
[[ -f "$W/index.html" ]] && tar -C "$W/.." -czf "$D/safelink-$V-web.tar.gz" web && echo "Web : ok"
(cd "$D" && sha256sum * > SHA256SUMS 2>/dev/null; cat SHA256SUMS)
echo "Livraison : $D"
