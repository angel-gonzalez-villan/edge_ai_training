#!/usr/bin/env bash
# =============================================================================
# EXTRA — Asistente de programación local para VS Code (extensión Continue).
#
# Lanza DOS servidores vLLM (los dos con la imagen del curso):
#   - Chat/edición:   Qwen2.5-Coder-7B-Instruct  en tu puerto (VLLM_PORT, o 8000)
#   - Autocompletado: Qwen2.5-Coder-1.5B (modelo base, entrenado para rellenar código)
#                     en tu puerto + 100  (8100, 8101...)
# y genera ~/continue_config.yaml con la IP de la estación, listo para copiar en Continue.
#
#   bash start_coder.sh                 # lanzar los dos
#   AUTOCOMPLETE_ONLY=1 bash start_coder.sh   # solo autocompletado (el chat, con tu servidor actual)
#   bash start_coder.sh --stop          # parar los dos
# =============================================================================
set -euo pipefail

[[ -f "$HOME/.zgx_course" ]] && . "$HOME/.zgx_course"

PORT="${PORT:-${VLLM_PORT:-8000}}"
AUTOCOMPLETE_PORT="${AUTOCOMPLETE_PORT:-$((PORT + 100))}"
IMAGE="${VLLM_IMAGE:-nvcr.io/nvidia/vllm:26.05-py3}"
CHAT_MODEL="${CHAT_MODEL:-Qwen/Qwen2.5-Coder-7B-Instruct}"
AUTOCOMPLETE_MODEL="${AUTOCOMPLETE_MODEL:-Qwen/Qwen2.5-Coder-1.5B}"
CHAT_CONTAINER="coder-$USER"
AUTOCOMPLETE_CONTAINER="autocomplete-$USER"
AUTOCOMPLETE_ONLY="${AUTOCOMPLETE_ONLY:-0}"
HF_HUB="${HF_HUB_CACHE:-$HOME/.cache/huggingface/hub}"
CONFIG_FILE="$HOME/continue_config.yaml"     # fuera del repositorio: no molesta a git pull
IP=$(hostname -I | awk '{print $1}')
MAX_SERVERS=2

if [[ "${1:-}" == "--stop" ]]; then
    docker rm -f "$CHAT_CONTAINER" "$AUTOCOMPLETE_CONTAINER" >/dev/null 2>&1 || true
    echo "Servidores del asistente de programación parados."
    exit 0
fi

port_in_use() {   # $1 = puerto, $2 = contenedor propio (no cuenta)
    docker ps --format '{{.Names}} {{.Ports}}' | grep -v "^$2 " | grep -E -q ":$1->" \
        || ss -ltnH "sport = :$1" 2>/dev/null | grep -q .
}

ports=("$AUTOCOMPLETE_PORT|$AUTOCOMPLETE_CONTAINER")
[[ "$AUTOCOMPLETE_ONLY" != 1 ]] && ports+=("$PORT|$CHAT_CONTAINER")
for entry in "${ports[@]}"; do
    IFS='|' read -r port container <<< "$entry"
    docker rm -f "$container" >/dev/null 2>&1 || true
    if port_in_use "$port" "$container"; then
        echo "❌ El puerto $port ya está en uso:"
        docker ps --format '   {{.Names}}  {{.Ports}}' | grep -E ":${port}->" || true
        echo "   Si es tu servidor del curso: bash ~/trabajo/modulo2/stop_vllm.sh  (o usa AUTOCOMPLETE_ONLY=1)"
        exit 1
    fi
done

if [[ "$AUTOCOMPLETE_ONLY" != 1 ]]; then
    OTHERS=$(docker ps --format '{{.Names}}' | grep -E '^(vllm|qwen4|vision|coder)-' || true)
    if (( $(printf '%s' "$OTHERS" | grep -c . || true) >= MAX_SERVERS )) && [[ "${FORCE:-0}" != 1 ]]; then
        echo "❌ Ya hay $MAX_SERVERS servidores de modelos en la estación:"
        printf '%s\n' "$OTHERS" | sed 's/^/   /'
        echo "   Usa AUTOCOMPLETE_ONLY=1 y, para el chat, el servidor que ya tengas."
        exit 1
    fi
fi
mkdir -p "$HF_HUB"

start_server() {   # $1 contenedor, $2 puerto, $3 modelo, $4 memoria, $5... argumentos extra
    local container=$1 port=$2 model=$3 gpu_mem=$4
    shift 4
    echo "🚀 $model en el puerto $port ($container, memoria=$gpu_mem)"
    docker run -d --name "$container" --gpus all --ipc=host \
        -p "${port}:8000" \
        -e HF_HUB_OFFLINE="${HF_HUB_OFFLINE:-0}" \
        -v "${HF_HUB}:/root/.cache/huggingface/hub" \
        "$IMAGE" \
        vllm serve "$model" --host 0.0.0.0 --port 8000 --gpu-memory-utilization "$gpu_mem" "$@" >/dev/null
}

# Autocompletado: modelo pequeño y contexto corto (solo ve el código alrededor del cursor)
start_server "$AUTOCOMPLETE_CONTAINER" "$AUTOCOMPLETE_PORT" "$AUTOCOMPLETE_MODEL" 0.08 --max-model-len 8192
if [[ "$AUTOCOMPLETE_ONLY" != 1 ]]; then
    # Chat: con herramientas activadas para el modo agente de Continue
    start_server "$CHAT_CONTAINER" "$PORT" "$CHAT_MODEL" 0.3 --max-model-len 32768 \
        --enable-auto-tool-choice --tool-call-parser hermes
fi

show_failure() {   # $1 contenedor: lista los errores en orden y guarda el registro completo
    local log_file="$HOME/$1.log"
    docker logs "$1" > "$log_file" 2>&1 || true
    echo "❌ $1 se ha detenido. Errores, en orden (la causa suele ser el PRIMERO con tipo):"
    grep -E '[A-Za-z]+(Error|Exception)\b|Error:|error:|ERROR' "$log_file" \
        | sed -E 's/^\([^)]*\) +//; s/^(ERROR|WARNING|INFO) [0-9-]+ [0-9:.]+ \[[^]]*\] //' \
        | grep -vE '^\s*$|^\s*Traceback|^\s+File "' | awk '!seen[$0]++' | head -n 12 | cut -c1-240 | sed 's/^/   /'
    echo "   Registro completo: less $log_file"
}

wait_ready() {   # $1 contenedor, $2 puerto
    for attempt in $(seq 1 120); do
        [[ "$(docker inspect -f '{{.State.Running}}' "$1" 2>/dev/null)" == "true" ]] || { show_failure "$1"; return 1; }
        curl -sf "http://localhost:$2/health" >/dev/null 2>&1 && { echo "✅ $1 listo (puerto $2)"; return 0; }
        if [[ "$(docker inspect -f '{{.State.Running}}' "$1" 2>/dev/null)" != "true" ]]; then
            show_failure "$1"
            return 1
        fi
        (( attempt % 6 == 0 )) && echo "   ... $1 sigue cargando ($((attempt / 6)) min)"
        sleep 10
    done
    echo "⏳ $1 sigue arrancando tras 20 minutos: docker logs -f $1"
    return 1
}

echo "Esperando a que los servidores estén listos (la primera vez descargan ~18 GB)..."
wait_ready "$AUTOCOMPLETE_CONTAINER" "$AUTOCOMPLETE_PORT"
CHAT_NAME="$CHAT_MODEL"
if [[ "$AUTOCOMPLETE_ONLY" != 1 ]]; then
    wait_ready "$CHAT_CONTAINER" "$PORT"
else
    # Solo autocompletado: el chat lo da el servidor que ya escucha en tu puerto
    CHAT_NAME=$(curl -sf "http://localhost:${PORT}/v1/models" | python3 -c 'import json,sys; print(json.load(sys.stdin)["data"][0]["id"])' 2>/dev/null || echo "<modelo de tu servidor>")
fi

# Configuración de Continue, con la IP de la estación (funciona desde el portátil y desde la estación)
cat > "$CONFIG_FILE" <<EOF
name: Asistente local ZGX Nano
version: 1.0.0
schema: v1

models:
  - name: Chat (${CHAT_NAME})
    provider: vllm
    model: ${CHAT_NAME}
    apiBase: http://${IP}:${PORT}/v1
    roles: [chat, edit, apply]
    defaultCompletionOptions:
      contextLength: 32768
      maxTokens: 2048
      temperature: 0.2

  - name: Autocompletado (${AUTOCOMPLETE_MODEL})
    provider: vllm
    model: ${AUTOCOMPLETE_MODEL}
    apiBase: http://${IP}:${AUTOCOMPLETE_PORT}/v1
    roles: [autocomplete]
    autocompleteOptions:
      debounceDelay: 250
      maxPromptTokens: 1024
EOF

echo
echo "Configuración de Continue generada en: $CONFIG_FILE"
echo "Cópiala en Continue: panel de Continue → engranaje (ajustes) → abrir config.yaml → pegar el contenido."
echo
cat "$CONFIG_FILE"