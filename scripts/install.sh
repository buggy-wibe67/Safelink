#!/usr/bin/env bash
# Prépare l'instance (une seule fois). Usage : scripts/install.sh [nom_serveur]
source "$(dirname "$0")/common.sh"
NAME="${1:-safelink.localhost}"
if [[ -f "$INFRA/data/homeserver.yaml" ]]; then
  echo "Déjà installé ($INFRA/data). Rien n'est modifié."; exit 0
fi
"$INFRA/init.sh" "$NAME"
echo "Installé. Démarrer : scripts/start.sh"
