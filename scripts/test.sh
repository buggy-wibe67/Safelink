#!/usr/bin/env bash
# Exécute tous les tests (paquets, client, E2EE réel si Docker disponible).
source "$(dirname "$0")/common.sh"
FAIL=0
(cd "$ROOT/packages/guardian_ia" && "$DART" test) || FAIL=1
(cd "$ROOT/packages/safelink_family" && "$DART" test) || FAIL=1
(cd "$CLIENT" && "$FLUTTER" test) || FAIL=1
if command -v docker >/dev/null && [[ "${SKIP_E2EE:-0}" != 1 ]]; then
  FLUTTER="$FLUTTER" "$ROOT/tools/e2ee/run_e2ee_check.sh" || FAIL=1
fi
exit $FAIL
