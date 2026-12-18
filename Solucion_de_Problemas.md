# Solución de problemas

> Busca el mensaje de error con `Ctrl+F`. Si tu problema no está aquí: **lee el registro** (`docker logs <contenedor> 2>&1 | less` o la salida de tu script) y pide ayuda. En vLLM, la causa es el **primer** error con tipo (`ValueError`, `RuntimeError`…), no la última línea, que suele decir *"See root cause above"*.

**Índice:** [Conexión](#1-conexión-ssh-y-vs-code) · [Python y PyTorch](#2-python-y-pytorch) · [Hugging Face](#3-hugging-face) · [Docker](#4-docker) · [vLLM](#5-vllm) · [Open WebUI](#6-open-webui) · [Windows / portátil](#7-windows-y-el-portátil) · [Scripts](#8-scripts-sh) · [Memoria](#9-memoria-de-la-estación) · [Usuarios y puertos](#10-usuarios-puestos-y-puertos-estación-compartida) · [Repositorio git](#11-repositorio-del-curso-git)

---

## 1. Conexión (SSH y VS Code)

| Síntoma | Causa probable | Solución |
|---|---|---|
| `ssh: connect to host ... port 22: Connection timed out` | IP incorrecta, estación apagada o red que aísla los equipos | Comprueba la IP de la estación; `ping <IP>`; prueba desde el portátil de un compañero. Si nadie llega, avisa (Plan B: red alternativa) |
| `Connection refused` | El servicio SSH no está activo en la estación | Avisa al formador (`sudo systemctl enable --now ssh`) |
| `WARNING: REMOTE HOST IDENTIFICATION HAS CHANGED!` | Esa IP perteneció antes a otro equipo | `ssh-keygen -R <IP>` y vuelve a conectar |
| `package architecture (amd64) does not match system (arm64)` al instalar VS Code en la estación | Has descargado el `.deb` para PCs x64 | Descarga el `.deb` **Arm64** de <https://code.visualstudio.com/download> o usa `sudo bash ~/edge_ai_training/codigo/modulo1/install_vscode.sh` |
| VS Code en la estación: *"You are trying to start Visual Studio Code as a super user"* | Lo has abierto con `sudo` o desde la cuenta de administración | Ábrelo con **tu usuario**, sin `sudo` |
| `Permission denied (publickey,password)` | Usuario o contraseña incorrectos | Entra con **tu** usuario (el que creaste en el módulo 1); la cuenta de administración solo sirve para crear usuarios. Revisa mayúsculas y la distribución del teclado |
| `'ssh' no se reconoce como nombre de un cmdlet` | Falta el cliente OpenSSH en Windows | *Configuración → Aplicaciones → Características opcionales → Cliente OpenSSH* |
| `ssh-copy-id: no se reconoce` | No existe en Windows | Usa la línea con `type ... \| ssh ...` del Módulo 1 |
| VS Code: *"Could not establish connection"* | Igual que los fallos de SSH | Prueba primero `ssh` en PowerShell; si funciona ahí, `F1` → *Remote-SSH: Kill VS Code Server on Host* y reintenta |
| VS Code se queda en *"Downloading VS Code Server"* | La estación no tiene salida a Internet | Avisa. Mientras tanto, trabaja en la terminal SSH con `nano` |
| VS Code pregunta la plataforma | — | Elige **Linux** |

## 2. Python y PyTorch

| Síntoma | Causa probable | Solución |
|---|---|---|
| `ensurepip is not available` al crear el entorno | Falta el paquete del sistema | Avisa (`sudo apt install python3-venv`) |
| `error: externally-managed-environment` | Estás instalando **fuera** del entorno virtual | `source ~/trabajo/.venv/bin/activate` |
| `ModuleNotFoundError: No module named 'openai'` (o `torch`, `transformers`…) | Entorno no activado, o VS Code usa otro intérprete | Activa el entorno; en VS Code `F1` → *Python: Select Interpreter* → `.venv/bin/python` |
| `torch.cuda.is_available()` devuelve `False` | Se instaló el PyTorch sin CUDA | `pip install --force-reinstall torch --index-url https://download.pytorch.org/whl/cu130` |
| Aviso: *"NVIDIA GB10 with CUDA capability sm_121 is not compatible with the current PyTorch installation"* | Versión de PyTorch demasiado antigua para esta GPU | Actualiza PyTorch (línea anterior). Si persiste, usa el contenedor de PyTorch de NVIDIA (ver abajo) |
| `TypeError: ... got an unexpected keyword argument 'dtype'` | Versión antigua de `transformers` | `pip install -U transformers` (o cambia `dtype=` por `torch_dtype=`) |
| `torch.OutOfMemoryError` o el proceso muere (`Killed`) | Sin memoria: otro proceso/servidor la ocupa | `free -h`; cierra scripts; avisa si vLLM está usando demasiada |
| `IndentationError` / `SyntaxError` | Error al editar el código | Revisa la línea indicada: sangría de 4 espacios, paréntesis y comillas cerrados |
| `NameError: name 'xxx' is not defined` | Variable mal escrita o usada antes de crearla | Revisa mayúsculas/minúsculas y el orden |

**Plan B para PyTorch** (contenedor oficial de NVIDIA, con todo instalado):

```bash
docker run --gpus all -it --rm --ipc=host \
  -v $HOME:/workspace -w /workspace \
  -v $HF_HUB_CACHE:/root/.cache/huggingface/hub \
  nvcr.io/nvidia/pytorch:25.11-py3
# dentro del contenedor:
pip install transformers
cd trabajo/modulo2 && python ex2_1_transformers.py
```

## 3. Hugging Face

| Síntoma | Causa probable | Solución |
|---|---|---|
| `RepositoryNotFoundError` / `401 Client Error` / *"is not a valid model identifier"* | **Nombre del modelo mal escrito** (¡también da 401!) o modelo privado | Copia el nombre exacto desde la web: `Organización/Modelo` |
| `GatedRepoError` / `403` / *"You must have access to it and be authenticated"* | Modelo con licencia que no has aceptado, o falta el token | Acepta la licencia en la web del modelo con tu cuenta; `hf auth login`; para vLLM pasa `HF_TOKEN` |
| `PermissionError: [Errno 13]` en `/srv/ia/hf-cache` o `.cache/huggingface` | Ficheros de la caché compartida creados por otro usuario o por un contenedor (root) sin permisos de grupo | Avisa al formador: `sudo setfacl -R -m g:docker:rwX -m d:g:docker:rwX /srv/ia/hf-cache` |
| `download_models.sh` falla con errores de conexión (*Connection refused*, *timed out*) y la red del centro **solo** sale por proxy | El script ignora los proxies a propósito (conexión directa a los servidores públicos) | Relánzalo con el proxy: `USE_PROXY=1 bash ~/edge_ai_training/codigo/modulo1/download_models.sh` |
| `--status` avisa de que *el servicio Docker tiene un proxy configurado* | Las imágenes las descarga el servicio Docker con su propia configuración | Sigue los comandos que muestra el aviso, desde la cuenta de administración (reinicia Docker) |
| La descarga es muy lenta o se corta | Red saturada | Mira el estado con `bash ~/edge_ai_training/codigo/modulo1/download_models.sh --status`; si se cortó, relánzalo sin opciones (continúa donde se quedó). Mientras tanto, usa un modelo que ya esté completo |
| `download_models.sh --status` muestra un modelo «a medias» | La descarga se interrumpió | Relanza `download_models.sh` (sin opciones) |
| `download_models.sh`: *"Ya hay una descarga en marcha"* | Otra persona de tu estación ya la lanzó | Nada que hacer: es la misma caché para todos. Sigue con `--status` |
| vLLM tarda mucho en arrancar y el registro muestra *Downloading* | El modelo aún no estaba en la caché y lo está descargando vLLM | Espera, o comprueba con `--status` si la descarga en segundo plano va por ese modelo |
| Sin Internet | — | `export HF_HUB_OFFLINE=1` (Python) o `HF_HUB_OFFLINE=1 bash start_vllm.sh` |

## 4. Docker

| Síntoma | Causa probable | Solución |
|---|---|---|
| `permission denied while trying to connect to the Docker daemon socket` | El usuario no está en el grupo `docker` | Desde la cuenta de administración: `sudo bash ~/edge_ai_training/codigo/modulo1/create_user.sh <usuario> <puesto>` (vuelve a aplicar el grupo) y volver a entrar |
| `could not select device driver "" with capabilities: [[gpu]]` | Docker no está configurado para la GPU | Avisa (`sudo nvidia-ctk runtime configure --runtime=docker && sudo systemctl restart docker`) |
| `Bind for 0.0.0.0:800X failed: port is already allocated` | Otra persona (u otro contenedor) ya usa ese puerto | `docker ps` (columna PORTS); comprueba tu puesto (`echo $SEAT $VLLM_PORT`); ¿habéis elegido el mismo puesto? |
| `Conflict. The container name "/vllm-<usuario>" is already in use` | Ya tienes un contenedor con ese nombre (aunque esté parado) | `docker rm -f $VLLM_CONTAINER` (solo el **tuyo**) |
| `exec format error` | La imagen no es para ARM64 | Usa imágenes con soporte `arm64` (las del curso lo tienen) |
| `unauthorized` / `denied` al descargar de `nvcr.io` | Se requiere iniciar sesión en NGC | Avisa (`docker login nvcr.io`, usuario `$oauthtoken`, contraseña = clave de API de NGC) |
| `no space left on device` | Disco lleno | `df -h`; `docker system prune` (borra lo que no se usa); revisar modelos en `/srv/ia/hf-cache` (avisa antes de borrar: son compartidos) |

## 5. vLLM

| Síntoma (en los errores que lista el script o en `less ~/$VLLM_CONTAINER.log`) | Causa probable | Solución |
|---|---|---|
| *"Ya hay un servicio respondiendo en el puerto ..."* (aviso del script) | Otro servidor usa tu puerto aunque no aparezca en `docker ps` (por ejemplo, un servicio de Kubernetes de la estación) | Avisa al formador; mientras, usa otro puerto: `VLLM_PORT=8005 bash ...start_vllm.sh` |
| `PicklingError: Can't pickle <function launcher ...>` al usar `QUANTIZATION=fp8` | Fallo conocido de PyTorch en esta imagen de vLLM al guardar la caché de compilación ([pytorch#180911](https://github.com/pytorch/pytorch/issues/180911)) | Actualiza el repositorio (`git pull`): con `QUANTIZATION`, `start_vllm.sh` ya arranca sin compilar (`--enforce-eager`), que evita el fallo. Si ves muchos avisos `_pickle.PicklingError` seguidos y no termina de arrancar, es que se lanzó con `ENFORCE_EAGER=0` |
| *"No hay memoria suficiente: vLLM necesita ~N GB"* (aviso del script) o *"Free memory on device ... is less than desired GPU memory utilization"* | Otros servidores o programas ocupan la memoria compartida | `free -h` y `docker ps`: para lo que no uses, o pide menos con `GPU_MEM=0.2` |
| *"Free memory on device (...) is less than desired GPU memory utilization"* | Otro proceso ocupa memoria **o** la caché de disco de Linux no se ha liberado | `docker ps` (¿cuántos servidores hay?); cierra scripts de Python; pide al formador `sudo sh -c 'sync; echo 3 > /proc/sys/vm/drop_caches'`; o baja `GPU_MEM=0.25` |
| *"User-specified max_model_len (...) is greater than the derived max_model_len"* | Contexto mayor que el que admite el modelo | Baja `MAX_CONTEXT` (Qwen2.5-7B admite hasta 32768) |
| *"... KV cache is needed, which is larger than the available KV cache memory"* | No cabe el contexto pedido en la memoria reservada | Sube `GPU_MEM` (con cuidado) o baja `MAX_CONTEXT` |
| *"Failed to infer device type"* / *"No CUDA GPUs are available"* | El contenedor no ve la GPU | Falta `--gpus all` en `docker run` |
| El registro dice *"Application startup complete"* pero `curl localhost:$VLLM_PORT` falla | El puerto no está publicado | Falta `-p <tu_puerto>:8000`; compruébalo en la columna PORTS de `docker ps` |
| El contenedor tarda > 5 min en arrancar | Primera compilación del modelo (normal) | Espera y mira `docker logs -f $VLLM_CONTAINER`. Para arrancar más rápido en pruebas: añade `--enforce-eager` |
| Error 404 *"The model `xxx` does not exist"* al hacer una petición | El nombre del modelo de la petición no coincide con el servido | Consulta `curl localhost:$VLLM_PORT/v1/models` y usa ese `id` |
| Error 400 *"maximum context length is ... tokens"* | Pregunta + historial + respuesta superan el contexto | Recorta el texto, empieza un chat nuevo o relanza con más `MAX_CONTEXT` |
| Error 400 *"\"auto\" tool choice requires --enable-auto-tool-choice and --tool-call-parser"* | Servidor lanzado sin soporte de herramientas | Relanza con la configuración por defecto de `start_vllm.sh` (incluye `hermes`) |
| Error 401 *"Unauthorized"* | El servidor se lanzó con `API_KEY` | Usa la misma clave: `export VLLM_API_KEY=...` (Python) o `-H "Authorization: Bearer ..."` (curl) |

## 6. Open WebUI

| Síntoma | Causa probable | Solución |
|---|---|---|
| No aparece ningún modelo en el selector | URL de vLLM con `localhost`, vLLM parado o clave incorrecta | `docker exec $WEB_CONTAINER curl -s http://host.docker.internal:$VLLM_PORT/v1/models`; corrige en *Panel de administración → Configuración → Conexiones* |
| He cambiado el script y relanzado, pero sigue con la configuración antigua | Open WebUI **guarda** la configuración en su volumen la primera vez | Cambia la configuración desde la interfaz de administración, o `bash stop_openwebui.sh --delete` y relanza |
| *"Activación de cuenta pendiente"* | Es lo normal para las cuentas nuevas | El administrador/a activa la cuenta en *Panel de administración → Usuarios* |
| Nadie recuerda la contraseña de administración | — | `bash stop_openwebui.sh --delete` y empezar de nuevo (se pierden chats y documentos) |
| La página no carga desde el portátil (pero `curl localhost:$WEB_PORT` funciona en la estación) | La red bloquea ese puerto (¿solo se abrió el 3000 y tú usas el 3001?) | Túnel con tu puerto: `ssh -L 3001:localhost:3001 <usuario>@<IP>` y abre `http://localhost:3001` |
| Error o espera larga al subir un documento | Descargando el modelo de *embeddings* (primera vez, necesita Internet) | `docker logs -f $WEB_CONTAINER` y espera |
| `ex3_1_start_openwebui.sh` dice *"sigue arrancando en segundo plano"* | El primer arranque es lento: Open WebUI está descargando su modelo de *embeddings* | No lo relances: espera y comprueba con `curl -s localhost:$WEB_PORT/health`. El progreso, en `docker logs -f $WEB_CONTAINER` |
| `ex3_1_start_openwebui.sh` dice *"se reinicia una y otra vez"* | Open WebUI falla al arrancar (a menudo, descarga del modelo de *embeddings* interrumpida por la red) | Mira el registro (`docker logs --tail 30 $WEB_CONTAINER`). Si es la red, espera un poco y relanza el script: la descarga continúa donde se quedó |
| El modelo ignora el documento | El documento no está adjunto al chat | Adjunta el fichero o selecciona la colección con `#` antes de preguntar |
| Error de contexto máximo en una conversación larga | Demasiado historial o documentos | Chat nuevo; o relanzar vLLM con `MAX_CONTEXT=32768` |

## 7. Windows y el portátil

| Síntoma | Causa | Solución |
|---|---|---|
| `curl -d '{...}'` falla con errores raros en PowerShell | En Windows PowerShell, `curl` es un alias de `Invoke-WebRequest` | Usa `curl.exe` con el JSON en un fichero (`-d "@request.json"`) o `Invoke-RestMethod` (ver `test_api.ps1`) |
| *"la ejecución de scripts está deshabilitada en este sistema"* | Política de ejecución de PowerShell | `powershell -ExecutionPolicy Bypass -File .\test_api.ps1 -Station <IP>` |
| Las tildes salen mal (`Ã¡`) | Codificación de la consola | `[Console]::OutputEncoding = [Text.Encoding]::UTF8` |
| El navegador no abre `http://<IP>:<puerto>` | Proxy del navegador o red | Prueba en otro navegador/ventana privada; prueba el túnel SSH |

## 8. Scripts `.sh`

| Síntoma | Causa | Solución |
|---|---|---|
| `/usr/bin/env: 'bash\r': No such file or directory` o `$'\r': command not found` | El fichero tiene finales de línea de Windows (se editó o copió desde Windows) | `sed -i 's/\r$//' fichero.sh` (en VS Code: abajo a la derecha, cambiar `CRLF` por `LF`) |
| `Permission denied` al hacer `./script.sh` | El fichero no tiene permiso de ejecución | Ejecútalo con `bash script.sh` (o `chmod +x script.sh`) |
| `docker: invalid reference format` | Una variable del script está vacía o con espacios | Revisa los valores (p. ej. el nombre del modelo o el puerto) |

## 9. Memoria de la estación

La ZGX Nano tiene **128 GB compartidos** entre CPU y GPU. Si se agota, **toda la estación** se vuelve lenta o deja de responder.

- Vigila con `free -h` (columna `available`).
- Como máximo **2 servidores vLLM por estación** con `GPU_MEM=0.3` (≈ 38 GB cada uno) dejan espacio para el sistema y los scripts. El script de lanzamiento impide un tercero.
- No dejes scripts de `transformers` abiertos (cada uno carga su copia del modelo).
- Si la estación va muy lenta: entra por SSH y para **tu** servidor (`docker rm -f $VLLM_CONTAINER`); mira con `docker ps` y `htop` si hay otros procesos pesados y avisa a sus dueños. Si no responde en absoluto, avisa al formador.
- Si vLLM no arranca por "memoria libre insuficiente" aunque `free -h` muestre mucha en `buff/cache`:
  ```bash
  sudo sh -c 'sync; echo 3 > /proc/sys/vm/drop_caches'
  ```

## 10. Usuarios, puestos y puertos (estación compartida)

| Síntoma | Causa probable | Solución |
|---|---|---|
| `create_user.sh`: *"El puesto N ya pertenece a ..."* | Otra persona ya eligió ese puesto | Elige otro libre (`cat /srv/ia/seats/*`) |
| `create_user.sh`: *"... is not in the sudoers file"* | La cuenta con la que lo ejecutas no es administradora | Ejecútalo desde la cuenta de administración de la estación (`ssh <cuenta_admin>@<IP>`) |
| `echo $SEAT` no muestra nada | La terminal se abrió antes de configurar el puesto | `source ~/.zgx_course` (o cierra y abre la terminal) |
| Los scripts usan el puerto 8000 aunque soy del puesto 2 | Igual que el anterior: no se ha cargado `~/.zgx_course` | `source ~/.zgx_course`; comprueba `grep curso_ia ~/.bashrc` |
| Lanzo vLLM: *"El puerto 800X ya está en uso"* | Dos usuarios con el mismo puesto, o un contenedor antiguo | `docker ps`; si el contenedor es tuyo con otro nombre, bórralo; si no, cambia de puesto (`configure_seat.sh`) |
| Lanzo vLLM: *"Ya hay 2 servidores vLLM en esta estación"* | Límite de memoria compartida | Usa el de un compañero/a: `export VLLM_URL=http://localhost:<su_puerto>/v1` |
| `docker: permission denied` justo después de crear el usuario | La sesión se abrió antes de añadirte al grupo `docker` | Sal (`exit`) y vuelve a entrar. En VS Code: `F1` → *Remote-SSH: Kill VS Code Server on Host* y reconecta. `diagnostics.sh` te dice si es esto |
| `docker: permission denied` aunque has vuelto a entrar | Tu usuario no está en el grupo `docker` (`id -nG` no lo muestra) | Desde la cuenta de administración: `sudo bash ~/edge_ai_training/codigo/modulo1/create_user.sh <tu_usuario> <tu_puesto>` (vuelve a aplicar el grupo y lo comprueba) |
| He parado sin querer el servidor de mi compañero/a | Se usó un nombre de contenedor que no era el propio | Avísale; que lo relance con `start_vllm.sh`. Usa siempre `$VLLM_CONTAINER` / `$WEB_CONTAINER` |
| Mi compañero/a no ve mi Open WebUI desde su portátil | La red solo permite algunos puertos | Prueba `http://<IP>:<tu WEB_PORT>` desde tu portátil; si falla, túnel SSH o avisa (hay que abrir 3000-3003 y 8000-8003) |
| No encuentro los ficheros de mi compañero/a | Cada usuario tiene su carpeta privada | Compartid por `scp`, correo o una carpeta del portátil; las carpetas de usuario no son visibles entre sí |

## 11. Repositorio del curso (git)

| Síntoma | Causa probable | Solución |
|---|---|---|
| `git: command not found` en la estación | Git no viene instalado en la estación | Usa el ZIP (módulo 1, paso 2). Después, `create_user.sh` instala git y ya podrás usarlo con tu usuario |
| `bash: .../create_user.sh: No such file or directory` | El repositorio no está en la carpeta personal de la cuenta de administración, o quedó con otro nombre (`edge_ai_training-main` si vino de un ZIP) | `ls ~`; descárgalo (módulo 1, paso 2) o renómbralo: `mv ~/edge_ai_training-main ~/edge_ai_training` |
| `git clone`: *"destination path 'edge_ai_training' already exists"* | Tu compañero/a ya lo descargó con la misma cuenta | No pasa nada: sigue con el paso siguiente |
| `git pull`: *"Your local changes to the following files would be overwritten"* | Has editado ficheros dentro de la carpeta del repositorio | `git stash` y `git pull` (tus cambios quedan guardados; `git stash pop` para recuperarlos). Mejor: trabaja en `~/trabajo`, no dentro del repositorio |
| `git pull`: *"Already up to date"* pero no veo las soluciones | El formador aún no las ha publicado | Espera al aviso y repite `git pull` |
| `git clone`: *"Authentication failed"* o pide usuario y contraseña | El repositorio no es público o la URL es incorrecta | Copia la URL exacta de la página del repositorio |
| No veo las soluciones en `~/edge_ai_training/soluciones` | No has hecho `git pull` con tu usuario, o tu copia vino de un ZIP (sin historial git) | `cd ~/edge_ai_training && git pull`. Si vino de un ZIP, descarga la solución desde la web del repositorio |
| Un `.sh` copiado desde Windows falla con `$'\r': command not found` | Finales de línea de Windows (CRLF) | `sed -i 's/\r$//' fichero.sh` (el repositorio ya los fuerza a LF; pasa si los editas en Windows sin cuidado) |
