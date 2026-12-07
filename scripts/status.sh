#!/usr/bin/env bash
# État technique agrégé : services, versions, santé, base, disque.
# N'affiche AUCUN contenu, identifiant d'utilisateur ou alerte.
source "$(dirname "$0")/common.sh"
PORT="${SAFELINK_PORT:-8008}"
echo "== Services"; compose ps --format 'table {{.Service}}\t{{.State}}\t{{.Health}}' 2>/dev/null || true
echo "== Santé"
printf "synapse /health : %s\n" "$(curl -s -m 5 "http://127.0.0.1:$PORT/health" || echo indisponible)"
printf "fédération (doit être 404) : %s\n" "$(curl -s -o /dev/null -w '%{http_code}' -m 5 "http://127.0.0.1:$PORT/_matrix/federation/v1/version")"
printf "version Synapse : %s\n" "$(curl -s -m 5 "http://127.0.0.1:$PORT/_synapse/admin/v1/server_version" | grep -o '"server_version":"[^"]*"' || echo 'non exposée')"
echo "== Base de données"
compose exec -T postgres pg_isready -U synapse 2>/dev/null || echo "PostgreSQL indisponible"
compose exec -T postgres psql -U synapse -tA -c "select 'événements chiffrés: '||count(*) from events where type='m.room.encrypted'" 2>/dev/null || true
compose exec -T postgres psql -U synapse -tA -c "select 'messages en clair: '||count(*) from events where type='m.room.message'" 2>/dev/null || true
echo "== Disque"; du -sh "$INFRA/data" 2>/dev/null || true
echo "== Modèles IA locaux"; ls "$HOME/dev/llm-models" 2>/dev/null | sed 's/^/  /' || echo "  aucun"
