#!/usr/bin/env bash
# Instala Docker y Docker Compose desde los repos de Ubuntu/Lubuntu.
# Uso: ./scripts/instalar-docker.sh   (pide la contraseña de sudo)
set -euo pipefail

sudo apt-get update
sudo apt-get install -y docker.io docker-compose-v2
sudo systemctl enable --now docker

# Permite usar docker sin sudo (hay que cerrar sesión y volver a entrar)
sudo usermod -aG docker "$USER"

echo
echo "Docker instalado: $(docker --version)"
echo "IMPORTANTE: cerrá sesión y volvé a entrar (o reiniciá la VM)"
echo "para poder usar 'docker' sin sudo."
