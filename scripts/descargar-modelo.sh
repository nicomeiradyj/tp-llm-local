#!/usr/bin/env bash
# Descarga un modelo en el contenedor de Ollama.
# Uso: ./scripts/descargar-modelo.sh [modelo]   (por defecto qwen3.5:2b)
set -euo pipefail
cd "$(dirname "$0")/.."
MODELO="${1:-qwen3.5:2b}"
docker compose exec ollama ollama pull "$MODELO"
docker compose exec ollama ollama list
