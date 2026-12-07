#!/usr/bin/env bash
# Restauration NON destructive : refuse d'écraser une instance existante.
# Usage : scripts/restore.sh backups/<horodatage> --je-confirme
source "$(dirname "$0")/common.sh"
SRC="${1:?dossier de sauvegarde}"
[[ "${2:-}" == "--je-confirme" ]] || { echo "Ajoutez --je-confirme (intervention humaine requise)."; exit 1; }
(cd "$SRC" && sha256sum -c SHA256SUMS) || { echo "Sauvegarde corrompue."; exit 1; }
if [[ -e "$INFRA/data/homeserver.yaml" ]]; then
  echo "Une instance existe déjà ($INFRA/data). Restauration refusée :"
  echo "déplacez ou archivez vous-même l'instance actuelle avant de restaurer."
  exit 1
fi
tar -C "$INFRA" -xzf "$SRC/synapse-data.tgz"
compose up -d postgres
for _ in $(seq 1 30); do compose exec -T postgres pg_isready -U synapse >/dev/null 2>&1 && break; sleep 2; done
compose exec -T postgres pg_restore -U synapse -d synapse --no-owner < "$SRC/synapse.pgdump"
compose up -d
echo "Restauration terminée."
