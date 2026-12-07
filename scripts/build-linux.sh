#!/usr/bin/env bash
# Compile le client Linux (release) et ajoute libmpv si disponible.
source "$(dirname "$0")/common.sh"
(cd "$CLIENT" && "$FLUTTER" build linux --release "$@")
B="$CLIENT/build/linux/x64/release/bundle"
MPV="$SYSROOT/runtime/usr/lib/x86_64-linux-gnu/libmpv.so.2.5.0"
[[ -f "$MPV" && ! -e /usr/lib/x86_64-linux-gnu/libmpv.so.2 ]] && cp "$MPV" "$B/lib/libmpv.so.2"
cat > "$B/safelink.sh" <<'SH'
#!/bin/sh
D="$(cd "$(dirname "$0")" && pwd)"
LD_LIBRARY_PATH="$D/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" exec "$D/safelink" "$@"
SH
chmod +x "$B/safelink.sh"
echo "Binaire : $B/safelink.sh"
