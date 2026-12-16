#!/usr/bin/env bash
# =============================================================================
# Ejercicio 3.1 - Lanzar TU Open WebUI conectado a TU vLLM   (SOLUCIÓN)
#
# Uso:   bash ex3_1_start_openwebui.sh
#        API_KEY=claveSecreta bash ex3_1_start_openwebui.sh      (si tu vLLM se lanzó con clave)
#        VLLM_PORT=8000 bash ex3_1_start_openwebui.sh            (usar el vLLM del puesto 1)
# Abre:  http://<IP_ESTACION>:<tu WEB_PORT>
# =============================================================================
set -euo pipefail

CONTAINER="${WEB_CONTAINER:-open-webui-$USER}"
IMAGE="${OPENWEBUI_IMAGE:-ghcr.io/open-webui/open-webui:main}"

# 'host.docker.internal' es el nombre con el que el contenedor ve a la estación
# (lo crea la opción --add-host=host.docker.internal:host-gateway).
# "localhost" NO sirve: dentro del contenedor, localhost es el propio contenedor.
VLLM_BASE_URL="${VLLM_BASE_URL:-http://host.docker.internal:${VLLM_PORT:-8000}/v1}"
VLLM_KEY="${API_KEY:-sin-clave}"
WEB_PORT="${WEB_PORT:-3000}"

[[ -z "${SEAT:-}" ]] && echo "⚠️  No tienes puesto configurado (ver módulo 1): se usará el puerto $WEB_PORT."

if docker ps --format '{{.Names}} {{.Ports}}' | grep -v "^${CONTAINER} " | grep -E -q ":${WEB_PORT}->"; then
    echo "❌ El puerto $WEB_PORT ya está en uso en esta estación:"
    docker ps --format '   {{.Names}}  {{.Ports}}' | grep -E ":${WEB_PORT}->" || true
    echo "   ¿Habéis elegido el mismo puesto? Comprueba el tuyo con:  echo \$SEAT \$WEB_PORT"
    exit 1
fi

docker rm -f "$CONTAINER" >/dev/null 2>&1 || true

if ss -ltnH "sport = :${WEB_PORT}" 2>/dev/null | grep -q .; then
    echo "❌ El puerto $WEB_PORT lo está usando otro programa de la estación (ss -ltnp | grep :$WEB_PORT)."
    exit 1
fi

# Modelo de embeddings (lo usa Open WebUI para consultar documentos). Se comparte con la caché
# de modelos de la estación: así no lo descarga cada contenedor por su cuenta.
EMBEDDING_MODEL="sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2"
HUB="${HF_HUB_CACHE:-$HOME/.cache/huggingface/hub}"
mkdir -p "$HUB"
if ls "$HUB/models--${EMBEDDING_MODEL//\//--}"/snapshots/*/model.safetensors >/dev/null 2>&1; then
    OFFLINE_MODE=true      # ya está en la estación: Open WebUI arranca sin conectarse a Hugging Face
else
    OFFLINE_MODE=false
    echo "⚠️  El modelo de embeddings aún no está en la estación: Open WebUI lo descargará al arrancar (~0,5 GB)."
    echo "   Lo descarga también download_models.sh:  bash ~/edge_ai_training/codigo/modulo1/download_models.sh --status"
fi

docker run -d --name "$CONTAINER" \
    -p "${WEB_PORT}:8080" \
    --add-host=host.docker.internal:host-gateway \
    -e OPENAI_API_BASE_URL="$VLLM_BASE_URL" \
    -e OPENAI_API_KEY="$VLLM_KEY" \
    -e ENABLE_OLLAMA_API=false \
    -e WEBUI_NAME="IA Local ZGX Nano ($USER)" \
    -e RAG_EMBEDDING_MODEL="$EMBEDDING_MODEL" \
    -e RAG_EMBEDDING_MODEL_AUTO_UPDATE=false \
    -e OFFLINE_MODE="$OFFLINE_MODE" \
    -v "${CONTAINER}:/app/backend/data" \
    -v "$HUB:/app/backend/data/cache/embedding/models" \
    --restart unless-stopped \
    "$IMAGE"

echo "Open WebUI arrancando (la primera vez puede tardar varios minutos; puedes seguir leyendo la guía)..."
for attempt in $(seq 1 120); do      # hasta 10 minutos
    if curl -sf "http://localhost:${WEB_PORT}/health" >/dev/null 2>&1; then
        echo "✅ Abre en tu navegador:  http://$(hostname -I | awk '{print $1}'):${WEB_PORT}"
        echo "   Comprobación de conexión con vLLM desde DENTRO del contenedor:"
        docker exec "$CONTAINER" curl -s -o /dev/null -w "   GET $VLLM_BASE_URL/models -> HTTP %{http_code}\n" \
            -H "Authorization: Bearer $VLLM_KEY" "$VLLM_BASE_URL/models" || true
        exit 0
    fi
    read -r status restarts <<< "$(docker inspect -f '{{.State.Status}} {{.RestartCount}}' "$CONTAINER" 2>/dev/null || echo "missing 0")"
    if [[ "$status" != running && "$status" != restarting ]] || (( restarts > 2 )); then
        echo "❌ Open WebUI se ha detenido o se reinicia una y otra vez ($status, $restarts reinicios). Últimas líneas del registro:"
        docker logs --tail 30 "$CONTAINER" 2>&1 | sed 's/^/   /'
        exit 1
    fi
    if (( attempt % 12 == 0 )); then
        echo "   ... sigue arrancando ($((attempt / 12)) min). Último mensaje: $(docker logs --tail 1 "$CONTAINER" 2>&1 | cut -c1-110)"
    fi
    sleep 5
done
echo "⏳ Open WebUI sigue arrancando en segundo plano: NO hace falta relanzar el script."
echo "   Comprueba en un par de minutos:  curl -s localhost:${WEB_PORT}/health   ·   docker logs --tail 20 $CONTAINER"
exit 1
