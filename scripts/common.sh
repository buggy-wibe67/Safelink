#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Variables communes aux scripts SafeLink.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INFRA="$ROOT/infra/synapse"
FLUTTER="${FLUTTER:-$HOME/dev/flutter-3.47.9/bin/flutter}"
[[ -x "$FLUTTER" ]] || FLUTTER="$(command -v flutter || true)"
DART="$(dirname "$FLUTTER")/dart"
# Chaîne de compilation locale (voir MOBILE_SUPPORT.md) si présente.
[[ -d "$HOME/dev/safelink-toolchain/bin" ]] && export PATH="$HOME/dev/safelink-toolchain/bin:$PATH"
SYSROOT="$HOME/dev/safelink-sysroot"
if [[ -d "$SYSROOT" ]]; then
  export PKG_CONFIG_PATH="$SYSROOT/usr/lib/x86_64-linux-gnu/pkgconfig:$SYSROOT/usr/share/pkgconfig:/usr/lib/x86_64-linux-gnu/pkgconfig:/usr/share/pkgconfig"
fi
# Chemin ASCII (contourne un bogue des outils Flutter avec « Vidéos »).
CLIENT="$ROOT/client"
[[ -d "$HOME/dev/safelink-src/client" ]] && CLIENT="$HOME/dev/safelink-src/client"
compose() { (cd "$INFRA" && docker compose ${SAFELINK_PROFILES:+--profile $SAFELINK_PROFILES} "$@"); }
