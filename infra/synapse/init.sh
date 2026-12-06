#!/usr/bin/env bash
# Prépare data/ et secrets/ pour une instance SafeLink privée.
# Usage : ./init.sh matrix.exemple.fr
set -euo pipefail
cd "$(dirname "$0")"
SERVER_NAME="${1:?Usage: $0 <nom_de_serveur>}"
if [[ -f data/homeserver.yaml ]]; then
  echo "data/homeserver.yaml existe déjà : rien n'est écrasé." >&2; exit 1
fi
IMAGE="ghcr.io/element-hq/synapse:${SYNAPSE_VERSION:-v1.166.0}"
docker image inspect "$IMAGE" >/dev/null 2>&1 || docker pull "$IMAGE"
umask 077
mkdir -p data secrets
rnd() { openssl rand -hex 32; }
PG_PASSWORD="$(rnd)"
printf '%s' "$PG_PASSWORD" > secrets/pg_password
sed -e "s|__SERVER_NAME__|$SERVER_NAME|g" \
    -e "s|__REGISTRATION_SECRET__|$(rnd)|" \
    -e "s|__MACAROON_SECRET__|$(rnd)|" \
    -e "s|__FORM_SECRET__|$(rnd)|" \
    -e "s|__PG_PASSWORD__|$PG_PASSWORD|" \
    homeserver.yaml.tmpl > data/homeserver.yaml
cp log.config data/log.config
# Clé de signature du serveur, générée par l'outil officiel de l'image.
KEY="$(docker run --rm --entrypoint generate_signing_key "$IMAGE")"
[[ -n "$KEY" ]] || { echo "Échec de génération de la clé de signature" >&2; exit 1; }
printf '%s\n' "$KEY" > "data/$SERVER_NAME.signing.key"
# L'image Synapse tourne avec l'UID 991.
docker run --rm -v "$PWD/data:/data" --entrypoint chown "$IMAGE" -R 991:991 /data
echo "OK. Démarrer : docker compose up -d"
echo "Créer un compte : docker compose exec synapse register_new_matrix_user -c /data/homeserver.yaml http://localhost:8008"
