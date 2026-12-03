# Ollama en Windows (motor de inferencia fuera de la VM)

## Por qué

Corriendo Ollama dentro de la VM, un "hola" en LibreChat tardaba **~18 minutos**.
Las causas:

1. **VirtualBox sobre Hyper-V ("modo tortuga")**: si Windows tiene activa la
   seguridad basada en virtualización (VBS), VirtualBox no usa la virtualización
   por hardware y todo corre varias veces más lento.
2. **Falta de RAM en la VM**: el modelo + LibreChat + MongoDB no entran en 4 GB
   y el sistema usa swap (disco).
3. **Modo "thinking" de Qwen**: genera cientos de tokens de razonamiento oculto
   antes de responder.

Solución: Ollama instalado directo en Windows (usa todo el CPU y la RAM de la PC,
sin virtualización) y LibreChat en la VM conectándose por la red.

```
 ┌──────────── VM Lubuntu (modo puente) ────────────┐        ┌──── Windows (host) ────┐
 │  navegador ─▶ librechat :3080 ─▶ chat-mongodb    │        │                        │
 │                    │                             │        │   Ollama :11434        │
 │                    └──── HTTP por la red LAN ────┼───────▶│   qwen3.5:2b (CPU)     │
 └──────────────────────────────────────────────────┘        └────────────────────────┘
```

## Pasos (en Windows)

1. **Instalar Ollama** (cualquiera de las dos):
   - PowerShell: `winget install --id Ollama.Ollama -e`
   - O bajar `OllamaSetup.exe` de https://github.com/ollama/ollama/releases

2. **Escuchar en la red** (por defecto solo atiende a la misma PC):
   ```powershell
   setx OLLAMA_HOST 0.0.0.0:11434
   ```
   Cerrar Ollama (clic derecho en la llama del reloj → Quit) y volver a abrirlo.

3. **Abrir el puerto en el firewall** (PowerShell como administrador):
   ```powershell
   New-NetFirewallRule -DisplayName "Ollama" -Direction Inbound -Protocol TCP -LocalPort 11434 -Action Allow -Profile Private
   ```
   La red Wi-Fi tiene que estar como **Privada**.

4. **Bajar y probar el modelo**:
   ```powershell
   ollama pull qwen3.5:2b
   ollama run qwen3.5:2b --verbose --think=false "Decí hola en una oración"
   ```

5. **Ver la IP de Windows**: `ipconfig` → "Adaptador de LAN inalámbrica Wi-Fi" →
   Dirección IPv4 (no la de "VirtualBox Host-Only").

## Pasos (en la VM)

1. Probar que la VM llega a Ollama:
   ```bash
   curl http://<IP-de-Windows>:11434/api/version
   ```
2. Poner la IP en el `.env` (cada uno la suya; el `.env` no se sube):
   ```
   OLLAMA_URL=http://<IP-de-Windows>:11434/v1/
   ```
3. Reiniciar LibreChat y probar:
   ```bash
   docker compose up -d && docker compose restart api
   ./scripts/probar-modelo.sh
   ```

Cuando cambia la red (por ejemplo, en el hotspot del aula), la IP de Windows cambia:
solo hay que actualizar `OLLAMA_URL` en el `.env` y reiniciar `api`.

## Mediciones (Ryzen 7 5700U, sin GPU)

| Prueba | Tiempo |
|---|---|
| Ollama en la VM (con tortuga, 4 GB RAM), "hola" desde LibreChat | ~18 min |
| Ollama en Windows, "hola" **con** thinking | ~75 s (335 tokens) |
| Ollama en Windows, "hola" **sin** thinking (`reasoning_effort: none`) | ~3 s (15 tokens) |
| `ollama run --verbose`: generación | ~7 tokens/s |
| `ollama run --verbose`: lectura del prompt | ~40 tokens/s |

## Problemas conocidos

- **Error 500 con placa NVIDIA**: Ollama intenta usar la GPU y falla (driver viejo
  o poca VRAM). Actualizar el driver de NVIDIA, o forzar CPU con
  `setx CUDA_VISIBLE_DEVICES -1` y reiniciar Ollama.
- **La tortuga no se va**: si `Win32_DeviceGuard.VirtualizationBasedSecurityStatus`
  sigue en `2` después de desactivar Integridad de memoria y Hyper-V, algo más
  mantiene VBS activo. Con Ollama en Windows ya no afecta al modelo.
