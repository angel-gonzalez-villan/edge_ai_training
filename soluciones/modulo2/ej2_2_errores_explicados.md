# Ejercicio 2.2 — Solución explicada: "El servidor que no arranca"

La versión correcta del script es [start_vllm.sh](start_vllm.sh). El script con errores tenía **4 fallos**:

| # | En el script roto | Síntoma | Corrección | Lección |
|---|---|---|---|---|
| 1 | `MODEL="Qwen/Qwen2.5-7B-Instruc"` | `RepositoryNotFoundError` / `401 Client Error` | `Qwen/Qwen2.5-7B-Instruct` | Hugging Face responde **401 también cuando el repositorio no existe**: antes de culpar al token, revisa el nombre |
| 2 | Falta `--gpus all` | *"Failed to infer device type"* / *"No CUDA GPUs are available"* | Añadir `--gpus all` | Un contenedor **no ve la GPU** salvo que se le dé acceso explícitamente |
| 3 | `MAX_CONTEXT=200000` | *"User-specified max_model_len (200000) is greater than the derived max_model_len"* | `16384` (máx. del modelo: 32768, ver `config.json` → `max_position_embeddings`) | El contexto lo limita **el modelo** y la **memoria** |
| 4 | Falta `-p "${PUERTO}:8000"` | El registro dice *"Application startup complete"* pero `curl localhost:$VLLM_PORT` no conecta; `docker ps` no muestra puertos | Añadir `-p "${PUERTO}:8000"`: **tu** puerto de la estación (8000, 8001… según el puesto) → puerto 8000 dentro del contenedor | Un servicio dentro de un contenedor **no es accesible** desde fuera si no se publica el puerto |

Además, la versión correcta añade mejoras:

- **Variables configurables** sin editar el fichero (`MODEL=... QUANTIZATION=fp8 bash start_vllm.sh`).
- **Convivencia en la estación**: usa el puerto y el contenedor de tu puesto, comprueba que el puerto está libre y no deja lanzar más de 2 servidores vLLM (memoria compartida).
- `--quantization fp8` opcional, `--api-key` opcional y modo sin Internet (`HF_HUB_OFFLINE=1`).
- `--enable-auto-tool-choice --tool-call-parser hermes` para el agente del módulo 4.

**Método de depuración que hay que recordar:**

1. Ejecutar → 2. leer los errores que lista el script (o el registro completo: `less ~/<contenedor>.log`) → 3. buscar el **primer** error con tipo (`ValueError`, `RuntimeError`…): el último suele ser un genérico *"See root cause above"* → 4. cambiar **una sola cosa** → 5. repetir.
