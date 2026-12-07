#!/usr/bin/env bash
# Crée les comptes FICTIFS de démonstration sur l'instance locale.
# Les mots de passe générés sont écrits dans demo/demo-accounts.local.txt
# (ignoré par Git, droits 600). Aucune donnée réelle.
source "$(dirname "$0")/common.sh"
OUT="$ROOT/demo/demo-accounts.local.txt"
umask 077; mkdir -p "$ROOT/demo"
[[ -f "$OUT" ]] && { echo "Comptes déjà créés : $OUT"; exit 0; }
for spec in "lea:non" "tom:non" "parent:non" "tante:non" "admin:oui"; do
  u="${spec%%:*}"; a="${spec##*:}"
  p="Demo-$(openssl rand -hex 10)"
  flag=$([[ $a == oui ]] && echo --admin || echo --no-admin)
  compose exec -T synapse register_new_matrix_user -c /data/homeserver.yaml -u "$u" -p "$p" $flag http://localhost:8008 >/dev/null
  echo "@$u:$(grep -m1 '^server_name' "$INFRA/data/homeserver.yaml" | cut -d'"' -f2)  $p" >> "$OUT"
done
echo "Comptes fictifs créés (mots de passe dans $OUT)."
