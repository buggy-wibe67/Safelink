#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: 2026 SafeLink contributors
#
# Vérification de bout en bout contre un Synapse privé ÉPHÉMÈRE (comptes
# fictifs) :
#   1. démarre infra/synapse dans un projet Docker isolé (port 18008) ;
#   2. crée trois comptes fictifs (alice, bob, carol) ;
#   3. lance client/test/safelink_e2ee_test.dart (SDK Matrix + vodozemac) ;
#   4. inspecte la base PostgreSQL du serveur : aucun message en clair ;
#   5. vérifie que la fédération est fermée ;
#   6. détruit l'environnement.
#
# Prérequis : docker, Flutter (FLUTTER=...), bibliothèque vodozemac compilée
# (client/test/rust, voir client/scripts/prepare_vodozemac.sh).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
FLUTTER="${FLUTTER:-flutter}"
WORK="$(mktemp -d)"
PROJECT=safelink-e2ee
PORT=18008
MARKER="SAFELINK-CLEAR-$(openssl rand -hex 6)"
PASSWORD="Test-$(openssl rand -hex 12)"   # mot de passe éphémère, jamais stocké
trap 'cd "$WORK" && docker compose -p $PROJECT down -v >/dev/null 2>&1; docker run --rm -v "$WORK:/w" alpine:3 rm -rf /w/data /w/secrets >/dev/null 2>&1; rm -rf "$WORK"' EXIT

cp -r "$ROOT/infra/synapse/." "$WORK/"
cd "$WORK"
export SAFELINK_PORT=$PORT
./init.sh safelink.localhost >/dev/null
# Environnement de TEST uniquement : limites de débit assouplies (nombreuses
# connexions et messages en quelques secondes). Ne pas utiliser en production.
docker run --rm -i -v "$WORK/data:/data" --entrypoint sh alpine:3 -c 'cat >> /data/homeserver.yaml' <<'YAML'

rc_message: {per_second: 1000, burst_count: 1000}
rc_login:
  address: {per_second: 1000, burst_count: 1000}
  account: {per_second: 1000, burst_count: 1000}
  failed_attempts: {per_second: 1000, burst_count: 1000}
rc_key_requests: {per_second: 1000, burst_count: 1000}
rc_joins:
  local: {per_second: 1000, burst_count: 1000}
rc_invites:
  per_room: {per_second: 1000, burst_count: 1000}
  per_user: {per_second: 1000, burst_count: 1000}
YAML
docker compose -p $PROJECT up -d >/dev/null
for _ in $(seq 1 60); do curl -sf "http://127.0.0.1:$PORT/health" >/dev/null && break; sleep 2; done
for u in alice bob carol; do
  docker compose -p $PROJECT exec -T synapse register_new_matrix_user \
    -c /data/homeserver.yaml -u "$u" -p "$PASSWORD" --no-admin http://localhost:8008 >/dev/null
done
echo "Serveur prêt, comptes fictifs créés. Marqueur : $MARKER"

cd "$ROOT/client"
rm -f build/e2ee_results.txt
set +e
SAFELINK_E2EE_HS="http://127.0.0.1:$PORT" SAFELINK_E2EE_MARKER="$MARKER" \
  SAFELINK_E2EE_PASSWORD="$PASSWORD" "$FLUTTER" test test/safelink_e2ee_test.dart
TEST_STATUS=$?
set -e

cd "$WORK"
echo
echo "== Inspection de la base du serveur =="
DUMP="$(docker compose -p $PROJECT exec -T postgres pg_dump -U synapse synapse)"
CLEAR=$(grep -c "$MARKER" <<<"$DUMP" || true)
ALERTCLEAR=$(grep -c "Un contact pourrait chercher" <<<"$DUMP" || true)
echo "Résumé d'alerte en clair dans la base : $ALERTCLEAR"
ENCRYPTED=$(docker compose -p $PROJECT exec -T postgres psql -U synapse -tA -c \
  "select count(*) from events where type='m.room.encrypted'")
PLAIN=$(docker compose -p $PROJECT exec -T postgres psql -U synapse -tA -c \
  "select count(*) from events where type='m.room.message'")
echo "Événements m.room.encrypted : $ENCRYPTED"
echo "Événements m.room.message (en clair) : $PLAIN"
echo "Occurrences du marqueur en clair dans la base : $CLEAR"
FED=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/_matrix/federation/v1/version")
echo "API de fédération : HTTP $FED"

STATUS=0
[[ "$TEST_STATUS" == 0 ]] || { echo "ÉCHEC : tests client"; STATUS=1; }
RES="$ROOT/client/build/e2ee_results.txt"
for k in connexion dm groupe notifications guardian alerte_matrix sessions verification blocage deconnexion; do
  grep -q "^$k: OK" "$RES" 2>/dev/null || { echo "ÉCHEC : étape « $k » non validée"; STATUS=1; }
done
[[ "$ALERTCLEAR" == 0 ]] || { echo "ÉCHEC : alerte en clair sur le serveur"; STATUS=1; }
[[ "$CLEAR" == 0 ]] || { echo "ÉCHEC : texte en clair trouvé sur le serveur"; STATUS=1; }
[[ "$PLAIN" == 0 ]] || { echo "ÉCHEC : messages non chiffrés sur le serveur"; STATUS=1; }
[[ "$ENCRYPTED" -gt 0 ]] || { echo "ÉCHEC : aucun message chiffré"; STATUS=1; }
[[ "$FED" == 404 ]] || { echo "ÉCHEC : fédération exposée"; STATUS=1; }
[[ $STATUS == 0 ]] && echo "OK : chiffrement vérifié côté serveur"
exit $STATUS
