# Referencia de comandos — HP ZGX Nano

## Usuarios y puestos (compartir la estación)

| Acción | Comando |
|---|---|
| Crear tu usuario (una vez, desde la cuenta de administración) | `sudo bash ~/edge_ai_training/codigo/modulo1/create_user.sh <usuario> <puesto>` |
| Ver tu puesto y tus puertos | `echo $SEAT $VLLM_PORT $WEB_PORT` |
| Cambiar de puesto | `bash ~/edge_ai_training/codigo/modulo1/configure_seat.sh <n>` y `source ~/.zgx_course` |
| Instalar VS Code **en la estación** (ARM64; solo si trabajas delante de ella) | `sudo bash ~/edge_ai_training/codigo/modulo1/install_vscode.sh` o el `.deb` **Arm64** de code.visualstudio.com/download: `sudo apt install ./code_*_arm64.deb` |
| Dejar la estación como antes del curso (al final, una vez por estación, desde la cuenta de administración) | `sudo bash ~/edge_ai_training/codigo/modulo1/cleanup_station.sh` (`--keep-models` conserva modelos e imágenes) |
| Ver puestos ocupados | `ls /srv/ia/seats; cat /srv/ia/seats/*` |
| Quién está conectado | `who` |

| Puesto | vLLM | Open WebUI | Contenedores |
|---|---|---|---|
| 1 | 8000 | 3000 | `vllm-<usuario>` · `open-webui-<usuario>` |
| 2 | 8001 | 3001 | ídem |
| 3 | 8002 | 3002 | ídem |
| 4 | 8003 | 3003 | ídem |

> Dos personas con dos portátiles → **un usuario cada una**. Una pareja con un solo portátil → **un usuario** para las dos. Máximo **2 servidores vLLM** por estación.

## Repositorio del curso (en la estación)

| Acción | Comando |
|---|---|
| Descargarlo la primera vez (cuenta de administración, módulo 1) | `cd ~ && git clone https://github.com/angel-gonzalez-villan/edge_ai_training` |
| Sin git: ZIP subido a la estación | `python3 -m zipfile -e edge_ai_training-main.zip . && mv edge_ai_training-main edge_ai_training` |
| Tu copia (la crea `create_user.sh`) | `~/edge_ai_training` |
| Recibir soluciones y correcciones | `cd ~/edge_ai_training && git pull` |
| `git pull` se queja de cambios locales | `git stash` y después `git pull` |
| En el portátil | No hace falta descargarlo: las guías se leen en el navegador |

## Conexión (desde el portátil)

| Acción | Comando |
|---|---|
| Entrar en la estación | `ssh <usuario>@<IP>` |
| Salir | `exit` |
| Crear clave SSH | `ssh-keygen -t ed25519` |
| Copiar clave (Windows) | `type $env:USERPROFILE\.ssh\id_ed25519.pub \| ssh <usuario>@<IP> "mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys"` |
| Copiar clave (macOS/Linux) | `ssh-copy-id <usuario>@<IP>` |
| Copiar fichero estación → portátil | `scp <usuario>@<IP>:~/ruta/fichero .` |
| Copiar fichero portátil → estación | `scp fichero <usuario>@<IP>:~/trabajo/` |
| Túnel (si la red bloquea los puertos; usa TUS puertos) | `ssh -L 8001:localhost:8001 -L 3001:localhost:3001 <usuario>@<IP>` |

## Mi espacio de trabajo (en la estación)

```bash
cd ~/trabajo
source .venv/bin/activate        # activar entorno   ->  (.venv) al inicio de la línea
deactivate                        # desactivar
source ~/.zgx_course                # recargar tu configuración de puesto
```

## Linux básico

| Comando | Para qué |
|---|---|
| `pwd` / `ls -l` / `cd carpeta` / `cd ..` | Dónde estoy / qué hay / moverse |
| `cat f.txt` / `less f.txt` (salir: `q`) | Ver un fichero |
| `nano f.txt` (guardar `Ctrl+O`, salir `Ctrl+X`) | Editar un fichero |
| `cp -r origen destino` / `mv` / `rm` | Copiar / mover / borrar |
| `Ctrl+C` | Interrumpir el programa en marcha |
| `↑` / `Tab` | Comando anterior / autocompletar |

## Monitorización

| Comando | Muestra |
|---|---|
| `bash ~/edge_ai_training/codigo/modulo1/diagnostics.sh` | Resumen completo de la estación |
| `nvidia-smi` / `watch -n 1 nvidia-smi` | GPU (la memoria sale "Not Supported": es normal) |
| `free -h` | Memoria (mira `available`) |
| `htop` (salir: `q`) | Procesos y CPU |
| `df -h /` | Disco libre |
| `hostname -I` | IP de la estación |

## Python y Hugging Face

| Comando | Para qué |
|---|---|
| `python3 -m venv .venv` | Crear entorno virtual |
| `pip install torch --index-url https://download.pytorch.org/whl/cu130` | PyTorch con GPU (ARM + CUDA 13) |
| `pip install -r requirements.txt` | Librerías del curso |
| `python -c "import torch; print(torch.cuda.is_available())"` | ¿Ve PyTorch la GPU? |
| `hf auth login` / `hf auth whoami` / `hf auth logout` | Sesión de Hugging Face |
| `hf download Qwen/Qwen2.5-3B-Instruct` | Descargar un modelo a la caché |
| `bash ~/edge_ai_training/codigo/modulo1/download_models.sh` | Descargar los modelos del curso en segundo plano |
| `bash ~/edge_ai_training/codigo/modulo1/download_models.sh --status` | ¿Cómo va la descarga? (`--stop` para detenerla) |
| `ls $HF_HUB_CACHE` | Modelos descargados (caché compartida de la estación) |

## Docker

| Comando | Para qué |
|---|---|
| `docker ps` | Contenedores en marcha (columna PORTS = puertos publicados) |
| `docker ps -a` | También los parados |
| `docker logs <nombre> 2>&1 \| less` | Registro completo (**aquí están los errores**; `/Error` para buscar, `q` salir) |
| `docker logs --tail 150 <nombre>` | Últimas 150 líneas del registro |
| `docker logs -f <nombre>` | Registro en directo (`Ctrl+C` para dejar de mirar) |
| `docker stop <nombre>` / `docker start <nombre>` | Parar / arrancar |
| `docker rm -f <nombre>` | Parar y eliminar |
| `docker exec <nombre> <comando>` | Ejecutar un comando dentro del contenedor |
| `docker images` / `docker volume ls` | Imágenes / volúmenes de datos |

## vLLM (TU servidor del modelo: puerto $VLLM_PORT, contenedor $VLLM_CONTAINER)

```bash
bash ~/edge_ai_training/soluciones/modulo2/start_vllm.sh                         # modelo por defecto (Qwen2.5-7B)
MODEL=Qwen/Qwen2.5-3B-Instruct bash ~/edge_ai_training/soluciones/modulo2/start_vllm.sh
QUANTIZATION=fp8 bash ~/edge_ai_training/soluciones/modulo2/start_vllm.sh          # FP8 al vuelo: más rápido
MAX_CONTEXT=32768 bash ~/edge_ai_training/soluciones/modulo2/start_vllm.sh           # más contexto (misma memoria: 0.3)
API_KEY=MiClave bash ~/edge_ai_training/soluciones/modulo2/start_vllm.sh           # exigir clave
HF_HUB_OFFLINE=1 bash ~/edge_ai_training/soluciones/modulo2/start_vllm.sh          # sin Internet
less ~/$VLLM_CONTAINER.log           # registro completo guardado por el script tras un fallo
bash ~/trabajo/modulo2/stop_vllm.sh                                       # parar (solo el tuyo)
```

| Ruta de la API | Uso |
|---|---|
| `GET /health` | ¿Está vivo? (200 = sí) |
| `GET /v1/models` | Modelo servido |
| `POST /v1/chat/completions` | Chat |
| `POST /tokenize` | Contar tokens |
| `GET /metrics` | Peticiones en curso/en cola |

## Open WebUI (TU chat web: puerto $WEB_PORT, contenedor $WEB_CONTAINER)

```bash
bash ~/trabajo/modulo3/ex3_1_start_openwebui.sh     # lanzar
bash ~/trabajo/modulo3/stop_openwebui.sh            # parar (conserva datos)
bash ~/trabajo/modulo3/stop_openwebui.sh --delete   # parar y BORRAR tus datos
docker exec $WEB_CONTAINER curl -s http://host.docker.internal:$VLLM_PORT/v1/models   # ¿llega a tu vLLM?
```

Navegador: `http://<IP>:<tu WEB_PORT>` · La **primera cuenta** es la de administración.

## Python + API (mínimo)

```python
from openai import OpenAI
import os
client = OpenAI(base_url=os.getenv("VLLM_URL", "http://localhost:8000/v1"), api_key="sin-clave")
model = client.models.list().data[0].id
r = client.chat.completions.create(
    model=model,
    messages=[{"role": "system", "content": "..."}, {"role": "user", "content": "..."}],
    temperature=0.2, max_tokens=300,
)
print(r.choices[0].message.content, r.usage, r.choices[0].finish_reason)
```

## Reglas de bolsillo

- **Memoria de pesos ≈ parámetros × bytes** (BF16 = 2, FP8 = 1, FP4 = 0,5) + caché de contexto + margen.
- **tokens/s (1 usuario) ≤ 273 GB/s ÷ GB leídos por token.**
- `temperature` baja = preciso y repetible · alta = creativo y variable.
