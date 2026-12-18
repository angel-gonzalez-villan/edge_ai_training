#!/usr/bin/env bash
# =============================================================================
# Lanza TU servidor vLLM (API compatible con OpenAI) dentro de un contenedor Docker.
# (SOLUCIÓN del ejercicio 2.2 - versión correcta de ex2_2_start_vllm_broken.sh)
#
# Uso básico (usa automáticamente el puerto y el nombre de TU puesto, ver ~/.zgx_course):
#   bash start_vllm.sh
#
# Cambiar parámetros sin editar el fichero (variables de entorno):
#   MODEL=Qwen/Qwen2.5-3B-Instruct bash start_vllm.sh       # otro modelo
#   QUANTIZATION=fp8 bash start_vllm.sh                      # cuantizar al vuelo a FP8
#   ENFORCE_EAGER=1 bash start_vllm.sh                       # sin compilar (arranca antes, genera algo más lento)
#                                                            (con QUANTIZATION es lo predeterminado; ENFORCE_EAGER=0 para compilar)
#   API_KEY=claveSecreta bash start_vllm.sh                  # exigir clave de acceso
#   HF_HUB_OFFLINE=1 bash start_vllm.sh                      # sin Internet (modelo ya descargado)
#
# Convivencia en una estación compartida:
#   - Cada usuario tiene SU puerto (VLLM_PORT: 8000, 8001...) y SU contenedor (vllm-<usuario>).
#   - Como máximo MAX_SERVERS (2) servidores vLLM por estación para no agotar la memoria.
#     Si ya hay 2, usa el de tu compañero/a:  export VLLM_URL=http://localhost:<su_puerto>/v1
# =============================================================================
set -euo pipefail

CONTAINER="${VLLM_CONTAINER:-vllm-$USER}"                      # nombre de TU contenedor
PORT="${VLLM_PORT:-8000}"                                      # TU puerto en la estación
IMAGE="${VLLM_IMAGE:-nvcr.io/nvidia/vllm:26.05-py3}"           # revisa la última en catalog.ngc.nvidia.com
MODEL="${MODEL:-Qwen/Qwen2.5-7B-Instruct}"                     # identificador de Hugging Face
GPU_MEM="${GPU_MEM:-0.3}"                                      # fracción de los 128 GB que reserva vLLM
MAX_CONTEXT="${MAX_CONTEXT:-16384}"                            # tokens máximos (prompt + respuesta)
QUANTIZATION="${QUANTIZATION:-}"                               # vacío = sin cuantizar; "fp8" = FP8 al vuelo
API_KEY="${API_KEY:-}"                                         # vacío = sin clave
QUANTIZATION_DEFAULT_EAGER=0; [[ -n "${QUANTIZATION:-}" ]] && QUANTIZATION_DEFAULT_EAGER=1
ENFORCE_EAGER="${ENFORCE_EAGER:-$QUANTIZATION_DEFAULT_EAGER}"     # 1 = sin torch.compile ni CUDA graphs
TOOL_PARSER="${TOOL_PARSER-hermes}"                            # para el agente del módulo 4 (vacío = desactivar)
HF_HUB="${HF_HUB_CACHE:-$HOME/.cache/huggingface/hub}"         # modelos descargados (compartidos)
TOKEN="${HF_TOKEN:-$(cat "$HOME/.cache/huggingface/token" 2>/dev/null || true)}"   # tu token (si hiciste hf auth login)
MAX_SERVERS="${MAX_SERVERS:-2}"

extra_args=()
if [[ -n "$QUANTIZATION" ]]; then extra_args+=(--quantization "$QUANTIZATION"); fi
if [[ "$ENFORCE_EAGER" == "1" ]]; then extra_args+=(--enforce-eager); fi
# Fallo conocido de PyTorch en esta imagen (pytorch/pytorch#180911): con cuantización al vuelo, la
# compilación no puede guardar su caché ("PicklingError: Can't pickle <function launcher>") y o bien
# falla o tarda muchísimo (repite la compilación para cada tamaño de lote). Por eso, con QUANTIZATION
# el servidor arranca SIN compilar (--enforce-eager). Si se fuerza ENFORCE_EAGER=0, se desactivan
# al menos las cachés para que no falle (arranque muy lento).
cache_env=()
if [[ -n "$QUANTIZATION" && "$ENFORCE_EAGER" != "1" ]]; then
    cache_env=(-e VLLM_DISABLE_COMPILE_CACHE=1 -e TORCHINDUCTOR_AUTOGRAD_CACHE=0 -e TORCHINDUCTOR_FX_GRAPH_CACHE=0)
fi
if [[ -n "$API_KEY" ]]; then extra_args+=(--api-key "$API_KEY"); fi
if [[ -n "$TOOL_PARSER" ]]; then extra_args+=(--enable-auto-tool-choice --tool-call-parser "$TOOL_PARSER"); fi

[[ -z "${SEAT:-}" ]] && echo "⚠️  No tienes puesto configurado (ver módulo 1): se usará el puerto $PORT."
mkdir -p "$HF_HUB"

# ¿Está el puerto ocupado por OTRA persona? (tu propio contenedor no cuenta: se va a sustituir)
if docker ps --format '{{.Names}} {{.Ports}}' | grep -v "^${CONTAINER} " | grep -E -q ":${PORT}->"; then
    echo "❌ El puerto $PORT ya está en uso en esta estación:"
    docker ps --format '   {{.Names}}  {{.Ports}}' | grep -E ":${PORT}->" || true
    echo "   ¿Habéis elegido el mismo puesto? Comprueba el tuyo con:  echo \$SEAT \$VLLM_PORT"
    echo "   (Tu servidor actual, si lo tenías, sigue en marcha.)"
    exit 1
fi

echo "Parando tu servidor anterior (si existía)..."
docker rm -f "$CONTAINER" >/dev/null 2>&1 || true

# ¿Lo ocupa algún otro programa de la estación (no Docker)?
if ss -ltnH "sport = :${PORT}" 2>/dev/null | grep -q .; then
    echo "❌ El puerto $PORT lo está usando otro programa de la estación (ss -ltnp | grep :$PORT)."
    exit 1
fi
# ¿Responde ya algún servicio en ese puerto? Detecta lo que no se ve con docker ps ni con ss,
# por ejemplo un servicio de Kubernetes (llm-d) que redirige el puerto con reglas de red.
if curl -s -m 3 -o /dev/null "http://localhost:${PORT}/" 2>/dev/null; then
    echo "❌ Ya hay un servicio respondiendo en el puerto $PORT (no es un contenedor tuyo):"
    curl -s -m 3 "http://localhost:${PORT}/v1/models" 2>/dev/null \
        | python3 -c 'import json,sys; [print("   modelo:", m["id"], "->", m.get("root", "")) for m in json.load(sys.stdin)["data"]]' 2>/dev/null \
        || echo "   (no es un servidor de modelos)"
    echo "   Si es otro servidor de IA de la estación (por ejemplo un despliegue de Kubernetes), páralo"
    echo "   o usa otro puerto:  VLLM_PORT=8005 bash $0"
    exit 1
fi

# ¿Hay memoria libre suficiente? vLLM reserva GPU_MEM x memoria total y no arranca si no está libre.
# La memoria es unificada: la usan también los otros servidores, contenedores y programas.
read -r MEM_TOTAL_GB MEM_AVAIL_GB < <(awk '/MemTotal/ {t=$2} /MemAvailable/ {a=$2} END {printf "%d %d\n", t/1048576, a/1048576}' /proc/meminfo)
MEM_NEEDED_GB=$(awk -v t="$MEM_TOTAL_GB" -v g="$GPU_MEM" 'BEGIN {printf "%d", t * g + 0.999}')
if (( MEM_AVAIL_GB < MEM_NEEDED_GB )) && [[ "${FORCE:-0}" != "1" ]]; then
    echo "❌ No hay memoria suficiente: vLLM necesita ~${MEM_NEEDED_GB} GB (GPU_MEM=$GPU_MEM de ${MEM_TOTAL_GB} GB) y hay ${MEM_AVAIL_GB} GB disponibles."
    echo "   Qué la está usando:  free -h  ·  docker ps  ·  htop  (y servicios de Kubernetes, si los hay)"
    echo "   Opciones: parar lo que no uses, o pedir menos memoria:  GPU_MEM=0.2 bash $0"
    echo "   Si es caché de disco:  sudo sh -c 'sync; echo 3 > /proc/sys/vm/drop_caches'"
    exit 1
fi

# ¿Hay ya demasiados servidores vLLM en la estación? (la memoria es compartida)
OTHERS=$(docker ps --format '{{.Names}} {{.Ports}}' | grep -E '^vllm-' || true)
NUM_OTHERS=$(printf '%s' "$OTHERS" | grep -c . || true)
if (( NUM_OTHERS >= MAX_SERVERS )) && [[ "${FORCE:-0}" != "1" ]]; then
    echo "❌ Ya hay $NUM_OTHERS servidores vLLM en esta estación y la memoria es compartida:"
    printf '%s\n' "$OTHERS" | sed 's/^/   /'
    echo "   Usa el de un compañero/a:  export VLLM_URL=http://localhost:<su_puerto>/v1"
    echo "   (Si sabes lo que haces: FORCE=1 GPU_MEM=0.2 bash start_vllm.sh)"
    exit 1
fi

echo "Lanzando $MODEL en el puerto $PORT como '$CONTAINER' (memoria=$GPU_MEM, contexto=$MAX_CONTEXT, cuantización=${QUANTIZATION:-ninguna}$([[ "$ENFORCE_EAGER" == 1 ]] && echo ", sin compilar"))"
docker run -d --name "$CONTAINER" \
    --gpus all \
    --ipc=host \
    -p "${PORT}:8000" \
    -e HF_TOKEN="$TOKEN" \
    -e HF_HUB_OFFLINE="${HF_HUB_OFFLINE:-0}" \
    "${cache_env[@]}" \
    -v "${HF_HUB}:/root/.cache/huggingface/hub" \
    "$IMAGE" \
    vllm serve "$MODEL" \
        --host 0.0.0.0 \
        --port 8000 \
        --gpu-memory-utilization "$GPU_MEM" \
        --max-model-len "$MAX_CONTEXT" \
        "${extra_args[@]}"

# Informe de fallo: vLLM escribe primero la CAUSA real y después una larga cadena de trazas de sus
# procesos internos, terminando con un mensaje genérico ("Engine core initialization failed.
# See root cause above"). Por eso no basta con las últimas líneas: se listan los errores en orden
# (la causa suele ser el primero con tipo) y se guarda el registro completo en un fichero.
show_failure() {
    local log_file="$HOME/${CONTAINER}.log"
    docker logs "$CONTAINER" > "$log_file" 2>&1 || true
    echo
    echo "❌ $1"
    echo "── Errores, en orden: la causa suele ser el PRIMERO con tipo (ValueError, RuntimeError...) ──"
    grep -E '[A-Za-z]+(Error|Exception)\b|Error:|error:|ERROR' "$log_file" \
        | sed -E 's/^\([^)]*\) +//; s/^(ERROR|WARNING|INFO) [0-9-]+ [0-9:.]+ \[[^]]*\] //' \
        | grep -vE '^\s*$|^\s*Traceback|^\s+File "' | awk '!seen[$0]++' | head -n 12 | cut -c1-240 | sed 's/^/   /'
    echo "── Final del registro ─────────────────────────────────────────────────────────"
    tail -n 25 "$log_file" | cut -c1-240 | sed 's/^/   /'
    echo "───────────────────────────────────────────────────────────────────────────────"
    echo "Registro COMPLETO ($(wc -l < "$log_file") líneas) guardado en: $log_file"
    echo "   Léelo con:  less $log_file    (escribe /Error y Enter para buscar; n = siguiente; q = salir)"
}
# ----------------------------------------------------------------------------
# Esperar a que el modelo esté cargado (de 2 a 6 minutos según el modelo)
# ----------------------------------------------------------------------------
echo "Esperando a que el servidor esté listo. Puedes ver el detalle con: docker logs -f $CONTAINER"
for attempt in $(seq 1 90); do
    # Primero, que TU contenedor siga vivo (si se ha caído, lo que responda en el puerto no es tuyo)
    if [[ "$(docker inspect -f '{{.State.Running}}' "$CONTAINER" 2>/dev/null)" != "true" ]]; then
        show_failure "El contenedor se ha detenido."
        exit 1
    fi
    # A veces el motor falla pero el proceso principal tarda en salir: se detecta en el registro
    if docker logs "$CONTAINER" 2>&1 | grep -q "Engine core initialization failed"; then
        show_failure "vLLM no ha podido arrancar el motor del modelo."
        docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
        exit 1
    fi
    if curl -sf "http://localhost:${PORT}/health" >/dev/null 2>&1; then
        MODELS_JSON=$(curl -s "http://localhost:${PORT}/v1/models" ${API_KEY:+-H "Authorization: Bearer $API_KEY"})
        # ¿Sirve el modelo que hemos lanzado? (si no, responde otro servicio en el mismo puerto)
        if ! grep -qF "\"$MODEL\"" <<< "$MODELS_JSON"; then
            echo
            echo "❌ En el puerto $PORT responde OTRO servidor, no el tuyo (sirve un modelo distinto de $MODEL):"
            python3 -c 'import json,sys; [print("   modelo:", m["id"], "->", m.get("root", "")) for m in json.loads(sys.argv[1])["data"]]' "$MODELS_JSON" 2>/dev/null
            echo "   Para el otro servicio o usa otro puerto:  VLLM_PORT=8005 bash $0"
            docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
            exit 1
        fi
        echo
        echo "✅ Servidor listo en http://$(hostname -I | awk '{print $1}'):${PORT}/v1"
        python3 -m json.tool <<< "$MODELS_JSON"
        exit 0
    fi
    if (( attempt > 6 )) && docker logs "$CONTAINER" 2>&1 | grep -q "Application startup complete"; then
        echo
        echo "⚠️  vLLM dice estar listo, pero no responde en localhost:${PORT}."
        echo "    Revisa la columna PORTS de 'docker ps'. ¿Está publicado el puerto?"
    fi
    printf '[%3ss] %s\n' "$((attempt * 10))" "$(docker logs --tail 1 "$CONTAINER" 2>&1 | cut -c1-110)"
    sleep 10
done

show_failure "Tiempo de espera agotado (15 min): el servidor no ha llegado a estar listo."
exit 1
