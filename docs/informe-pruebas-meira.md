# Asistente de IA local con RAG

**Trabajo Práctico Final — Sistemas Operativos y Redes**

- **Integrantes:** Camaño, Meira, Bossi
- **Profesor:** José Luis Di Biase
- **Fecha de entrega:** 10 de diciembre de 2026
- **Repositorio:** https://github.com/nicomeiradyj/tp-llm-local

> Las marcas **⚠️ COMPLETAR** indican datos que faltan (resultados de pruebas,
> capturas o detalles del RAG). Borrarlas antes de entregar.

---

## 1. Introducción y objetivo

El objetivo del trabajo es implementar un **asistente de chat con inteligencia
artificial que funcione completamente en una red local**, sin depender de servicios
en internet. El sistema permite que varios usuarios, desde el navegador de su
computadora o celular, conversen con un modelo de lenguaje (LLM) y le hagan
preguntas sobre documentos propios mediante la técnica **RAG** (*Retrieval-Augmented
Generation*, generación aumentada por recuperación).

La consigna original proponía:

| Componente | Propuesta original | Implementación final |
|---|---|---|
| Motor de inferencia | vLLM con un modelo tipo Qwen 9B | **Ollama** (llama.cpp) con **Qwen3.5 2B** cuantizado |
| Modelo de embeddings | bge-m3 | **bge-m3** (vía Ollama) |
| RAG | rag-api + pgvector | **rag-api + pgvector** |
| Aplicación de chat | LibreChat | **LibreChat** |

### 1.1. Por qué se cambió vLLM por Ollama

vLLM está diseñado para servir modelos en **GPU** (placas NVIDIA con CUDA). Ninguno
de los integrantes cuenta con una GPU adecuada: trabajamos en máquinas virtuales
Lubuntu sobre notebooks con procesadores de uso general. Se le propuso al profesor
reemplazar el motor de inferencia, manteniendo el resto de la arquitectura, y la
respuesta fue:

> *"cambien el motor de inferencia de vllm a llama.cpp (que es lo que usa ollama)
> [...] usen un modelo pequeño y cuantizado."*

**Ollama** es un servidor de modelos que usa internamente **llama.cpp**, una
implementación en C/C++ optimizada para CPU. Trabaja con modelos **cuantizados**
(formato GGUF): los pesos del modelo se guardan con menos bits (por ejemplo 4 bits
en lugar de 16), lo que reduce mucho la memoria necesaria y acelera el cálculo en
CPU, a cambio de una pequeña pérdida de precisión.

Como estimación, un modelo de 2.000 millones de parámetros ocupa:

- en 16 bits: 2 × 10⁹ × 2 bytes ≈ **4 GB**
- cuantizado a ~4 bits: 2 × 10⁹ × 0,5 bytes ≈ **1 GB** (más estructuras auxiliares)

---

## 2. Entorno de trabajo

| Elemento | Detalle |
|---|---|
| Hardware (PC de Meira, usada en las pruebas) | AMD Ryzen 7 5700U (8 núcleos), gráficos integrados Radeon, sin GPU dedicada |
| Virtualización | Oracle VirtualBox |
| Sistema operativo de la VM | Lubuntu (Ubuntu 26.04.1 LTS) |
| Recursos de la VM | 6 CPUs virtuales, 3,8 GB de RAM, 60 GB de disco, 4 GB de swap |
| Sistema operativo del host | Windows |
| Contenedores | Docker 29.1.3 + Docker Compose 2.40.3 |
| Control de versiones | Git + GitHub (repositorio privado compartido) |

### 2.1. PC de la exposición

Para la exposición se usará **otra PC, con más memoria RAM**, que la usada en las
pruebas de la sección 7.

| Elemento | Detalle |
|---|---|
| Procesador | **⚠️ COMPLETAR** |
| RAM | **⚠️ COMPLETAR** |
| GPU | **⚠️ COMPLETAR** |
| Sistema operativo del host | **⚠️ COMPLETAR** |
| Recursos asignados a la VM (CPUs, RAM, disco) | **⚠️ COMPLETAR** |
| Versión de Ollama | **⚠️ COMPLETAR** |

**⚠️ COMPLETAR:** hardware de las máquinas de Camaño y Bossi, si se usaron para
alguna prueba.

---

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
 ┌──────────────── VM Lubuntu (modo puente) ────────────────┐      ┌──── Windows (host) ────┐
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

> **Todas las pruebas de esta sección se hicieron en la PC de Meira** (Ryzen 7
> 5700U sin GPU dedicada, VM con 3,8 GB de RAM; ver sección 2). Es la máquina con
> menos recursos del grupo, así que los tiempos y los problemas de memoria
> reflejan el peor caso. En la exposición se usará otra PC con más RAM (sección
> 2.1), donde se esperan respuestas más rápidas y sin cuelgues.
>
> **⚠️ COMPLETAR (opcional):** repetir la prueba de velocidad en la PC de la
> exposición y agregar los resultados para comparar.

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

Consumo medido con `docker stats` en la VM, con el sistema en reposo:

| Proceso | RAM |
|---|---|
| librechat (VM) | ~430 MB |
| chat-mongodb (VM) | ~150 MB |
| rag_api + vectordb (VM) | **⚠️ COMPLETAR** |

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
- La principal limitación es la **concurrencia**: en CPU, varios usuarios a la vez
  se reparten el mismo procesador y cada respuesta tarda más. Para un uso real en un aula, con muchos alumnos, haría falta una
  GPU, y ahí sí tendría sentido volver a vLLM, que está diseñado para atender muchos
  pedidos en paralelo.

**⚠️ COMPLETAR:** ajustar las conclusiones con los resultados de las pruebas de red
y del RAG.

---

## Anexo A: capturas

**Figura 1.** LibreChat respondiendo con el modelo local `qwen3.5:2b`.

![LibreChat respondiendo](capturas/01-librechat-respuesta.png)

**Figura 2.** Advertencia de Safari (iPhone) al entrar por HTTP a una IP de la red
local: el sitio no tiene HTTPS y la Retransmisión privada de iCloud no puede
enrutar direcciones locales (ver sección 5.7).

![Advertencia de Safari](capturas/01-safari-advertencia-http.png)

**Figura 3.** Primer intento de cortar internet en Windows: `route delete 0.0.0.0`
responde "Correcto", pero el ping a 8.8.8.8 sigue funcionando y `Get-NetRoute`
muestra que la ruta por defecto hacia el hotspot (`172.20.10.1`) sigue activa.
Por eso la prueba sin internet de Windows se hizo desactivando el Wi-Fi.

![Ruta por defecto en Windows](capturas/02-windows-ruta-no-se-borra.png)

**Figura 4.** Ollama respondiendo en Windows con el Wi-Fi desactivado (ícono de
"sin conexión" en la barra de tareas): el modelo funciona sin internet.

![Ollama sin internet](capturas/02-ollama-sin-internet.png)

**⚠️ COMPLETAR (opcional):** LibreChat desde el celular con la IP de la VM en la
barra de dirección, `ping` fallando en la VM, `docker stats`, y el RAG con un
documento.

## Anexo B: puesta en marcha

Ver [README.md](../README.md) y [ollama-windows.md](ollama-windows.md).
