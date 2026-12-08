# TP Sistemas Operativos y Redes — Chat con LLM local

Chat web ([LibreChat](https://www.librechat.ai/)) conectado a un modelo de lenguaje
que corre en la propia máquina, con RAG ([rag-api](https://github.com/LibreChat-AI/rag-api)
+ pgvector) como segunda etapa.

## Arquitectura (fase 1)

```
 ┌──────────── VM Lubuntu (modo puente) ────────────┐        ┌──── Windows (host) ────┐
 │  Navegador ─HTTP :3080─▶ librechat (Node.js)     │        │                        │
 │                              │        │          │        │   Ollama :11434        │
 │                     chat-mongodb      └──────────┼─ LAN ─▶│   qwen3.5:2b (CPU)     │
 │              (usuarios, conversaciones)          │        │                        │
 └──────────────────────────────────────────────────┘        └────────────────────────┘
```

LibreChat y MongoDB corren en contenedores Docker dentro de la VM, sobre una red
interna que crea Docker Compose (se encuentran por nombre gracias al DNS de Docker).
Hacia afuera solo se publica el puerto 3080 (LibreChat).

Ollama corre **directo en Windows** porque dentro de la VM era demasiado lento
(ver [docs/ollama-windows.md](docs/ollama-windows.md)). LibreChat le habla por la
red local usando la URL de `OLLAMA_URL` en el `.env`. Como alternativa, Ollama
también puede correr en Docker dentro de la VM con el perfil `ollama-docker`.

## Etapas

| Fase | Qué se agrega | Estado |
|---|---|---|
| 1 | LibreChat + MongoDB + Ollama con `qwen3.5:2b` | en curso |
| 2 | rag-api + pgvector + embeddings `bge-m3` (vía Ollama) | pendiente |
| 3 | Red: VM en modo puente, acceso desde celulares por hotspot, sin internet | pendiente |

> Motor de inferencia acordado con el profesor: Ollama (llama.cpp) con modelo
> pequeño y cuantizado en CPU, en lugar de vLLM (que requiere GPU).

## Requisitos

- Lubuntu / Ubuntu con al menos **6 GB de RAM** (recomendado 8 GB) y **25 GB libres**.
- Sin GPU: el modelo corre en CPU, por eso usamos `qwen3.5:2b` (cuantizado, ~1,5–2 GB de RAM).

## Puesta en marcha

1. **En Windows**: instalar Ollama y bajar el modelo siguiendo
   [docs/ollama-windows.md](docs/ollama-windows.md).
2. **En la VM**:

```bash
# Instalar Docker (una sola vez; después cerrar sesión y volver a entrar)
./scripts/instalar-docker.sh

# Generar .env con secretos y crear carpetas
./scripts/preparar.sh

# Poner la IP de Windows en el .env:  OLLAMA_URL=http://<IP-de-Windows>:11434/v1/
nano .env

# Probar el modelo directo (sin LibreChat)
./scripts/probar-modelo.sh

# Levantar LibreChat + MongoDB
docker compose up -d
```

> Alternativa sin Windows (más lenta): dejar `OLLAMA_URL=http://ollama:11434/v1/`,
> levantar con `docker compose --profile ollama-docker up -d` y bajar el modelo con
> `./scripts/descargar-modelo.sh`.

Después abrir <http://localhost:3080>, crear una cuenta (el primer usuario queda
como admin) y elegir **Modelo local → qwen3.5:2b**.

## Comandos útiles

```bash
docker compose ps                 # estado de los contenedores
docker compose logs -f api        # logs de LibreChat
docker stats                      # consumo de CPU/RAM por contenedor
docker compose restart api        # aplicar cambios de .env o librechat.yaml
docker compose stop               # frenar todo al terminar (libera la RAM)
docker compose down               # borrar los contenedores (los datos quedan en volúmenes)
```

## Qué se guarda en el repo

- Sí: `docker-compose.yml`, `librechat.yaml`, `.env.example`, `scripts/`, `docs/`.
- No: `.env` (secretos), modelos descargados, datos de las bases (viven en volúmenes de Docker).

## Problemas encontrados

<!-- Ir anotando acá lo que falle y cómo se resolvió: sirve para el informe. -->

| Problema | Causa | Solución |
|---|---|---|
| "Hola" tardaba ~18 min | VirtualBox en modo tortuga (Hyper-V/VBS) + poca RAM | Ollama directo en Windows |
| Respuestas cortas tardaban ~75 s | Modo "thinking" de Qwen | `reasoning_effort: 'none'` en `librechat.yaml` (~3 s) |
| Cada uno tiene otra IP de Windows | La IP estaba fija en `librechat.yaml` | Variable `OLLAMA_URL` en el `.env` de cada uno |
| LibreChat tarda minutos en arrancar | Contenedores arrancando solos con la VM, RAM llena | `docker compose stop` al terminar |
| Al cambiar de red, LibreChat queda cargando | NetworkManager le quita la IP al bridge de Docker | `docker compose down && docker compose up -d` |
