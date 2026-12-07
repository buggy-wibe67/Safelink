#!/usr/bin/env bash
# Démarre Synapse + PostgreSQL (+ proxy si SAFELINK_PROFILES=proxy).
source "$(dirname "$0")/common.sh"
[[ -f "$INFRA/data/homeserver.yaml" ]] || { echo "Lancer d'abord scripts/install.sh"; exit 1; }
compose up -d
for _ in $(seq 1 60); do curl -sf "http://127.0.0.1:${SAFELINK_PORT:-8008}/health" >/dev/null && break; sleep 2; done
"$(dirname "$0")/status.sh"
