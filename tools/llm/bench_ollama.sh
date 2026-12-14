#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Mesure des LLM servis par une instance Ollama LOCALE (127.0.0.1) sur le
# corpus SYNTHÉTIQUE de Guardian, via l'adaptateur OllamaEngine.
# Aucun téléchargement : les modèles doivent déjà être présents (`ollama list`).
# Usage :
#   tools/llm/bench_ollama.sh [limite_scénarios] [modèle ...]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OLLAMA_URL="${OLLAMA_URL:-http://127.0.0.1:11434}"
case "$OLLAMA_URL" in
  http://127.0.0.1:*|http://localhost:*|http://\[::1\]:*) ;;
  *) echo "Refus : $OLLAMA_URL n'est pas une adresse locale." >&2; exit 2 ;;
esac
LIMIT="${1:-100}"; shift || true
LIST=("$@"); [[ ${#LIST[@]} -gt 0 ]] || LIST=(qwen3:4b qwen3:1.7b qwen3:0.6b)
DART="${DART:-$HOME/dev/flutter-3.47.9/bin/dart}"
OUT="$ROOT/docs/reports/llm/ollama"; mkdir -p "$OUT"

runner_rss() {  # RSS (Mo) du processus « ollama runner » courant
  local p; p=$(pgrep -f 'ollama runner' | head -1 || true)
  [[ -n "$p" ]] && ps -o rss= -p "$p" | awk '{print int($1/1024)}' || echo 0
}

for m in "${LIST[@]}"; do
  name="${m//[:\/]/_}"
  echo "== $m"
  curl -sf "$OLLAMA_URL/api/tags" | grep -q "\"name\":\"$m\"" \
    || { echo "modèle $m absent : ignoré (pas de téléchargement)"; continue; }
  # Décharge tout modèle résident pour mesurer un chargement à froid.
  for r in $(curl -sf "$OLLAMA_URL/api/ps" | grep -o '"name":"[^"]*"' | cut -d'"' -f4); do
    curl -sf "$OLLAMA_URL/api/generate" -d "{\"model\":\"$r\",\"keep_alive\":0}" >/dev/null || true
  done
  sleep 2
  t=$(date +%s.%N)
  curl -sf "$OLLAMA_URL/api/generate" -d "{\"model\":\"$m\",\"keep_alive\":\"30m\"}" >/dev/null
  load=$(echo "$(date +%s.%N) - $t" | bc)
  ps_json=$(curl -sf "$OLLAMA_URL/api/ps")
  vram=$(echo "$ps_json" | grep -o '"size_vram":[0-9]*' | head -1 | cut -d: -f2)
  total=$(echo "$ps_json" | grep -o '"size":[0-9]*' | head -1 | cut -d: -f2)
  rss_idle=$(runner_rss)
  ( peak=0; while :; do r=$(runner_rss); [[ ${r:-0} -gt $peak ]] && peak=$r && echo $peak > "$OUT/$name.peak"; sleep 1; done ) &
  sampler=$!
  t0=$(date +%s)
  (cd "$ROOT/packages/guardian_ia" && "$DART" run bin/benchmark_suite.dart --split test \
      --ollama "$OLLAMA_URL" --model "$m" --llm-limit "$LIMIT" --out "$OUT/$name") \
      > "$OUT/$name.bench.log" 2>&1 || true
  t1=$(date +%s)
  kill $sampler 2>/dev/null || true; wait $sampler 2>/dev/null || true
  echo "$m mémoire_ollama=$((${total:-0}/1048576))Mo dont_VRAM=$((${vram:-0}/1048576))Mo chargement=${load}s RSS_runner_repos=${rss_idle}Mo RSS_runner_pic=$(cat "$OUT/$name.peak" 2>/dev/null || echo ?)Mo durée_bench=$((t1-t0))s" | tee -a "$OUT/summary.txt"
done
