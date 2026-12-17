#!/usr/bin/env bash
# =============================================================================
# EXTRA — Qwen4-35B-A3B (FP8) con vLLM en la HP ZGX Nano
#
# Script independiente: solo necesita Docker con acceso a la GPU. Si existe
# ~/.zgx_course (configuración del curso) usa tu puerto; si no, el 8000.
#
#   bash start_qwen4.sh            # lanzar (la primera vez descarga ~40 GB de modelo + la imagen)
#   bash start_qwen4.sh --stop     # parar y liberar la memoria
#   docker logs -f qwen4-$USER     # ver el registro
#
# Variables opcionales:  PORT=8005  MAX_CONTEXT=32768  KV_CACHE=8G  API_KEY=clave  HF_HUB_OFFLINE=1
#
# ⚠️ Ocupa unos 96 GB de los 128 GB de la estación: es un modelo para UNA persona
#    (o un servicio para todo el centro) en una estación SIN otros servidores vLLM.
# =============================================================================
set -euo pipefail

[[ -f "$HOME/.zgx_course" ]] && . "$HOME/.zgx_course"

CONTAINER="qwen4-$USER"
PORT="${PORT:-${VLLM_PORT:-8000}}"
DOCKER_IMAGE="${DOCKER_IMAGE:-vllm/vllm-openai:qwen4}"
MODEL="Qwen/Qwen4-35B-A3B-FP8"
SERVED_NAMES=(qwen-coder chat)                              # nombres con los que se pide el modelo en la API
MAX_CONTEXT="${MAX_CONTEXT:-131072}"                        # 128k tokens de contexto
KV_CACHE="${KV_CACHE:-12G}"                                 # memoria FIJA para la caché KV
API_KEY="${API_KEY:-}"
HF_HUB="${HF_HUB_CACHE:-$HOME/.cache/huggingface/hub}"      # caché de modelos (compartida en el curso)
TOKEN="${HF_TOKEN:-$(cat "$HOME/.cache/huggingface/token" 2>/dev/null || true)}"
MIN_FREE_GB=100                                             # memoria disponible necesaria para arrancar

if [[ "${1:-}" == "--stop" ]]; then
    docker rm -f "$CONTAINER" >/dev/null 2>&1 && echo "Servidor $CONTAINER parado." || echo "No había ningún $CONTAINER en marcha."
    exit 0
fi

# --- Comprobaciones: este modelo necesita la estación prácticamente para él ---------
# Otros servidores vLLM en marcha (el propio de Qwen4 no cuenta: se va a sustituir)
OTHERS=$(docker ps --format '{{.Names}}' | grep -E '^(vllm-|qwen4-)' | grep -vx "$CONTAINER" || true)
if [[ -n "$OTHERS" && "${FORCE:-0}" != 1 ]]; then
    echo "❌ Hay otros servidores vLLM en la estación y este modelo necesita ~96 GB:"
    printf '%s\n' "$OTHERS" | sed 's/^/   /'
    echo "   Páralos antes (cada persona el suyo: bash ~/trabajo/modulo2/stop_vllm.sh)."
    exit 1
fi

docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
FREE_GB=$(awk '/MemAvailable/ {printf "%d", $2 / 1048576}' /proc/meminfo)
if (( FREE_GB < MIN_FREE_GB )) && [[ "${FORCE:-0}" != 1 ]]; then
    echo "❌ Solo hay ${FREE_GB} GB de memoria disponible (hacen falta ~${MIN_FREE_GB} GB). Revisa con: free -h  ·  htop"
    echo "   Si la ocupa la caché de disco: sudo sh -c 'sync; echo 3 > /proc/sys/vm/drop_caches'"
    exit 1
fi
if docker ps --format '{{.Names}} {{.Ports}}' | grep -E -q ":${PORT}->" || ss -ltnH "sport = :${PORT}" 2>/dev/null | grep -q .; then
    echo "❌ El puerto $PORT ya está en uso. Elige otro:  PORT=8005 bash $0"
    exit 1
fi
# ¿Responde ya algún servicio en ese puerto? (p. ej. un despliegue de Kubernetes que no sale en docker ps)
if curl -s -m 3 -o /dev/null "http://localhost:${PORT}/" 2>/dev/null; then
    echo "❌ Ya hay un servicio respondiendo en el puerto $PORT. Páralo o usa otro puerto:  PORT=8005 bash $0"
    exit 1
fi
mkdir -p "$HF_HUB"
vllm_args=(
    "$MODEL"
    --host 0.0.0.0
    --port 8000
    --tensor-parallel-size 1
    --trust-remote-code
    --kv-cache-dtype fp8
    --attention-config.indexer_kv_dtype fp8
    # El driver actual del GB10 no puede compilar el PTX CUDA 13.2 de la parte de visión:
    # se carga solo el modelo de lenguaje.
    --language-model-only
    --disable-flashinfer-autotune
    # Caché KV de tamaño FIJO: no depende de qué más haya en la estación ni del orden de arranque.
    --kv-cache-memory-bytes "$KV_CACHE"
    # Con la caché fija, este valor solo afecta a la comprobación inicial de memoria libre.
    --gpu-memory-utilization 0.10
    --max-model-len "$MAX_CONTEXT"
    --enable-auto-tool-choice
    --tool-call-parser qwen4
    --reasoning-parser qwen4
    --enable-prefix-caching
    --enable-chunked-prefill
    # Con la caché fija, vLLM no mide la memoria de las activaciones del prefill. En la memoria
    # unificada del GB10, agotar la RAM BLOQUEA la estación entera (no hay OOM que mate el
    # proceso): trozos de prefill pequeños y concurrencia limitada. Aun así admite prompts de 128k.
    --max-num-batched-tokens 4096
    --max-num-seqs 16
    # Decodificación especulativa con la cabeza MTP que trae el propio modelo (más tokens/s).
    --speculative-config '{"method":"mtp","num_speculative_tokens":3,"index_share_for_mtp_iteration":true}'
    --served-model-name "${SERVED_NAMES[@]}"
)
[[ -n "$API_KEY" ]] && vllm_args+=(--api-key "$API_KEY")

echo "🚀 Lanzando $MODEL en el puerto $PORT como '$CONTAINER' (contexto $MAX_CONTEXT, caché KV $KV_CACHE)"
docker run -d --name "$CONTAINER" \
    --gpus all \
    --shm-size=16g \
    -p "${PORT}:8000" \
    -e HF_TOKEN="$TOKEN" \
    -e HF_HUB_OFFLINE="${HF_HUB_OFFLINE:-0}" \
    -v "${HF_HUB}:/root/.cache/huggingface/hub" \
    "$DOCKER_IMAGE" \
    "${vllm_args[@]}" >/dev/null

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
# --- Esperar a que esté listo (la primera vez: descarga + compilación, puede pasar de 20 min) ---
echo "Esperando a que el servidor esté listo. Detalle: docker logs -f $CONTAINER"
for attempt in $(seq 1 240); do
    # Primero, que el contenedor siga vivo: si se ha caído, lo que responda en el puerto no es suyo
    if [[ "$(docker inspect -f '{{.State.Running}}' "$CONTAINER" 2>/dev/null)" != "true" ]]; then
        show_failure "El contenedor se ha detenido."
        exit 1
    fi
    if curl -sf "http://localhost:${PORT}/health" >/dev/null 2>&1; then
        IP=$(hostname -I | awk '{print $1}')
        echo
        echo "✅ Qwen4 listo en http://${IP}:${PORT}/v1   (modelos: ${SERVED_NAMES[*]})"
        echo "   Prueba rápida:"
        echo "   curl -s localhost:${PORT}/v1/chat/completions -H 'Content-Type: application/json' \\"
        echo "        -d '{\"model\":\"chat\",\"messages\":[{\"role\":\"user\",\"content\":\"Hola\"}]}' | python3 -m json.tool"
        exit 0
    fi
    if [[ "$(docker inspect -f '{{.State.Running}}' "$CONTAINER" 2>/dev/null)" != "true" ]]; then
        show_failure "El contenedor se ha detenido."
        exit 1
    fi
    if (( attempt % 3 == 0 )); then
        printf '[%4ss] %s\n' "$((attempt * 10))" "$(docker logs --tail 1 "$CONTAINER" 2>&1 | cut -c1-110)"
    fi
    sleep 10
done

echo "⏳ Sigue arrancando tras 40 minutos (¿descarga lenta?). No hace falta relanzar: docker logs -f $CONTAINER"
exit 1