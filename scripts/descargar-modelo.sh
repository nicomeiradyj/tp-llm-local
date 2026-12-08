#!/usr/bin/env bash

set -euo pipefail
cd "$(dirname "$0")/.."
MODELO="${1:-qwen3.5:2b}"
docker compose --profile ollama-docker exec ollama ollama pull "$MODELO"
docker compose --profile ollama-docker exec ollama ollama list
