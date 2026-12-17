#!/usr/bin/env bash
# =============================================================================
# EXTRA — Modelo de VISIÓN con vLLM: describe imágenes, lee gráficos y textos escritos.
#
# Script independiente: solo necesita Docker con acceso a la GPU. Si existe
# ~/.zgx_course (configuración del curso) usa tu puerto; si no, el 8000.
#
#   bash start_vision.sh                                     # Qwen2.5-VL-7B-Instruct (Apache 2.0)
#   MODEL=Qwen/Qwen3-VL-8B-Instruct bash start_vision.sh     # alternativa más reciente
#   bash start_vision.sh --stop                              # parar y liberar la memoria
#
# Variables opcionales:  PORT=8005  MAX_CONTEXT=16384  GPU_MEM=0.3  MAX_IMAGES=4  API_KEY=clave
# =============================================================================
set -euo pipefail

[[ -f "$HOME/.zgx_course" ]] && . "$HOME/.zgx_course"

CONTAINER="vision-$USER"
PORT="${PORT:-${VLLM_PORT:-8000}}"
IMAGE="${VLLM_IMAGE:-nvcr.io/nvidia/vllm:26.05-py3}"        # la misma imagen del curso
MODEL="${MODEL:-Qwen/Qwen2.5-VL-7B-Instruct}"
MAX_CONTEXT="${MAX_CONTEXT:-16384}"                          # las imágenes también ocupan tokens
GPU_MEM="${GPU_MEM:-0.3}"
MAX_IMAGES="${MAX_IMAGES:-4}"                                # imágenes por mensaje
API_KEY="${API_KEY:-}"
HF_HUB="${HF_HUB_CACHE:-$HOME/.cache/huggingface/hub}"
TOKEN="${HF_TOKEN:-$(cat "$HOME/.cache/huggingface/token" 2>/dev/null || true)}"
MAX_SERVERS=2

if [[ "${1:-}" == "--stop" ]]; then
    docker rm -f "$CONTAINER" >/dev/null 2>&1 && echo "Servidor $CONTAINER parado." || echo "No había ningún $CONTAINER en marcha."
    exit 0
fi

# Puerto ocupado por otro contenedor (si es tu servidor del curso, páralo antes)
if docker ps --format '{{.Names}} {{.Ports}}' | grep -v "^${CONTAINER} " | grep -E -q ":${PORT}->"; then
    echo "❌ El puerto $PORT ya está en uso:"
    docker ps --format '   {{.Names}}  {{.Ports}}' | grep -E ":${PORT}->" || true
    echo "   Si es tu servidor del curso:  bash ~/trabajo/modulo2/stop_vllm.sh   (o usa otro puerto: PORT=8005 bash $0)"
    exit 1
fi
docker rm -f "$CONTAINER" >/dev/null 2>&1 || true

# La memoria es compartida: como en el curso, como máximo 2 servidores de modelos por estación
OTHERS=$(docker ps --format '{{.Names}}' | grep -E '^(vllm|qwen4|vision|coder)-' || true)
if (( $(printf '%s' "$OTHERS" | grep -c . || true) >= MAX_SERVERS )) && [[ "${FORCE:-0}" != 1 ]]; then
    echo "❌ Ya hay $MAX_SERVERS servidores de modelos en la estación:"
    printf '%s\n' "$OTHERS" | sed 's/^/   /'
    exit 1
fi
# ¿Responde ya algún servicio en ese puerto? (p. ej. un despliegue de Kubernetes que no sale en docker ps)
if curl -s -m 3 -o /dev/null "http://localhost:${PORT}/" 2>/dev/null; then
    echo "❌ Ya hay un servicio respondiendo en el puerto $PORT. Páralo o usa otro puerto:  PORT=8005 bash $0"
    exit 1
fi
mkdir -p "$HF_HUB"
extra_args=()
[[ -n "$API_KEY" ]] && extra_args+=(--api-key "$API_KEY")

echo "🚀 Lanzando $MODEL en el puerto $PORT como '$CONTAINER' (memoria=$GPU_MEM, contexto=$MAX_CONTEXT, imágenes por mensaje=$MAX_IMAGES)"
docker run -d --name "$CONTAINER" \
    --gpus all \
    --ipc=host \
    -p "${PORT}:8000" \
    -e HF_TOKEN="$TOKEN" \
    -e HF_HUB_OFFLINE="${HF_HUB_OFFLINE:-0}" \
    -v "${HF_HUB}:/root/.cache/huggingface/hub" \
    "$IMAGE" \
    vllm serve "$MODEL" \
        --host 0.0.0.0 \
        --port 8000 \
        --gpu-memory-utilization "$GPU_MEM" \
        --max-model-len "$MAX_CONTEXT" \
        --limit-mm-per-prompt "{\"image\": ${MAX_IMAGES}, \"video\": 0}" \
        "${extra_args[@]}" >/dev/null

# Informe de fallo: la CAUSA suele estar antes de la larga cadena de trazas final
show_failure() {
    local log_file="$HOME/${CONTAINER}.log"
    docker logs "$CONTAINER" > "$log_file" 2>&1 || true
    echo
    echo "❌ $1"
    echo "── Errores, en orden: la causa suele ser el PRIMERO con tipo (ValueError, RuntimeError...) ──"
    grep -E '[A-Za-z]+(Error|Exception)\b|Error:|error:|ERROR' "$log_file" \
        | sed -E 's/^\([^)]*\) +//; s/^(ERROR|WARNING|INFO) [0-9-]+ [0-9:.]+ \[[^]]*\] //' \
        | grep -vE '^\s*$|^\s*Traceback|^\s+File "' | awk '!seen[$0]++' | head -n 12 | cut -c1-240 | sed 's/^/   /'
    echo "Registro COMPLETO guardado en: $log_file   (léelo con: less $log_file)"
}

echo "Esperando a que el servidor esté listo (la primera vez descarga ~16 GB). Detalle: docker logs -f $CONTAINER"
for attempt in $(seq 1 120); do
    # Primero, que el contenedor siga vivo: si se ha caído, lo que responda en el puerto no es suyo
    if [[ "$(docker inspect -f '{{.State.Running}}' "$CONTAINER" 2>/dev/null)" != "true" ]]; then
        show_failure "El contenedor se ha detenido."
        exit 1
    fi
    if curl -sf "http://localhost:${PORT}/health" >/dev/null 2>&1; then
        echo
        echo "✅ Modelo de visión listo en http://$(hostname -I | awk '{print $1}'):${PORT}/v1"
        echo "   Prueba:  python describe_image.py <foto.jpg> \"¿Qué aparece en la imagen?\""
        exit 0
    fi
    if [[ "$(docker inspect -f '{{.State.Running}}' "$CONTAINER" 2>/dev/null)" != "true" ]]; then
        show_failure "El contenedor se ha detenido."
        exit 1
    fi
    (( attempt % 3 == 0 )) && printf '[%4ss] %s\n' "$((attempt * 10))" "$(docker logs --tail 1 "$CONTAINER" 2>&1 | cut -c1-110)"
    sleep 10
done
show_failure "Tiempo de espera agotado (20 min)."
exit 1