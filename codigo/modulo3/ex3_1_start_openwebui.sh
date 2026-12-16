#!/usr/bin/env bash
# =============================================================================
# Ejercicio 3.1 - Lanzar TU Open WebUI conectado a TU vLLM   (VERSIÓN INICIAL)
#
# Completa los 3 huecos marcados con ____ y ejecuta:   bash ex3_1_start_openwebui.sh
# Después abre en el navegador de tu portátil:  http://<IP_ESTACION>:<TU_WEB_PORT>
#
# Recuerda:
#   - TU vLLM escucha en el puerto $VLLM_PORT de la ESTACIÓN   (compruébalo: echo $VLLM_PORT)
#   - TU Open WebUI debe usar el puerto $WEB_PORT de la estación (compruébalo: echo $WEB_PORT)
#   - Open WebUI se ejecuta DENTRO de un contenedor. Para un contenedor,
#     "localhost" es el propio contenedor, no la estación...
#   - Open WebUI escucha internamente en el puerto 8080 (eso no cambia).
# =============================================================================
set -euo pipefail

CONTAINER="${WEB_CONTAINER:-open-webui-$USER}"    # tu contenedor; tus datos se guardan en un volumen con el mismo nombre
IMAGE="ghcr.io/open-webui/open-webui:main"

# HUECO 1: nombre con el que el contenedor ve a la ESTACIÓN (el puerto ya es el de tu vLLM)
VLLM_BASE_URL="http://____:${VLLM_PORT:-8000}/v1"

# HUECO 2: clave de la API de vLLM (si lanzaste vLLM sin API_KEY, vale cualquier texto)
VLLM_KEY="____"

# HUECO 3: puerto de la ESTACIÓN en el que quieres ver TU Open WebUI (el de tu puesto: echo $WEB_PORT)
WEB_PORT=____

if docker ps --format '{{.Names}} {{.Ports}}' | grep -v "^${CONTAINER} " | grep -E -q ":${WEB_PORT}->"; then
    echo "❌ El puerto $WEB_PORT ya lo usa otro contenedor:"
    docker ps --format '   {{.Names}}  {{.Ports}}' | grep -E ":${WEB_PORT}->"
    echo "   ¿Es el puerto de tu puesto? (echo \$WEB_PORT)"
    exit 1
fi

docker rm -f "$CONTAINER" >/dev/null 2>&1 || true

docker run -d --name "$CONTAINER" \
    -p "${WEB_PORT}:8080" \
    --add-host=host.docker.internal:host-gateway \
    -e OPENAI_API_BASE_URL="$VLLM_BASE_URL" \
    -e OPENAI_API_KEY="$VLLM_KEY" \
    -e ENABLE_OLLAMA_API=false \
    -e WEBUI_NAME="IA Local ZGX Nano ($USER)" \
    -e RAG_EMBEDDING_MODEL="sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2" \
    -v "${CONTAINER}:/app/backend/data" \
    --restart unless-stopped \
    "$IMAGE"

# La primera vez Open WebUI descarga su modelo de embeddings (búsqueda en documentos): tarda más
echo "Open WebUI arrancando (la primera vez descarga su modelo para documentos y puede tardar varios minutos)..."
for attempt in $(seq 1 120); do      # hasta 10 minutos
    if curl -sf "http://localhost:${WEB_PORT}/health" >/dev/null 2>&1; then
        echo "✅ Abre en tu navegador:  http://$(hostname -I | awk '{print $1}'):${WEB_PORT}"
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
