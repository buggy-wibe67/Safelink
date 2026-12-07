#!/usr/bin/env bash
# Sauvegarde : dump PostgreSQL + configuration et clé de signature.
# Le dossier backups/ contient des SECRETS (clé de signature) : il est
# ignoré par Git et créé avec des droits restreints.
source "$(dirname "$0")/common.sh"
DEST="$ROOT/backups/$(date -u +%Y%m%dT%H%M%SZ)"
umask 077; mkdir -p "$DEST"
compose exec -T postgres pg_dump -U synapse -Fc synapse > "$DEST/synapse.pgdump"
tar -C "$INFRA" -czf "$DEST/synapse-data.tgz" --exclude='data/media_store' data secrets
(cd "$DEST" && sha256sum * > SHA256SUMS)
echo "Sauvegarde : $DEST"
