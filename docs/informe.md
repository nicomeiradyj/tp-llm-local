# Asistente de IA local con RAG

**Trabajo Práctico Final — Laboratorio de Sistemas Operativos y Redes**

- **Integrantes:** Camaño, Meira, Bossi
- **Profesor:** José Luis Di Biase
- **Fecha de entrega:** 10 de diciembre de 2026
- **Repositorio:** https://github.com/nicomeiradyj/tp-llm-local

## 1. Descripción del proyecto

Se implemento un asistente de chat con inteligencia artificial que funcione en una red local, sin depender de servicios
en internet. La aplicación permite que varios usuarios conversen con un modelo de lenguaje (LLM) y le hagan preguntas sobre documentos propios mediante la técnica **RAG** (*Retrieval-Augmented Generation*, generación aumentada por recuperación).

## 2. Relevamiento de las características de la maquina utilizada 

**Host (máquina física)**

| Característica | Valor |
|---|---|
Procesador | AMD Ryzen 5 7530U with Radeon Graphics (2,0 GHz base) |
Núcleos | 6 núcleos físicos / 12 hilos |
RAM	| 16 GB (14,8 GB utilizables) |
SWAP	 | 10 GB |
GPU	| AMD Radeon Graphics integrada (driver 31.0.21924.4004), sin GPU dedicada |

**Máquina virtual (VirtualBox)**

| Característica | Valor |
|---|---|
| Procesador | AMD Ryzen 5 7530U with Radeon Graphics (virtualizado desde el host) |
| Núcleos | 4 vCPU asignadas (1 hilo por núcleo) |
| RAM | 7,8 GB asignados |
| SWAP | 3,7 GB (archivo /swap.img) |
| GPU | Sin GPU: adaptador de video virtual VMware SVGA II |
| Disco | 50 GB (ampliado desde 25 GB) |

## 3. Relevamiento del sistema operativo y software utilizado y/o necesario.

| Componente | Versión | Función | Dónde corre |
|---|---|---|---|
| **Ubuntu** | 26.04.1 LTS, 64 bits (kernel Linux 7.0.0-44-generic) |
| **Windows** | Microsoft Windows 11 Pro, 64 bits (versión 10.0.26200, build 26200 / 25H2) |
| **Virtualización de dependencias** | Docker 29.1.3 + Docker Compose 2.40.3 |
| **Control de versiones** | Git + GitHub |
| **LibreChat** | v0.8.9 | Aplicación web de chat con interfaz, usuarios, historial, carga de archivos | Contenedor Docker en la VM |
| **MongoDB** | 8.0.20 | Base de datos de LibreChat para guardar usuarios, conversaciones, configuración | Contenedor Docker en la VM |
| **Ollama** | — | Servidor de modelos: ejecuta el LLM y el modelo de embeddings | Windows (host), nativo |
| **Qwen3.5 2B** | — | Modelo de lenguaje que genera las respuestas | Dentro de Ollama |
| **bge-m3** | — | Modelo de embeddings: convierte texto en vectores numéricos | Dentro de Ollama |
| **rag-api** | — | Procesa documentos, genera embeddings y busca fragmentos relevantes | Contenedor Docker en la VM |
| **pgvector** | 0.8.0 (PostgreSQL 15) | Plugin que guarda y busca vectores por similitud | Contenedor Docker en la VM |

```
                         Red local (hotspot del celular)
  ┌──────────────┐
  │  Celulares y │   HTTP :3080
  │  navegadores ├──────────────┐
  └──────────────┘              │
                                ▼
 ┌──────────────── VM Ubuntu (modo puente) ────────────────┐      ┌──── Windows (host) ────┐
 │                                                           │      │                        │
 │   ┌───────────┐     ┌──────────────┐                      │      │   Ollama :11434        │
 │   │ librechat ├────▶│ chat-mongodb │                      │      │   ├─ qwen3.5:2b (chat) │
 │   │   :3080   │     └──────────────┘                      │      │   └─ bge-m3 (embed.)   │
 │   └─┬───────┬─┘                                           │      │                        │
 │     │       │       ┌──────────┐     ┌──────────┐         │      │                        │
 │     │       └──────▶│ rag_api  ├────▶│ vectordb │         │      │                        │
 │     │               └────┬─────┘     │(pgvector)│         │      │                        │
 │     │                    │           └──────────┘         │      │                        │
 │     │      Red interna de Docker (172.18.0.0/16)          │      │                        │
 └─────┼────────────────────┼──────────────────────────────────┘      └───────────▲────────────┘
       │  chat              │  embeddings                                         │
       └────────────────────┴──────────── HTTP por la red local ──────────────────┘
```

## 4. Instructivo de lo ocurrido

### 4.0. Se aumentaron los recursos de la maquina virtual

### 4.1. Se cambió vLLM por Ollama

vLLM es un motor de inferencia para modelos de lenguaje que está enfocado para producción, permite atender a varios usuarios a la vez. Ninguno de los integrantes cuenta con una GPU, una CPU y memoria RAM adecuada para utilizar vLLM y el resto de programas necesarios para el proyecto. Por lo tanto, se le propuso reemplazar el motor de inferencia por **Ollama**, un servidor de modelos que usa internamente **llama.cpp**, una implementación en C/C++ optimizada para CPU. A diferencia de vLLM, está pensada para ejecutar modelos locales, lo cual es más pertinente para el proyecto.

### 4.2. Preparar Docker

Se instaló Docker con Docker Compose.

### 4.3. Se crearon scripts en bash para automatizar la preparación del entorno para cada integrante

* descargar-modelo.sh: Descarga la imagen de ollama con su respectivo modelo.
* instalar-docker.sh: Script que descarga docker y docker-compose, añade al usuario actual al grupo docker para utilizar el cliente de docker sin sudo, por último, pone a correr el servicio.
* preparar.sh: crea variables de entorno aleatorias con openssl de 16 y 32 bits para LibreChat
* probar-modelo.sh: Prueba el modelo directo en Ollama, sin pasar por LibreChat, y mide el tiempo. Contempla la opción de probar Ollama de la VM o bien desde el sistema operativo del host por razones que se describiran más adelante en el informe.

### 4.4. Se creo la red de contenedores para Docker 

Se creo un docker-compose.yml para descargar e instalar las imágenes de los programas descritos en el paso tres del informe.

### 4.5. Se instalo Ollama en el sistema operativo del Anfitrión

Se instaló y ejecutó Ollama en el Sistema Operativo del Host para reducir los tiempos de respuesta del motor debido a los mecanismos de virtualización de Windows como Hyper-V. Se activo un firewall en Windows para que la maquina virtual y el host puedan comunicarse ya que por defecto Ollama solo escucha en `127.0.0.1` (la propia PC). Para que la VM
pueda usarlo:
1. Se configuró `OLLAMA_HOST=0.0.0.0:11434` para que escuche en todas las
   interfaces.
2. Se creó una regla en el firewall de Windows que permite conexiones entrantes
   al puerto 11434 solo en redes de perfil **Privado**:
   ```powershell
   New-NetFirewallRule -DisplayName "Ollama" -Direction Inbound -Protocol TCP -LocalPort 11434 -Action Allow -Profile Private

### 4.6. Se desactivo el razonamiento del modelo

Se quitó el razonamiento de Qwen3.52B para reducir los tiempos de respuesta.

### 4.7. Se implementó un RAG

Se agregaron datos para que el modelo pueda responder procesando información con la que inicialmente no fue entrenado. Esta técnica consta de los siguientes pasos:

1. **Indexación:** cuando se sube un documento, rag-api lo divide en fragmentos
   (*chunks*) y calcula para cada uno un **embedding** con **bge-m3**: un vector
   de números que representa su significado. bge-m3 es multilingüe, por lo que
   funciona bien con textos en español.
2. **Almacenamiento:** los vectores se guardan en **PostgreSQL con la extensión
   pgvector**, que agrega un tipo de dato `vector` y operadores de distancia.
3. **Consulta:** la pregunta del usuario también se convierte en vector y pgvector
   devuelve los fragmentos más cercanos (similitud coseno). Textos con significado
   parecido quedan cerca en el espacio vectorial, aunque usen palabras distintas.

## 5. Problemas encontrados

### 5.1. Limitación de los recursos del Hardware

Muchos de los motores de inferencia y los modelos locales están preparados para producción, por lo cual ocupan muchos recursos de la maquina. Fue difícil encontrar un modelo y un motor que puedan ser ejecutados en una maquina como la nuestra.

### 5.2. Virtualización sobre Windows

Teniendo en cuenta que todos los integrantes del equipo utilizan Windows como sistema operativo en el anfitrión, ninguno sabía  como VirtualBox puede empeorar significativamente su rendimiento cuando aplica otros tipos de virtualización, que se apropia del Hardware de la computadora y no permiten que VirtualBox utilice los recursos directamente. Para no modificar el sistema operativo del anfitrión, se optó por instalar Ollama en Windows y conectar La maquina virtual y el host mediante un adaptador puente.
Instalando Ollama directamente en Windows, el modelo usa el procesador sin capa de virtualización y toda la RAM de la notebook. LibreChat, en la VM, se conecta a Ollama por la red local. El sistema queda distribuido en dos máquinas (una real y una virtual) que se comunican por HTTP. Ollama en Docker quedó como alternativa opcional (perfil `ollama-docker` en `docker-compose.yml`).

## 6. Pruebas

### 6.1. Flujo de las Consulta

1. El usuario escribe una pregunta en LibreChat desde el navegador.
2. LibreChat guarda el mensaje en MongoDB.
3. Si la conversación tiene documentos adjuntos, LibreChat le pide a **rag-api**
   los fragmentos relevantes. rag-api convierte la pregunta en un vector con
   **bge-m3** y busca en **pgvector** los fragmentos más parecidos.
4. LibreChat arma el mensaje para el modelo (pregunta + fragmentos encontrados) y
   lo envía a **Ollama** usando la API compatible con OpenAI
   (`POST /v1/chat/completions`).
5. Ollama genera la respuesta con **Qwen3.5 2B** y la devuelve en *streaming*
   (palabra por palabra).
6. LibreChat muestra la respuesta y la guarda en MongoDB.

## 7. Maquina utilizada para las Prueba

> **Todas las pruebas de esta sección se hicieron en la PC de Meira** (Ryzen 7
> 5700U sin GPU dedicada, VM con 3,8 GB de RAM; ver sección 2). Es la máquina con
> menos recursos del grupo, así que los tiempos y los problemas de memoria
> reflejan el peor caso. En la exposición se usará otra PC con más RAM (sección
> 2.1), donde se esperan respuestas más rápidas y sin cuelgues.

### 7.1. Velocidad del modelo

Mediciones en la máquina de Meira (Ryzen 7 5700U, sin GPU), modelo `qwen3.5:2b`:

| Prueba | Resultado |
|---|---|
| Ollama en Docker dentro de la VM (modo tortuga, 3,8 GB RAM), "hola" desde LibreChat | ~18 minutos |
| Ollama en Windows, "hola" **con** thinking | 75 s (335 tokens generados) |
| Ollama en Windows, "hola" **sin** thinking | 2,7 s (15 tokens) |
| Velocidad de generación (`ollama run --verbose`) | 7,09 tokens/s |
| Velocidad de lectura del prompt | 40,80 tokens/s |
| Tiempo de carga del modelo en memoria | ~7 s |
| "Hola" desde LibreChat en el navegador | ~20 s |

#### El modo "thinking"

Qwen3.5 es un modelo de "razonamiento": antes de responder genera un texto interno
pensando la respuesta. Ese texto no se muestra, pero se genera igual, token por
token. Para un "hola" generaba 335 tokens, de los cuales solo 15 eran la
respuesta. Se desactivó agregando en `librechat.yaml`:

```yaml
addParams:
  reasoning_effort: 'none'
```

El tiempo de respuesta bajó de 75 s a 2,7 s (**28 veces más rápido**). También se
desactivó el título automático de las conversaciones (`titleConvo: false`), que
hacía un segundo pedido al modelo por cada conversación nueva.

### 7.2. Acceso desde la red local

| Prueba | Resultado | Tiempo |
|---|---|---|
| Acceso a LibreChat desde un celular (iPhone, Safari) conectado al hotspot: registro de usuario y pregunta *"¿Qué es un sistema operativo?"* | ✅ Funcionó: se creó la cuenta y respondió correctamente | ~1 min 30 s (respuesta completa) |
| Funcionamiento sin internet (ver detalle abajo) | ✅ LibreChat respondió desde otro dispositivo con la VM sin ruta a internet; Ollama respondió en Windows con el Wi-Fi desactivado | ~1 min (LibreChat) |
| 2 usuarios (Chrome en Windows y navegador de la VM) envían *"Explicá qué es un sistema operativo en 3 oraciones"* al mismo tiempo | ✅ Ambos respondieron; empezaron a escribir casi a la vez y terminaron con poca diferencia (primero Chrome) | Primera palabra: 20–30 s en ambos · Respuesta completa: ~1 min 20 s |

**Cómo se probó sin internet.** El hotspot era de un iPhone, que apaga el hotspot
si se desactivan los datos móviles, así que se verificaron las dos partes por
separado:

1. **VM (LibreChat + MongoDB):** se borró la ruta por defecto, que es la "puerta
   de salida" hacia internet, dejando solo la ruta a la red local:
   ```bash
   sudo ip route del default      # ping 8.8.8.8 -> "Network is unreachable"
   ```
   La VM siguió comunicándose con Windows y con los dispositivos del hotspot
   (la ruta `172.20.10.0/28` sigue activa) y LibreChat respondió normalmente.
   Luego se restauró con `sudo ip route add default via 172.20.10.1 dev enp0s3`.
2. **Windows (Ollama):** con el Wi-Fi desactivado, sin ninguna conexión de red,
   `ollama run qwen3.5:2b --think=false "Decí hola"` respondió correctamente.
   El modelo está guardado en el disco y se ejecuta completo en el procesador.

Esto muestra que ningún componente del sistema necesita internet para funcionar:
internet solo hace falta una vez, para descargar las imágenes de Docker y los
modelos.

**Concurrencia.** Se esperaba que los pedidos se encolaran (uno responde y el otro
espera), como pasa con `OLLAMA_NUM_PARALLEL=1`. Pero esa variable solo estaba
configurada en la versión de Ollama en Docker: el Ollama instalado en Windows usa
su configuración por defecto y **atendió los dos pedidos en paralelo**. Ambos
usuarios vieron aparecer la respuesta casi al mismo tiempo, y cada respuesta tardó
más que con un solo usuario (~1 min 20 s contra ~1 min), porque los dos pedidos se
reparten los núcleos del procesador. Con más usuarios simultáneos, el tiempo de
cada uno seguiría creciendo: esa es la principal limitación de correr el modelo
en CPU.

**Tiempo hasta la primera palabra.** Desde LibreChat, la respuesta empieza a
aparecer recién a los 20–30 s, mientras que con `ollama run` es casi inmediata.
La diferencia es el *prompt*: LibreChat no envía solo la pregunta, sino también
instrucciones de sistema y el historial de la conversación. El modelo primero
tiene que leer todo ese texto (a ~40 tokens/s en esta CPU) antes de generar la
primera palabra (a ~7 tokens/s).

### 7.3. Consumo de recursos

**El host y la VM compiten por el mismo hardware.** Ollama en Windows usa el 0 %
de CPU en reposo, pero mientras genera una respuesta ocupa prácticamente todos
los núcleos del procesador. Al enviar dos preguntas a la vez y abrir además el
navegador y `docker stats` dentro de la VM, la VM de la PC de pruebas (3,8 GB de
RAM) dejó de responder y hubo que apagarla a la fuerza. Aunque VirtualBox le asigna 6 CPUs virtuales, esas CPUs son
los mismos núcleos físicos que está usando Ollama, y la VM tenía además poca RAM
(3,8 GB) con el navegador abierto.

Para la demostración se decidió:

- Usar como clientes los **celulares y otras computadoras**, no el navegador
  dentro de la VM (Firefox/Chrome consumen mucha RAM).
- No abrir programas pesados en la VM mientras el modelo responde.
- En un despliegue real, el modelo y la aplicación deberían estar en máquinas
  separadas, o limitar los hilos de Ollama para reservar núcleos al resto del
  sistema.

---

## 8. Problemas encontrados y soluciones

| # | Problema | Causa | Solución |
|---|---|---|---|
| 1 | Sin GPU para vLLM | Las notebooks no tienen GPU NVIDIA | Ollama (llama.cpp) con modelo 2B cuantizado en CPU, aprobado por el profesor |
| 2 | La VM no arrancaba al subirle la RAM | Se le asignaba más RAM de la que el host podía ceder | Mantener la VM en 3,8 GB y mover el modelo fuera de la VM |
| 3 | Disco lleno (2 GB libres) | Imágenes de Docker y modelos ocupan ~12 GB | Ampliar el disco a 60 GB con `growpart` y `resize2fs` |
| 4 | "Hola" tardaba ~18 minutos | VirtualBox sobre Hyper-V (modo tortuga) + falta de RAM | Ollama nativo en Windows, conectado por la red |
| 5 | No se pudo desactivar VBS | Alguna función de seguridad de Windows mantiene el hipervisor | Se decidió no modificar más la seguridad del host |
| 6 | Respuestas cortas tardaban ~75 s | Modo "thinking" de Qwen | `reasoning_effort: 'none'` |
| 7 | Cada integrante tiene otra IP de Windows | La IP estaba fija en `librechat.yaml` | Variable `OLLAMA_URL` en el `.env` de cada uno (no se sube a Git) |
| 8 | LibreChat tardaba minutos en arrancar y la VM quedaba lenta | Los contenedores arrancaban solos con la VM y llenaban la RAM | `docker compose stop` al terminar de trabajar |
| 9 | Error 500 de Ollama en la PC de Camaño | Ollama intentaba usar la GPU NVIDIA y fallaba | **⚠️ COMPLETAR:** cómo se resolvió |
| 10 | Al cambiar de red, LibreChat dejó de responder (la página quedaba cargando) | Reiniciar la red con NetworkManager le quitó la IP a la interfaz bridge de Docker | Recrear la red: `docker compose down && docker compose up -d` |
| 11 | Safari advierte "conexión no privada" | LibreChat se sirve por HTTP, sin TLS | Aceptar la advertencia; HTTPS queda como mejora |
| 12 | En iPhone no se puede cortar internet sin apagar el hotspot | iOS desactiva el hotspot sin datos móviles | Probar por separado: VM sin ruta por defecto (`ip route del default`) y Ollama en Windows con el Wi-Fi desactivado |
| 13 | Error `[schedules]` al arrancar LibreChat | LibreChat no podía confirmar que hay una sola instancia | `SCHEDULES_SINGLE_PROCESS=true` en el `.env` |
| 14 | La VM se colgó con dos preguntas simultáneas | Ollama en Windows ocupa todos los núcleos que también usa la VM, y la VM tenía poca RAM con el navegador abierto | Usar celulares y otras PCs como clientes, no el navegador de la VM |
