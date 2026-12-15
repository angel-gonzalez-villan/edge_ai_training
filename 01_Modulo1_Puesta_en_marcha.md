# Módulo 1 — Arquitectura y puesta en marcha

**Al terminar este módulo sabrás:** crear tu usuario en la estación y conectarte por SSH y con VS Code, comprobar el estado del hardware y crear tu propio entorno de Python con aceleración por GPU.

> 📋 Necesitas la **IP de tu estación** y el **usuario y la contraseña de su cuenta de administración** (se dan al empezar). En esta guía usamos `192.168.1.101` como IP de ejemplo y `<cuenta_admin>` en lugar del nombre de esa cuenta: **sustitúyelos por los de tu estación**.
>
> La estación está recién instalada: en este módulo descargarás en ella el repositorio del curso y la dejarás lista para trabajar.

---

## ¿Cómo vamos a compartir la estación?

Lo habitual es que **dos personas compartan cada estación**. Cada usuario de Linux tiene **su carpeta, su entorno de Python, sus servidores y sus puertos**, de modo que el trabajo de cada persona es independiente.

| Situación | Usuarios a crear | Puestos |
|---|---|---|
| **Dos personas, dos portátiles** | **Uno cada persona** (p. ej. `ana` y `luis`) | `ana` → puesto **1** · `luis` → puesto **2** |
| **Dos personas, un solo portátil** | **Uno para la pareja** (p. ej. `ana_luis`) | puesto **1** (os turnáis al teclado) |
| Tres o cuatro personas | Uno por portátil | puestos 1, 2, 3, 4 |

El **puesto** decide tus puertos. Así, si los dos lanzáis un servidor, **no chocan**:

| Puesto | Tu API de vLLM | Tu Open WebUI | Tus contenedores |
|---|---|---|---|
| 1 | `8000` | `3000` | `vllm-<usuario>` · `open-webui-<usuario>` |
| 2 | `8001` | `3001` | `vllm-<usuario>` · `open-webui-<usuario>` |
| 3 | `8002` | `3002` | ídem |
| 4 | `8003` | `3003` | ídem |

> ⚠️ **Acordad los puestos en voz alta antes de empezar**: el script no os dejará repetir puesto en la misma estación.

---

## Práctica 1.1 — Tu usuario y la conexión

### Paso 1: entrar con la cuenta de administración

En tu portátil abre **PowerShell** (Windows) o **Terminal** (macOS/Linux):

```powershell
ssh <cuenta_admin>@192.168.1.101
```

- La primera vez pregunta si confías en el equipo (*Are you sure you want to continue connecting*): escribe `yes`.
- Escribe la contraseña de la cuenta de administración (**no se ve nada mientras escribes**; es normal).

Compruébalo:

```bash
hostname        # nombre de la estación (p. ej. zgx-01)
whoami          # el nombre de la cuenta de administración
uname -m        # aarch64  -> procesador ARM de 64 bits
```

### Paso 2: descargar el repositorio del curso en la estación

El repositorio que estás leyendo en el navegador contiene los scripts que vas a necesitar. Descárgalo en la carpeta personal de la cuenta de administración:

```bash
cd ~
git clone https://github.com/angel-gonzalez-villan/edge_ai_training
ls ~/edge_ai_training          # README.md, codigo, 01_Modulo1_..., etc.
```

- Si responde `destination path 'edge_ai_training' already exists`, tu compañero/a ya lo ha descargado con esta cuenta: continúa con el paso 3.
- Si `git` no está instalado o la estación no llega al repositorio, usa el **ZIP**: en la página del repositorio, **Code → Download ZIP**, y súbelo desde el portátil (o arrástralo al explorador de VS Code si ya estás conectado a la estación):
  ```powershell
  scp $HOME\Downloads\edge_ai_training-main.zip <cuenta_admin>@192.168.1.101:~
  ```
  Y en la estación, descomprímelo con el nombre que esperan los scripts:
  ```bash
  cd ~
  python3 -m zipfile -e edge_ai_training-main.zip . && mv edge_ai_training-main edge_ai_training
  ```

### Paso 3: crear tu usuario y elegir puesto

Sustituye `ana` por tu nombre (minúsculas, sin espacios ni tildes) y `1` por tu puesto:

```bash
sudo bash ~/edge_ai_training/codigo/modulo1/create_user.sh ana 1
```

- `sudo` pide la contraseña de la cuenta de administración.
- La primera vez en cada estación tarda algo más: instala los paquetes del sistema que falten y crea las carpetas compartidas del curso.
- Después te pide **la contraseña de tu nuevo usuario** dos veces. **Apúntala.**
- Al terminar verás un resumen con **tus puertos**.

Tu compañero/a hace lo mismo con su nombre y **otro puesto** (`sudo bash ~/edge_ai_training/codigo/modulo1/create_user.sh luis 2`). Si compartís portátil, cread solo uno (`ana_luis 1`).

> ¿Qué ha hecho el script? Crea el usuario y le da acceso a Docker y a la GPU; guarda tu configuración de puesto en `~/.zgx_course`; deja **tu propia copia del repositorio** en `~/edge_ai_training` (ahí recibirás las soluciones con `git pull`) y copia el código de los ejercicios a `~/trabajo`, que es donde trabajarás.

Sal de la cuenta de administración: `exit`. **A partir de ahora entra siempre con tu usuario.**

### Paso 4: entrar con tu usuario

```powershell
ssh ana@192.168.1.101
```

```bash
whoami                       # ana
echo $SEAT $VLLM_PORT $WEB_PORT    # p. ej.: 1 8000 3000
ls ~/edge_ai_training        # tu copia del repositorio del curso
ls ~/trabajo                 # modulo1 ... modulo4, requirements.txt
docker ps                    # sin error de permisos = tu usuario puede usar Docker
```

> Si `docker ps` dice *permission denied*, sal (`exit`) y vuelve a entrar. Si sigue igual, ejecuta `bash ~/edge_ai_training/codigo/modulo1/diagnostics.sh`: en la sección DOCKER te dice qué pasa.

### Paso 5: poner a descargar modelos e imágenes (en segundo plano)

La estación viene vacía: hay que descargar los modelos (unos 25 GB) y las imágenes Docker de vLLM y de Open WebUI. **Una persona por estación** lanza la descarga nada más tener su usuario:

```bash
bash ~/edge_ai_training/codigo/modulo1/download_models.sh
```

La descarga sigue sola aunque cierres la terminal, así que puedes seguir con el módulo. Para ver cómo va, en cualquier momento y desde cualquier usuario de la estación:

```bash
bash ~/edge_ai_training/codigo/modulo1/download_models.sh --status
```

```
  ✅ completo   Qwen/Qwen2.5-1.5B-Instruct       3.1 / ~3.1  GB   (módulo 2 (transformers))
  ⬇️  bajando    nvcr.io/nvidia/vllm:26.05-py3                (imagen Docker · módulos 2-4 (servidor vLLM))
  ·  pendiente  Qwen/Qwen2.5-7B-Instruct         0.0 / ~15.2 GB   (módulos 2-4 (vLLM))
```

Se descarga en el orden en que se necesita y **sin pasar por proxies corporativos**: se conecta directamente con los servidores públicos (si el servicio Docker de la estación tiene un proxy configurado, `--status` lo avisa y explica cómo quitarlo). Si se corta (red, reinicio…), vuelve a lanzarlo: continúa donde se quedó. El modelo con licencia (Gemma) solo se descarga si has hecho `hf auth login` (lo haremos en el módulo 2; puedes relanzarlo después).

### Paso 6: entrar sin contraseña (clave SSH)

Si no generaste la clave en la preparación previa: `ssh-keygen -t ed25519` (Enter a todo).

Copia tu clave **pública** a **tu usuario** de la estación:

- **Windows (PowerShell):**
  ```powershell
  type $env:USERPROFILE\.ssh\id_ed25519.pub | ssh ana@192.168.1.101 "mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys"
  ```
  > En Windows no existe el comando `ssh-copy-id`; esta línea hace lo mismo.
- **macOS / Linux:**
  ```bash
  ssh-copy-id ana@192.168.1.101
  ```

Prueba de nuevo `ssh ana@192.168.1.101`: ya **no debe pedir contraseña**.

### Paso 7: VS Code conectado a la estación

1. Abre VS Code → `F1` → escribe **Remote-SSH: Connect to Host...** → `ana@192.168.1.101` (tu usuario).
2. Si pregunta la plataforma, elige **Linux**.
3. La primera vez tarda 1-2 minutos (instala un pequeño servidor en la estación). Abajo a la izquierda verás `SSH: 192.168.1.101`.
4. *File → Open Folder* → `/home/ana/trabajo` → OK.
5. Abre una terminal integrada: *Terminal → New Terminal* (`Ctrl+ñ` o ``Ctrl+` ``). **Esa terminal está en la estación, con tu usuario.**

> La estación es **ARM64** (`aarch64`), pero con Remote-SSH no tienes que hacer nada especial: VS Code detecta la arquitectura e instala en la estación su servidor para ARM64.

#### ¿Trabajas sentado delante de la estación? VS Code en la ZGX Nano

Si usas la estación directamente (con monitor, teclado y escritorio de Ubuntu) en lugar de tu portátil, instala VS Code **en la estación**. Se hace una vez por estación y necesita la cuenta de administración (`sudo`).

**Opción A: a mano, desde la página de descargas**

1. En el navegador de la estación, abre <https://code.visualstudio.com/download>.
2. En la columna de **Linux**, bajo el icono de Debian/Ubuntu, pulsa **.deb → Arm64**.
   > ⚠️ El botón grande ".deb" es para PCs **x64**: en la estación falla con *"package architecture (amd64) does not match system (arm64)"*. Tiene que ser el de **Arm64** (el fichero se llama `code_<versión>_arm64.deb`).
3. Instálalo desde una terminal con la cuenta de administración:
   ```bash
   sudo apt install ~/Descargas/code_*_arm64.deb      # ~/Downloads si el escritorio está en inglés
   ```
   Si pregunta si añadir el repositorio de Microsoft, responde **Sí**: así VS Code se actualiza con el resto del sistema.

**Opción B: con el script del curso** (hace lo mismo: descarga el `.deb` Arm64 y lo instala)

```bash
sudo bash ~/edge_ai_training/codigo/modulo1/install_vscode.sh
```

Después, con **tu usuario**: ábrelo desde el menú de aplicaciones (o `code ~/trabajo` en una terminal del escritorio), instala la extensión **Python** (`Ctrl+Shift+X`) y selecciona el intérprete `~/trabajo/.venv/bin/python`.

✅ **Comprobación:** tienes una terminal en la estación con **tu usuario** y `echo $SEAT` muestra tu puesto.

---

## Práctica 1.2 — Diagnóstico del sistema

Ejecuta el script de diagnóstico (no modifica nada):

```bash
bash ~/edge_ai_training/codigo/modulo1/diagnostics.sh
```

Y explora estas herramientas:

| Comando | Qué muestra | Salir |
|---|---|---|
| `nvidia-smi` | La GPU, su temperatura, consumo y procesos que la usan | — |
| `watch -n 1 nvidia-smi` | Lo mismo, actualizado cada segundo | `Ctrl+C` |
| `free -h` | Memoria total, usada y **disponible** (`available`) | — |
| `htop` | Procesos (de **todos** los usuarios), uso de cada núcleo y memoria | `q` |
| `df -h /` | Espacio libre en disco | — |
| `who` | Quién está conectado a la estación | — |
| `nvtop` (si está instalado) | Monitor gráfico de la GPU | `q` |

**Para pensar:**

1. ¿Cuántos núcleos de CPU tiene la estación? ¿Cuánta memoria total?
2. En `nvidia-smi`, ¿qué aparece en la columna de uso de memoria? ¿Por qué crees que ocurre?
3. ¿Qué modelos de IA hay ya descargados (última sección del diagnóstico)? ¿Y qué puestos están ocupados?

> 💡 La ZGX Nano tiene **memoria unificada**: CPU y GPU comparten los mismos 128 GB, y **todos los usuarios comparten esa memoria**. Por eso `nvidia-smi` suele mostrar *Not Supported* en la memoria. Para saber cuánta queda, usa **`free -h`** (columna `available`).

---

## Práctica 1.3 — Tu entorno de Python

Tu usuario ya tiene su carpeta `~/trabajo` con el código. Vamos a crear un **entorno virtual** (una "caja" de Python con sus librerías) dentro de ella.

### Paso 1: crear y activar el entorno virtual

```bash
cd ~/trabajo
python3 -m venv .venv
source .venv/bin/activate
```

El inicio de la línea muestra ahora `(.venv)`: el entorno está **activo**. Cada vez que abras una terminal nueva tendrás que volver a activarlo:

```bash
source ~/trabajo/.venv/bin/activate
```

### Paso 2: instalar las librerías

```bash
pip install -U pip
pip install torch --index-url https://download.pytorch.org/whl/cu130
pip install -r requirements.txt
```

> 💡 La línea de `torch` usa un índice especial: la versión de PyTorch compilada para **CUDA 13 y procesadores ARM**. Sin `--index-url` se instalaría una versión que **no usa la GPU**.
>
> La primera persona de la estación tarda unos minutos (PyTorch ocupa varios GB). Los paquetes quedan en una **caché compartida** (`/srv/ia/pip-cache`), así que a la segunda persona le tarda mucho menos.

Comprobación rápida:

```bash
python -c "import torch; print(torch.__version__, torch.cuda.is_available(), torch.cuda.get_device_name(0))"
```

Debe terminar en `True NVIDIA GB10` (o similar).

### Paso 3: Ejercicio 1.1 — Chequeo de la estación en Python

```bash
cd ~/trabajo/modulo1
python ex1_environment.py
```

Verás varias líneas `PENDIENTE`. Abre `ex1_environment.py` (en VS Code o con `nano ex1_environment.py`) y completa los **TODO 1 a 4**. Ejecuta el script después de cada cambio.

- ⭐ **TODO 5 (opcional):** compara la velocidad de la CPU y la GPU multiplicando matrices. ¿Cuántas veces más rápida es la GPU?

> En VS Code, para que reconozca las librerías: `F1` → **Python: Select Interpreter** → elige `~/trabajo/.venv/bin/python`.

✅ **Comprobación:** `ex1_environment.py` muestra `cuda_available: True` y el nombre de la GPU.

---

## Para recordar

- Entra siempre con **tu usuario**: `ssh <tu_usuario>@<IP>`. La cuenta de administración solo sirve para crear usuarios.
- Tu copia del repositorio está en `~/edge_ai_training`; para recibir las soluciones: `cd ~/edge_ai_training && git pull`.
- Tu **puesto** fija tus puertos: `echo $SEAT $VLLM_PORT $WEB_PORT`. Para cambiarlo: `bash ~/edge_ai_training/codigo/modulo1/configure_seat.sh <n>` y `source ~/.zgx_course`.
- **Memoria unificada y compartida**: vigílala con `free -h`.
- Antes de trabajar en Python: `cd ~/trabajo` y `source .venv/bin/activate`.
- ¿Están los modelos? `bash ~/edge_ai_training/codigo/modulo1/download_models.sh --status`.
- ¿Algo falla? Mira [Solucion_de_Problemas.md](Solucion_de_Problemas.md).
