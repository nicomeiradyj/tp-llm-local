#!/usr/bin/env bash
# Prueba el modelo directo contra Ollama (sin pasar por LibreChat) y mide el tiempo.
# Usa OLLAMA_URL del .env (Ollama en Windows o en Docker).
# Uso: ./scripts/probar-modelo.sh [modelo]
set -euo pipefail
cd "$(dirname "$0")/.."
URL=$(grep -E '^OLLAMA_URL=' .env | cut -d= -f2-)
# Desde la VM, el nombre "ollama" solo existe dentro de Docker: usar localhost
URL="${URL/\/\/ollama:/\/\/127.0.0.1:}"
MODELO="${1:-qwen3.5:2b}"
echo "Probando $MODELO en $URL ..."
curl -s -m 300 "${URL%/}/chat/completions" \
  -H 'Content-Type: application/json' \
  -d "{\"model\":\"$MODELO\",\"reasoning_effort\":\"none\",\"messages\":[{\"role\":\"user\",\"content\":\"Decí hola en una oración.\"}]}" \
  -w '\n%{time_total}' \
  | python3 -c '
import sys, json
cuerpo, tiempo = sys.stdin.read().rsplit("\n", 1)
d = json.loads(cuerpo)
print("Respuesta:", d["choices"][0]["message"]["content"])
print("Tiempo: %.1f s | tokens generados: %d" % (float(tiempo), d["usage"]["completion_tokens"]))'
