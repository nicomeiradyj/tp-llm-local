#!/usr/bin/env bash
# Prueba el modelo directo contra la API de Ollama (sin pasar por LibreChat).
set -euo pipefail
MODELO="${1:-qwen3.5:2b}"
curl -s http://127.0.0.1:11434/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d "{\"model\":\"$MODELO\",\"messages\":[{\"role\":\"user\",\"content\":\"Decí hola en una oración. /no_think\"}]}" \
  | python3 -c 'import sys,json; print(json.load(sys.stdin)["choices"][0]["message"]["content"])'
