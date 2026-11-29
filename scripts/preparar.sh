#!/usr/bin/env bash
# Crea el .env con secretos aleatorios y las carpetas que usa LibreChat.
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ -f .env ]]; then
  echo ".env ya existe, no lo toco."
else
  cp .env.example .env
  sed -i \
    -e "s/^UID=.*/UID=$(id -u)/" \
    -e "s/^GID=.*/GID=$(id -g)/" \
    -e "s/^CREDS_KEY=.*/CREDS_KEY=$(openssl rand -hex 32)/" \
    -e "s/^CREDS_IV=.*/CREDS_IV=$(openssl rand -hex 16)/" \
    -e "s/^JWT_SECRET=.*/JWT_SECRET=$(openssl rand -hex 32)/" \
    -e "s/^JWT_REFRESH_SECRET=.*/JWT_REFRESH_SECRET=$(openssl rand -hex 32)/" \
    .env
  echo ".env creado con secretos nuevos."
fi

# Si estas carpetas las crea Docker, quedan de root y LibreChat no puede escribir
mkdir -p images uploads logs
echo "Carpetas images/ uploads/ logs/ listas."
