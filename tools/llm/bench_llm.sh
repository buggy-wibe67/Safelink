#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Mesure des LLM locaux (llama.cpp) sur le corpus SYNTHÉTIQUE de Guardian.
# Le serveur n'écoute que sur 127.0.0.1. Usage :
#   tools/llm/bench_llm.sh [limite_scénarios] [modèle.gguf ...]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
LLAMA="${LLAMA:-$HOME/dev/llama.cpp-b13041/llama-b13041}"
MODELS="${MODELS:-$HOME/dev/llm-models}"
LIMIT="${1:-100}"; shift || true
LIST=("$@"); [[ ${#LIST[@]} -gt 0 ]] || LIST=(qwen2.5-0.5b-instruct-q4_k_m.gguf qwen2.5-1.5b-instruct-q4_k_m.gguf Qwen3-1.7B-Q8_0.gguf Qwen3-4B-Q4_K_M.gguf)
DART="${DART:-$HOME/dev/flutter-3.47.9/bin/dart}"
OUT="$ROOT/docs/reports/llm"; mkdir -p "$OUT"
for m in "${LIST[@]}"; do
  name="${m%.gguf}"
  echo "== $name"
  start=$(date +%s.%N)
  LD_LIBRARY_PATH="$LLAMA" "$LLAMA/llama-server" -m "$MODELS/$m" --host 127.0.0.1 --port 8089 \
     -c 2048 -t "$(nproc)" --jinja --no-webui > "$OUT/$name.server.log" 2>&1 &
  pid=$!
  until curl -sf http://127.0.0.1:8089/health >/dev/null; do
    kill -0 $pid 2>/dev/null || { echo "serveur arrêté (voir log)"; break; }; sleep 1; done
  load=$(echo "$(date +%s.%N) - $start" | bc)
  rss_idle=$(ps -o rss= -p $pid | awk '{print int($1/1024)}')
  # Échantillonnage du RSS pendant le benchmark.
  ( peak=0; while kill -0 $pid 2>/dev/null; do r=$(ps -o rss= -p $pid | awk '{print int($1/1024)}'); [[ ${r:-0} -gt $peak ]] && peak=$r && echo $peak > "$OUT/$name.peak"; sleep 1; done ) &
  sampler=$!
  t0=$(date +%s)
  (cd "$ROOT/packages/guardian_ia" && "$DART" run bin/benchmark_suite.dart --split test \
      --openai http://127.0.0.1:8089 --model "$name" --llm-limit "$LIMIT" --out "$OUT/$name") \
      > "$OUT/$name.bench.log" 2>&1 || true
  t1=$(date +%s)
  kill $pid 2>/dev/null || true; wait $pid 2>/dev/null || true; kill $sampler 2>/dev/null || true
  echo "$name taille=$(du -m "$MODELS/$m" | cut -f1)Mo chargement=${load}s RSS_repos=${rss_idle}Mo RSS_pic=$(cat "$OUT/$name.peak" 2>/dev/null || echo ?)Mo durée_bench=$((t1-t0))s" | tee -a "$OUT/summary.txt"
done
