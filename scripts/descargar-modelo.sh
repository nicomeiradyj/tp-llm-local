#!/usr/bin/env bash
# Descarga un modelo en el Ollama que corre en Docker (perfil ollama-docker).
# Si usás Ollama en Windows, en PowerShell:  ollama pull qwen3.5:2b
# Uso: ./scripts/descargar-modelo.sh [modelo]   (por defecto qwen3.5:2b)
set -euo pipefail
cd "$(dirname "$0")/.."
MODELO="${1:-qwen3.5:2b}"
docker compose --profile ollama-docker exec ollama ollama pull "$MODELO"
docker compose --profile ollama-docker exec ollama ollama list
