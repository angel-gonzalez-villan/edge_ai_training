#!/usr/bin/env bash
# =============================================================================
# Descarga en SEGUNDO PLANO todo lo que el curso necesita de Internet: los modelos
# (a la caché compartida de la estación) y las imágenes Docker de vLLM y Open WebUI.
#
# Lánzalo nada más configurar tu usuario: mientras seguimos con el módulo 1, todo se
# va descargando. Lo que ya esté descargado se salta en segundos.
#
#   bash ~/edge_ai_training/codigo/modulo1/download_models.sh            # empezar (en segundo plano)
#   bash ~/edge_ai_training/codigo/modulo1/download_models.sh --status   # ¿cómo va?
#   bash ~/edge_ai_training/codigo/modulo1/download_models.sh --stop     # detener (solo quien la lanzó)
#
# - Basta con que UNA persona por estación lo lance: si ya hay una descarga en
#   marcha, el script lo detecta y no la duplica.
# - Si se corta (red, reinicio...), vuelve a lanzarlo: continúa donde se quedó.
# - Si tienes token de Hugging Face (hf auth login), también descarga el modelo con licencia.
# - Conecta DIRECTAMENTE con los servidores públicos (Hugging Face, PyPI), sin pasar
#   por proxies corporativos configurados en el entorno. Si la red del centro solo
#   permite salir por proxy:   USE_PROXY=1 bash .../download_models.sh
# =============================================================================
set -uo pipefail

[[ -f "$HOME/.zgx_course" ]] && . "$HOME/.zgx_course"

# Sin proxy: se borran las variables que lo activan (las usan hf, pip y Python) y NO_PROXY=*
# cubre cualquier proxy que alguna librería pudiera leer de otro sitio.
USE_PROXY="${USE_PROXY:-0}"
if [[ "$USE_PROXY" != 1 ]]; then
    unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY all_proxy ALL_PROXY ftp_proxy FTP_PROXY
    export NO_PROXY="*" no_proxy="*"
fi

VLLM_IMAGE="${VLLM_IMAGE:-nvcr.io/nvidia/vllm:26.05-py3}"
OPENWEBUI_IMAGE="${OPENWEBUI_IMAGE:-ghcr.io/open-webui/open-webui:main}"

# Modelo de embeddings de Open WebUI (RAG). Del repositorio (4,4 GB, con variantes ONNX, OpenVINO
# y TensorFlow) solo hacen falta estos ficheros (~0,5 GB); Open WebUI los lee de la caché compartida.
EMBEDDING_MODEL="sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2"
EMBEDDING_FILES="modules.json config.json config_sentence_transformers.json sentence_bert_config.json 1_Pooling/config.json model.safetensors tokenizer.json tokenizer_config.json special_tokens_map.json sentencepiece.bpe.model unigram.json"

# Tipo | nombre | tamaño aproximado en GB (modelos) | para qué se usa | ficheros concretos (vacío = todos)
# Orden = orden en que se necesitan.
ITEMS=(
    "model|Qwen/Qwen2.5-1.5B-Instruct|3.1|módulo 2 (transformers)"
    "image|$VLLM_IMAGE|-|módulos 2-4 (servidor vLLM)"
    "model|Qwen/Qwen2.5-7B-Instruct|15.2|módulos 2-4 (vLLM)"
    "image|$OPENWEBUI_IMAGE|-|módulo 3 (chat web)"
    "model|$EMBEDDING_MODEL|0.47|módulo 3 (documentos en Open WebUI)|$EMBEDDING_FILES"
    "model|Qwen/Qwen2.5-3B-Instruct|6.2|módulo 2 (cambio de modelo)"
    "model|google/gemma-3-1b-it|2.0|módulo 2 (modelo con licencia, opcional)"
)

if [[ -z "${HF_HUB_CACHE:-}" && -d /srv/ia/hf-cache/hub ]]; then
    HF_HUB_CACHE=/srv/ia/hf-cache/hub
fi
HUB="${HF_HUB_CACHE:-$HOME/.cache/huggingface/hub}"
STATE_DIR="$(dirname "$HUB")"
LOG="$STATE_DIR/download_models.log"
LOCK="$STATE_DIR/download_models.lock"
PID_FILE="$STATE_DIR/download_models.pid"
TOOLS_VENV="$HOME/.cache/zgx-hf-tools"
mkdir -p "$HUB"

model_dir() { echo "$HUB/models--${1//\//--}"; }

is_running() {
    # El worker mantiene el cerrojo mientras descarga; esto funciona aunque lo lanzara otro usuario
    [[ -f "$LOCK" ]] && ! flock -n "$LOCK" true 2>/dev/null
}

# Busca el comando 'hf'; si no existe, crea un entorno mínimo solo con huggingface_hub
find_hf() {
    for candidate in "$(command -v hf 2>/dev/null)" "$HOME/trabajo/.venv/bin/hf" "$TOOLS_VENV/bin/hf"; do
        [[ -n "$candidate" && -x "$candidate" ]] && { echo "$candidate"; return; }
    done
    # PIP_CONFIG_FILE=/dev/null: pip ignora sus ficheros de configuración (pueden fijar un proxy)
    local pip_config=""
    [[ "$USE_PROXY" != 1 ]] && pip_config=/dev/null
    python3 -m venv "$TOOLS_VENV" >/dev/null \
        && env ${pip_config:+PIP_CONFIG_FILE=$pip_config} "$TOOLS_VENV/bin/pip" install -q "huggingface_hub>=0.34" >/dev/null \
        && echo "$TOOLS_VENV/bin/hf"
}

# Las imágenes las descarga el servicio Docker, no este script: usa el proxy de SU configuración
# (systemd o /etc/docker/daemon.json), que solo puede cambiar un administrador.
report_proxy() {
    if [[ "$USE_PROXY" == 1 ]]; then
        echo "Conexión: con el proxy del entorno (USE_PROXY=1)."
        return
    fi
    echo "Conexión: directa, sin proxy (modelos de Hugging Face)."
    local docker_proxy
    docker_proxy=$(docker info --format '{{.HTTPProxy}} {{.HTTPSProxy}}' 2>/dev/null | xargs)
    if [[ -n "$docker_proxy" ]]; then
        echo "AVISO: el servicio Docker tiene un proxy configurado ($docker_proxy) y descargará las imágenes a través de él."
        echo "       Para quitarlo, desde la cuenta de administración (reinicia Docker y detiene los contenedores en marcha):"
        echo "       sudo rm -f /etc/systemd/system/docker.service.d/*proxy*.conf && sudo systemctl daemon-reload && sudo systemctl restart docker"
        echo "       (si sigue apareciendo, revisa la clave \"proxies\" de /etc/docker/daemon.json)"
    fi
}

show_status() {
    if is_running; then
        read -r pid owner since < "$PID_FILE"
        echo "⏳ Descarga EN MARCHA (lanzada por $owner a las $since)"
    else
        echo "⏸️  No hay ninguna descarga en marcha."
    fi
    report_proxy
    echo
    partial=0
    for entry in "${ITEMS[@]}"; do
        IFS='|' read -r kind model size_gb purpose _ <<< "$entry"
        if [[ "$kind" == image ]]; then
            if docker image inspect "$model" >/dev/null 2>&1; then
                mark="✅ completo  "
            elif [[ "$(grep -s "descargando " "$LOG" | tail -n1)" == *"descargando $model "* ]] && is_running; then
                mark="⬇️  bajando   "
            elif grep -qs "^FAIL $model$" "$LOG"; then
                mark="⚠️  fallo     "
                partial=1
            else
                mark="·  pendiente "
            fi
            printf '  %s %-44s (imagen Docker · %s)\n' "$mark" "$model" "$purpose"
            continue
        fi
        dir=$(model_dir "$model")
        have_mb=$(du -sm "$dir" 2>/dev/null | cut -f1)
        have_gb=$(awk -v mb="${have_mb:-0}" 'BEGIN { printf "%.1f", mb / 1024 }')
        complete=$(awk -v h="$have_gb" -v s="$size_gb" 'BEGIN { print (h >= s * 0.95) ? 1 : 0 }')
        if [[ -n "${have_mb:-}" ]] && { grep -qs "^DONE $model$" "$LOG" || [[ "$complete" == 1 ]]; }; then
            mark="✅ completo  "
        elif grep -qs "^SKIP $model$" "$LOG"; then
            mark="⏭️  omitido   "
        elif [[ -n "${have_mb:-}" ]] && is_running; then
            mark="⬇️  bajando   "
        elif [[ -n "${have_mb:-}" ]]; then
            mark="⚠️  a medias  "
            partial=1
        else
            mark="·  pendiente "
        fi
        printf '  %s %-30s %5s / ~%-4s GB   (%s)\n' "$mark" "$model" "$have_gb" "$size_gb" "$purpose"
    done
    echo
    echo "Registro: $LOG   (últimas líneas: tail -n 20 $LOG)"
    if [[ "$partial" == 1 ]]; then
        echo "⚠️  Hay descargas a medias o con fallos: vuelve a lanzar el script (sin opciones) para continuar."
    fi
}

worker() {
    exec 9>>"$LOCK"
    if ! flock -n 9; then
        echo "Ya hay una descarga en marcha." >&2
        exit 0
    fi
    echo "$$ $USER $(date +%H:%M)" > "$PID_FILE"
    trap 'rm -f "$PID_FILE"' EXIT

    HF=$(find_hf) || { echo "ERROR no se pudo preparar el comando hf"; exit 1; }
    export HF_HUB_CACHE="$HUB" HF_HUB_DISABLE_PROGRESS_BARS=1
    TOKEN="${HF_TOKEN:-$(cat "$HOME/.cache/huggingface/token" 2>/dev/null || true)}"

    echo "=== $(date '+%F %T') inicio ($USER) ==="
    report_proxy
    for entry in "${ITEMS[@]}"; do
        IFS='|' read -r kind model _ purpose files <<< "$entry"
        if [[ "$kind" == image ]]; then
            if docker image inspect "$model" >/dev/null 2>&1; then
                echo "DONE $model"
                continue
            fi
            for attempt in 1 2 3; do
                echo "$(date +%T) descargando $model (intento $attempt)"
                if docker pull -q "$model" >/dev/null; then
                    echo "DONE $model"
                    break
                fi
                echo "$(date +%T) fallo en $model; reintento en $((attempt * 30)) s"
                sleep $((attempt * 30))
            done
            docker image inspect "$model" >/dev/null 2>&1 || echo "FAIL $model"
            continue
        fi
        if [[ "$model" == google/* && -z "$TOKEN" ]]; then
            echo "SKIP $model"
            echo "     (sin token de Hugging Face: haz 'hf auth login' y relanza para descargarlo)"
            continue
        fi
        for attempt in 1 2 3; do
            echo "$(date +%T) descargando $model (intento $attempt)"
            # shellcheck disable=SC2086  # $files: lista de ficheros separada por espacios
            if HF_TOKEN="$TOKEN" "$HF" download "$model" $files >/dev/null; then
                echo "DONE $model"
                break
            fi
            echo "$(date +%T) fallo en $model; reintento en $((attempt * 30)) s"
            sleep $((attempt * 30))
        done
    done
    echo "=== $(date '+%F %T') fin ==="
}

case "${1:-}" in
    --status) show_status ;;
    --stop)
        if is_running; then
            pid=$(cut -d' ' -f1 "$PID_FILE")
            # El worker se lanzó con setsid: matamos todo su grupo de procesos (incluido 'hf download')
            if kill -- "-$pid" 2>/dev/null || kill "$pid" 2>/dev/null; then
                echo "Descarga detenida (se puede reanudar relanzando el script)."
            else
                echo "No puedes detenerla: la lanzó $(cut -d' ' -f2 "$PID_FILE")."
            fi
        else
            echo "No hay ninguna descarga en marcha."
        fi ;;
    --worker) worker ;;
    "")
        if is_running; then
            echo "Ya hay una descarga en marcha (la lanzó $(cut -d' ' -f2 "$PID_FILE")). Estado:"
            echo
            show_status
            exit 0
        fi
        touch "$LOG" "$LOCK" 2>/dev/null; chmod g+w "$LOG" "$LOCK" 2>/dev/null
        setsid nohup bash "$0" --worker >> "$LOG" 2>&1 < /dev/null &
        sleep 2
        echo "✅ Descarga lanzada en segundo plano: puedes seguir trabajando o cerrar la sesión."
        echo "   Para ver cómo va:  bash $0 --status"
        echo ;;
    *) echo "Uso: bash $0 [--status | --stop]"; exit 1 ;;
esac
