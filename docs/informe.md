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

## 4. Instructivo de lo ocurrido

### 4.1. Se cambió vLLM por Ollama

vLLM es un motor de inferencia para modelos de lenguaje que está enfocado para producción, permite atender a varios usuarios a la vez. Ninguno de los integrantes cuenta con una GPU, una CPU y memoria RAM adecuada para utilizar vLLM y el resto de programas necesarios para el proyecto. Por lo tanto, se le propuso reemplazar el motor de inferencia por **Ollama**, un servidor de modelos que usa internamente **llama.cpp**, una implementación en C/C++ optimizada para CPU. A diferencia de vLLM, está pensada para ejecutar modelos locales, lo cual es más pertinente para el proyecto.

### 4.2. Se crearon scripts en bash para automatizar la preparación del entorno para cada integrante

* instalar-docker.sh: Script que descarga docker y docker-compose, añade al usuario actual al grupo docker para utilizar el cliente de docker sin sudo, por último, pone a correr el servicio.
* preparar.sh: 

Se instaló Docker con Docker Compose, se creo un docker-compose.yml para descargar las imagenes necesarias y se instanciaron las imagenes para levantar la red de contenedores.

### 4.2. Se creo la red de contenedores para Docker 

Se instaló Docker con Docker Compose, se creo un docker-compose.yml para descargar las imagenes necesarias.

## BORRADORES

Ollama (usa llama.cpp por dentro: modelos cuantizados GGUF en CPU).
    # La URL sale de OLLAMA_URL en el .env de cada uno:
    #   - Ollama en Windows (recomendado): http://<IP-de-Windows>:11434/v1/
    #   - Ollama en Docker dentro de la VM: http://ollama:11434/v1/
    
    # Sin título automático: evita un segundo pedido al modelo por cada conversación
      titleConvo: false
      # Desactiva el modo "thinking" de Qwen: un "hola" pasa de ~75 s a ~3 s


## 3. Arquitectura

### 3.1. Componentes

| Componente | Versión | Función | Dónde corre |
|---|---|---|---|
| **LibreChat** | v0.8.9 | Aplicación web de chat: interfaz, usuarios, historial, carga de archivos | Contenedor Docker en la VM |
| **MongoDB** | 8.0.20 | Base de datos de LibreChat: usuarios, conversaciones, configuración | Contenedor Docker en la VM |
| **Ollama** | — | Servidor de modelos: ejecuta el LLM y el modelo de embeddings | Windows (host), nativo |
| **Qwen3.5 2B** | — | Modelo de lenguaje que genera las respuestas | Dentro de Ollama |
| **bge-m3** | — | Modelo de embeddings: convierte texto en vectores numéricos | Dentro de Ollama |
| **rag-api** | — | Procesa documentos, genera embeddings y busca fragmentos relevantes | Contenedor Docker en la VM |
| **pgvector** | 0.8.0 (PostgreSQL 15) | Base de datos que guarda y busca vectores por similitud | Contenedor Docker en la VM |

**⚠️ COMPLETAR:** versión de Ollama instalada en Windows (`ollama --version`).

### 3.2. Diagrama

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

### 3.3. Flujo de una consulta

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

### 3.4. Por qué Ollama corre en Windows y no en la VM

La primera versión tenía Ollama también dentro de Docker en la VM. Un simple
"hola" desde LibreChat tardaba **unos 18 minutos**. Las causas fueron:

1. **VirtualBox funcionando sobre Hyper-V.** Windows tenía activa la *seguridad
   basada en virtualización* (VBS). En ese caso, Hyper-V ocupa la virtualización
   por hardware del procesador (AMD-V) y VirtualBox tiene que funcionar "encima"
   de Hyper-V, en un modo mucho más lento (VirtualBox lo indica con un ícono de
   tortuga). Desactivamos Integridad de memoria, Hyper-V y el hipervisor al
   arranque, pero VBS siguió activo (`VirtualizationBasedSecurityStatus = 2`),
   así que decidimos no seguir modificando la seguridad de Windows.
2. **Poca RAM en la VM** (3,8 GB): el modelo, LibreChat, MongoDB y el escritorio
   no entraban en memoria y el sistema usaba swap (disco), cientos de veces más
   lento que la RAM.
3. **El modo "thinking" de Qwen** (ver sección 7).

Instalando Ollama directamente en Windows, el modelo usa el procesador sin capa de
virtualización y toda la RAM de la notebook. LibreChat, en la VM, se conecta a
Ollama por la red local. El sistema queda distribuido en dos máquinas (una real y
una virtual) que se comunican por HTTP. Ollama en Docker quedó como alternativa
opcional (perfil `ollama-docker` en `docker-compose.yml`).

---

## 4. Conceptos de Sistemas Operativos aplicados

### 4.1. Máquinas virtuales e hipervisores

Una **máquina virtual** emula una computadora completa con su propio sistema
operativo y kernel. El **hipervisor** reparte los recursos físicos (CPU, RAM,
disco) entre las máquinas virtuales.

- **VirtualBox** es un hipervisor de **tipo 2**: corre como un programa sobre un
  sistema operativo anfitrión (Windows).
- **Hyper-V** es un hipervisor de **tipo 1**: corre directamente sobre el hardware,
  y el propio Windows pasa a ser una "máquina virtual privilegiada".

Cuando Hyper-V está activo, VirtualBox no puede acceder directamente a las
extensiones de virtualización del procesador (AMD-V) y debe pedirle a Hyper-V que
ejecute la VM. Esa capa extra fue la principal causa de la lentitud (sección 3.4).

### 4.2. Contenedores: namespaces y cgroups

Un **contenedor** no es una máquina virtual: todos los contenedores **comparten el
kernel de Linux de la VM**. El aislamiento lo da el kernel mediante:

- **Namespaces:** cada contenedor ve su propia lista de procesos (PID), su propia
  red (interfaces, IPs, puertos), su propio sistema de archivos (mount), su propio
  nombre de host (UTS) y sus propios usuarios. Por eso dentro del contenedor de
  LibreChat el proceso principal es el PID 1, aunque en la VM tenga otro número.
- **cgroups (control groups):** limitan y miden cuánta CPU, memoria y E/S puede
  usar cada grupo de procesos. `docker stats` muestra justamente esa información.

Esto hace que un contenedor arranque en segundos y ocupe pocos MB extra, mientras
que una VM necesita arrancar un sistema operativo completo.

### 4.3. Imágenes, capas y volúmenes

- Una **imagen** es una plantilla de solo lectura con el programa y sus
  dependencias (por ejemplo, `mongo:8.0.20`). Está formada por **capas**
  apiladas; si dos imágenes comparten una capa, se guarda una sola vez.
- Al crear un contenedor, Docker agrega una **capa escribible** encima. Si se
  borra el contenedor, esa capa se pierde.
- Por eso los datos que deben persistir se guardan en **volúmenes**
  (`mongo-data`, `pgdata`, `librechat-data`), que viven fuera del contenedor, en
  `/var/lib/docker/volumes`.

### 4.4. Gestión de memoria: RAM, swap y cuantización

Con 3,8 GB de RAM en la VM, la memoria fue el recurso más crítico:

- **Swap:** cuando la RAM se llena, el kernel mueve páginas de memoria poco usadas
  al disco. Ampliamos el archivo de swap de 512 MB a 4 GB para evitar que el
  sistema se cuelgue, aunque usar swap es muy lento.
- **Reducción del consumo:** limitamos la caché de MongoDB
  (`--wiredTigerCacheSizeGB 0.25`), desactivamos servicios opcionales de
  LibreChat (Meilisearch, panel de administración) y configuramos Ollama para
  atender un pedido por vez (`OLLAMA_NUM_PARALLEL=1`) con un contexto corto
  (`OLLAMA_CONTEXT_LENGTH=4096`).
- **Cuantización:** permite que el modelo entre en memoria (sección 1.1).

### 4.5. Permisos y usuarios

- El usuario de la VM se agregó al grupo `docker` para poder usar Docker sin
  `sudo`. El daemon de Docker corre como root, así que pertenecer a ese grupo
  equivale en la práctica a tener permisos de administrador.
- El contenedor de LibreChat corre con el UID/GID del usuario de la VM
  (`user: "${UID}:${GID}"`), para que los archivos que crea en las carpetas
  compartidas (`logs/`, `uploads/`) pertenezcan al usuario y no a root.

### 4.6. Almacenamiento

El disco virtual original (30 GB) se llenó con las imágenes de Docker y los
modelos. Se amplió a 60 GB en VirtualBox y luego, dentro de Lubuntu, se extendió
la partición y el sistema de archivos:

```bash
sudo growpart /dev/sda 1      # agranda la partición 1 hasta ocupar el disco
sudo resize2fs /dev/sda1      # agranda el sistema de archivos ext4
```

---

## 5. Conceptos de Redes aplicados

### 5.1. Modos de red de VirtualBox: NAT y puente

| Modo | Cómo funciona | Visible desde la red local |
|---|---|---|
| **NAT** (por defecto) | La VM tiene una IP privada interna (`10.0.2.15`) y sale a internet a través del host | No |
| **Adaptador puente** | La VM se conecta a la misma red física que el host y recibe su propia IP por DHCP | Sí |

Usamos **modo puente** para que los celulares de la red puedan acceder a la VM
directamente por su IP.

### 5.2. Red del hotspot

Para la demostración, las máquinas se conectan al **hotspot de un celular**.
El celular funciona como router: asigna IPs por **DHCP** y hace de *gateway*.
En la prueba con un iPhone:

| Dispositivo | IP |
|---|---|
| Celular (hotspot / gateway) | 172.20.10.1 |
| Windows (Ollama) | 172.20.10.7 |
| VM Lubuntu (LibreChat) | 172.20.10.9 |
| Celular cliente | **⚠️ COMPLETAR** |

Como las IPs cambian según la red, la dirección de Ollama no está fija en la
configuración: cada integrante la define en su archivo `.env`
(`OLLAMA_URL=http://<IP-de-Windows>:11434/v1/`).

### 5.3. Red interna de Docker y DNS

Docker Compose crea una red virtual tipo **bridge** para los contenedores del
proyecto. En la VM aparece como una interfaz `br-xxxx` con la subred
`172.18.0.0/16`. Dentro de esa red:

- Cada contenedor recibe su propia IP.
- Docker incluye un **servidor DNS interno**: los contenedores se encuentran por
  nombre de servicio. LibreChat se conecta a `mongodb://mongodb:27017` y a
  `http://rag_api:8000` sin conocer sus IPs.

### 5.4. Puertos publicados y NAT de Docker

Los contenedores no son accesibles desde fuera de la VM salvo que se **publique**
un puerto. Docker usa reglas de **iptables** (DNAT) para redirigir el tráfico que
llega a un puerto de la VM hacia el contenedor.

| Servicio | Puerto | Publicado | Accesible desde |
|---|---|---|---|
| LibreChat | 3080 | `0.0.0.0:3080` | Toda la red local |
| MongoDB | 27017 | No | Solo otros contenedores |
| rag-api | 8000 | No | Solo otros contenedores |
| pgvector | 5432 | No | Solo otros contenedores |
| Ollama (Windows) | 11434 | `0.0.0.0:11434` | La red local (ver 5.5) |

Exponer solo lo necesario es la principal medida de seguridad. Además, Docker
inserta sus reglas antes que `ufw` (el firewall de Ubuntu), así que un puerto
publicado queda accesible aunque `ufw` lo bloquee: la protección tiene que estar
en el `docker-compose.yml`.

### 5.5. Firewall de Windows

Por defecto Ollama solo escucha en `127.0.0.1` (la propia PC). Para que la VM
pueda usarlo:

1. Se configuró `OLLAMA_HOST=0.0.0.0:11434` para que escuche en todas las
   interfaces.
2. Se creó una regla en el firewall de Windows que permite conexiones entrantes
   al puerto 11434 solo en redes de perfil **Privado**:
   ```powershell
   New-NetFirewallRule -DisplayName "Ollama" -Direction Inbound -Protocol TCP -LocalPort 11434 -Action Allow -Profile Private
   ```

**⚠️ COMPLETAR (opcional):** si se hizo la prueba 5, agregar que se limitó la regla
a la IP de la VM (`-RemoteAddress`) y el resultado.

### 5.6. Protocolo de comunicación con el modelo

LibreChat y Ollama se comunican con **HTTP + JSON**, usando la misma API que
OpenAI (`/v1/chat/completions`). Esto permite cambiar el motor de inferencia
(Ollama, vLLM u otro) modificando solo la URL. La respuesta llega en *streaming*
mediante **Server-Sent Events**, por eso el texto aparece de a poco.

### 5.7. HTTP sin cifrar

LibreChat se sirve por **HTTP**, sin TLS. Al entrar desde un iPhone, Safari avisa
que "la conexión no es privada" y que la Retransmisión privada de iCloud no puede
proteger el acceso (no puede enrutar IPs locales). Dentro de una red local cerrada
el riesgo es bajo, pero las contraseñas viajan sin cifrar. Una mejora sería poner
un *reverse proxy* (Caddy o Nginx) con un certificado propio para servir por HTTPS.

---

## 6. RAG: generación aumentada por recuperación

**⚠️ COMPLETAR (Bossi):** revisar esta sección con lo implementado.

### 6.1. Qué es y por qué se usa

Un modelo de lenguaje solo sabe lo que aprendió durante su entrenamiento. Con
**RAG**, antes de responder se buscan en documentos propios los fragmentos
relacionados con la pregunta y se le pasan al modelo como contexto. Así puede
responder sobre información que no conocía (apuntes, manuales, reglamentos) sin
reentrenarlo.

### 6.2. Embeddings y búsqueda por similitud

1. **Indexación:** cuando se sube un documento, rag-api lo divide en fragmentos
   (*chunks*) y calcula para cada uno un **embedding** con **bge-m3**: un vector
   de números que representa su significado. bge-m3 es multilingüe, por lo que
   funciona bien con textos en español.
2. **Almacenamiento:** los vectores se guardan en **PostgreSQL con la extensión
   pgvector**, que agrega un tipo de dato `vector` y operadores de distancia.
3. **Consulta:** la pregunta del usuario también se convierte en vector y pgvector
   devuelve los fragmentos más cercanos (similitud coseno). Textos con significado
   parecido quedan cerca en el espacio vectorial, aunque usen palabras distintas.

### 6.3. Configuración

**⚠️ COMPLETAR (Bossi):** variables usadas en el `.env` (`EMBEDDINGS_PROVIDER`,
`EMBEDDINGS_MODEL`, `OLLAMA_BASE_URL`, base de datos), cambios en
`docker-compose.yml` y cómo se suben documentos desde LibreChat.

### 6.4. Prueba

**⚠️ COMPLETAR (Bossi):** qué documento se usó, preguntas de ejemplo, respuesta
con y sin el documento, tiempo de indexación y captura.

---

## 7. Pruebas y mediciones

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

**⚠️ COMPLETAR:** mediciones de la máquina de Camaño (con GPU NVIDIA o forzando
CPU).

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
| Acceso a LibreChat desde un celular conectado al hotspot | **⚠️ COMPLETAR** | |
| Funcionamiento sin internet | **⚠️ COMPLETAR** | |
| 3 usuarios preguntando al mismo tiempo | **⚠️ COMPLETAR** | __ s / __ s / __ s |

**⚠️ COMPLETAR:** describir cómo se cortó internet (datos del hotspot o
`ip route del default` en la VM y `route delete 0.0.0.0` en Windows) y el
resultado del `ping 8.8.8.8`.

**Concurrencia:** como Ollama está configurado para atender un pedido por vez
(`OLLAMA_NUM_PARALLEL=1`) y corre en CPU, cuando varios usuarios preguntan a la
vez los pedidos se encolan: el primero responde normalmente y los demás esperan.
**⚠️ COMPLETAR:** confirmar con los tiempos medidos.

### 7.3. Consumo de recursos

| Proceso | RAM | CPU |
|---|---|---|
| librechat (VM) | ~430 MB en reposo | **⚠️ COMPLETAR** |
| chat-mongodb (VM) | ~150 MB en reposo | **⚠️ COMPLETAR** |
| Ollama + qwen3.5:2b (Windows) | **⚠️ COMPLETAR** | **⚠️ COMPLETAR** |
| rag_api + vectordb (VM) | **⚠️ COMPLETAR** | **⚠️ COMPLETAR** |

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
| 12 | En iPhone no se puede cortar internet sin apagar el hotspot | iOS desactiva el hotspot sin datos móviles | **⚠️ COMPLETAR:** cómo se hizo la prueba sin internet |
| 13 | Error `[schedules]` al arrancar LibreChat | LibreChat no podía confirmar que hay una sola instancia | `SCHEDULES_SINGLE_PROCESS=true` en el `.env` |

---

## 9. Organización del trabajo

- **Repositorio Git** en GitHub con toda la configuración: `docker-compose.yml`,
  `librechat.yaml`, `.env.example`, scripts y documentación. Los secretos (`.env`)
  y los modelos no se suben (`.gitignore`).
- Cada integrante clona el repositorio y levanta el sistema en su máquina con los
  mismos scripts (`preparar.sh`, `probar-modelo.sh`), lo que garantiza que todos
  tengan el mismo entorno.
- Reparto de tareas:

| Integrante | Parte |
|---|---|
| **⚠️ COMPLETAR** | Chat y modelos (LibreChat + Ollama), mediciones |
| Bossi | RAG (rag-api + pgvector + bge-m3) |
| Meira | Red (modo puente, hotspot, pruebas desde celulares), informe |

---

## 10. Conclusiones

- Es posible montar un asistente de IA con RAG que funcione **completamente en una
  red local**, sin internet, con hardware de uso general y sin GPU, usando un
  modelo pequeño y cuantizado.
- La **virtualización tiene un costo**: el mismo modelo pasó de ser inutilizable
  dentro de la VM (por la combinación de Hyper-V y poca RAM) a responder en pocos
  segundos ejecutándose directamente en el host.
- La **configuración del modelo** importa tanto como el hardware: desactivar el
  modo "thinking" hizo las respuestas 28 veces más rápidas.
- **Docker Compose** permitió que tres integrantes con máquinas distintas tengan
  el mismo sistema funcionando, y que los servicios se comuniquen por nombre en una
  red interna aislada, exponiendo hacia afuera solo el puerto necesario.
- La principal limitación es la **concurrencia**: en CPU el modelo atiende de a un
  usuario por vez. Para un uso real en un aula, con muchos alumnos, haría falta una
  GPU, y ahí sí tendría sentido volver a vLLM, que está diseñado para atender muchos
  pedidos en paralelo.

**⚠️ COMPLETAR:** ajustar las conclusiones con los resultados de las pruebas de red
y del RAG.

---

## Anexo A: capturas

**⚠️ COMPLETAR:** agregar en `docs/capturas/` y enlazar acá:

1. LibreChat respondiendo en el navegador de la VM.
2. LibreChat desde un celular conectado al hotspot.
3. `ping 8.8.8.8` fallando y el chat funcionando (prueba sin internet).
4. `docker stats` en la VM y el Administrador de tareas de Windows con Ollama.
5. RAG: documento subido y respuesta usando su contenido.
6. `ipconfig` (Windows) y `hostname -I` (VM) en la red del hotspot.

## Anexo B: puesta en marcha

Ver [README.md](../README.md) y [ollama-windows.md](ollama-windows.md).
