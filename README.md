# TP Sistemas Operativos y Redes — Chat con LLM local

Chat web ([LibreChat](https://www.librechat.ai/)) conectado a un modelo de lenguaje
que corre en la propia máquina, con RAG ([rag-api](https://github.com/LibreChat-AI/rag-api)
+ pgvector) como segunda etapa.

## Arquitectura (fase 1)

```
 Navegador ──HTTP :3080──▶ librechat (Node.js)
                              │
                ┌─────────────┴──────────────┐
                ▼                            ▼
         chat-mongodb :27017          ollama :11434
      (usuarios, conversaciones)   (API compatible OpenAI,
                                     modelo qwen3.5:2b en CPU)
```

Todo corre en contenedores Docker sobre una red interna que crea Docker Compose.
Los contenedores se encuentran entre sí por nombre de servicio (`mongodb`, `ollama`),
gracias al DNS interno de Docker. Hacia afuera solo se publica el puerto 3080
(LibreChat) y el 11434 (Ollama, solo en 127.0.0.1).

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

```bash
# 1. Instalar Docker (una sola vez; después cerrar sesión y volver a entrar)
./scripts/instalar-docker.sh

# 2. Generar .env con secretos y crear carpetas
./scripts/preparar.sh

# 3. Levantar los servicios
docker compose up -d

# 4. Descargar el modelo dentro de Ollama
./scripts/descargar-modelo.sh

# 5. Probar el modelo directo (sin LibreChat)
./scripts/probar-modelo.sh
```

Después abrir <http://localhost:3080>, crear una cuenta (el primer usuario queda
como admin) y elegir **Modelo local → qwen3.5:2b**.

## Comandos útiles

```bash
docker compose ps                 # estado de los contenedores
docker compose logs -f api        # logs de LibreChat
docker stats                      # consumo de CPU/RAM por contenedor
docker compose down               # apagar todo (los datos quedan en volúmenes)
```

## Qué se guarda en el repo

- Sí: `docker-compose.yml`, `librechat.yaml`, `.env.example`, `scripts/`, `docs/`.
- No: `.env` (secretos), modelos descargados, datos de las bases (viven en volúmenes de Docker).

## Problemas encontrados

<!-- Ir anotando acá lo que falle y cómo se resolvió: sirve para el informe. -->
