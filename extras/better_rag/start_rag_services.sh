#!/usr/bin/env bash
# =============================================================================
# EXTRA — Servicios para un RAG mejor en Open WebUI:
#   - Embeddings: Qwen3-Embedding-0.6B (vLLM)   -> búsqueda por significado de más calidad
#   - Reranker:   bge-reranker-v2-m3   (vLLM)   -> reordena los fragmentos encontrados
#   - Docling:    docling-serve                 -> convierte PDF, Word y escaneos a texto con estructura
#
#   bash start_rag_services.sh          # lanzar los tres y mostrar la configuración para Open WebUI
#   bash start_rag_services.sh --stop   # pararlos
#
# Puertos (a partir de tu puerto del curso, para no coincidir con tu compañero/a):
#   embeddings = puerto + 200  ·  reranker = puerto + 300  ·  docling = 5001 + puesto - 1
# Open WebUI llega a ellos desde su contenedor con host.docker.internal: no hace falta abrirlos
# en el cortafuegos.
# =============================================================================
set -euo pipefail

[[ -f "$HOME/.zgx_course" ]] && . "$HOME/.zgx_course"

BASE_PORT="${VLLM_PORT:-8000}"
EMBED_PORT="${EMBED_PORT:-$((BASE_PORT + 200))}"
RERANK_PORT="${RERANK_PORT:-$((BASE_PORT + 300))}"
DOCLING_PORT="${DOCLING_PORT:-$((5000 + ${SEAT:-1}))}"
IMAGE="${VLLM_IMAGE:-nvcr.io/nvidia/vllm:26.05-py3}"
DOCLING_IMAGE="${DOCLING_IMAGE:-quay.io/docling-project/docling-serve-cpu}"
EMBED_MODEL="${EMBED_MODEL:-Qwen/Qwen3-Embedding-0.6B}"
RERANK_MODEL="${RERANK_MODEL:-BAAI/bge-reranker-v2-m3}"
HF_HUB="${HF_HUB_CACHE:-$HOME/.cache/huggingface/hub}"
EMBED_CONTAINER="embed-$USER"
RERANK_CONTAINER="rerank-$USER"
DOCLING_CONTAINER="docling-$USER"

if [[ "${1:-}" == "--stop" ]]; then
    docker rm -f "$EMBED_CONTAINER" "$RERANK_CONTAINER" "$DOCLING_CONTAINER" >/dev/null 2>&1 || true
    echo "Servicios de RAG parados."
    exit 0
fi

for entry in "$EMBED_PORT|$EMBED_CONTAINER" "$RERANK_PORT|$RERANK_CONTAINER" "$DOCLING_PORT|$DOCLING_CONTAINER"; do
    IFS='|' read -r port container <<< "$entry"
    docker rm -f "$container" >/dev/null 2>&1 || true
    if docker ps --format '{{.Ports}}' | grep -E -q ":${port}->" || ss -ltnH "sport = :${port}" 2>/dev/null | grep -q .; then
        echo "❌ El puerto $port ya está en uso. Cambia los puertos: EMBED_PORT=... RERANK_PORT=... DOCLING_PORT=..."
        exit 1
    fi
done
mkdir -p "$HF_HUB"

# Modelos pequeños: poca memoria cada uno (la memoria es compartida con el resto de la estación)
start_vllm_pooling() {   # $1 contenedor, $2 puerto, $3 modelo
    echo "🚀 $3 en el puerto $2 ($1)"
    docker run -d --name "$1" --gpus all --ipc=host \
        -p "$2:8000" \
        -e HF_HUB_OFFLINE="${HF_HUB_OFFLINE:-0}" \
        -v "${HF_HUB}:/root/.cache/huggingface/hub" \
        "$IMAGE" \
        vllm serve "$3" --host 0.0.0.0 --port 8000 --runner pooling \
            --gpu-memory-utilization 0.05 --max-model-len 8192 >/dev/null
}
start_vllm_pooling "$EMBED_CONTAINER" "$EMBED_PORT" "$EMBED_MODEL"
start_vllm_pooling "$RERANK_CONTAINER" "$RERANK_PORT" "$RERANK_MODEL"

echo "🚀 Docling en el puerto $DOCLING_PORT ($DOCLING_CONTAINER)"
docker run -d --name "$DOCLING_CONTAINER" -p "${DOCLING_PORT}:5001" \
    -e DOCLING_SERVE_ENABLE_UI=1 "$DOCLING_IMAGE" >/dev/null

show_failure() {   # $1 contenedor: errores en orden y registro completo
    local log_file="$HOME/$1.log"
    docker logs "$1" > "$log_file" 2>&1 || true
    echo "❌ $1 se ha detenido. Errores, en orden (la causa suele ser el PRIMERO con tipo):"
    grep -E '[A-Za-z]+(Error|Exception)\b|Error:|error:|ERROR' "$log_file" \
        | sed -E 's/^\([^)]*\) +//; s/^(ERROR|WARNING|INFO) [0-9-]+ [0-9:.]+ \[[^]]*\] //' \
        | grep -vE '^\s*$|^\s*Traceback|^\s+File "' | awk '!seen[$0]++' | head -n 12 | cut -c1-240 | sed 's/^/   /'
    echo "   Registro completo: less $log_file"
}

wait_ready() {   # $1 contenedor, $2 puerto
    for attempt in $(seq 1 90); do
        [[ "$(docker inspect -f '{{.State.Running}}' "$1" 2>/dev/null)" == "true" ]] || { show_failure "$1"; return 1; }
        curl -sf "http://localhost:$2/health" >/dev/null 2>&1 && { echo "✅ $1 listo (puerto $2)"; return 0; }
        if [[ "$(docker inspect -f '{{.State.Running}}' "$1" 2>/dev/null)" != "true" ]]; then
            show_failure "$1"
            return 1
        fi
        sleep 10
    done
    echo "⏳ $1 sigue arrancando tras 15 minutos: docker logs -f $1"
    return 1
}

echo "Esperando a que estén listos (la primera vez descargan modelos e imagen, ~5 GB)..."
wait_ready "$EMBED_CONTAINER" "$EMBED_PORT"
wait_ready "$RERANK_CONTAINER" "$RERANK_PORT"
wait_ready "$DOCLING_CONTAINER" "$DOCLING_PORT"

# Prueba rápida del reranker: debe puntuar más alto el fragmento que responde a la pregunta
echo
echo "Prueba del reranker (pregunta: ¿a qué hora empiezan las clases?):"
curl -s "http://localhost:${RERANK_PORT}/v1/rerank" -H "Content-Type: application/json" \
    -d "{\"model\": \"${RERANK_MODEL}\", \"query\": \"¿A qué hora empiezan las clases?\",
         \"documents\": [\"El huerto se riega cada dos días.\", \"Las clases comienzan a las 8:15.\"]}" \
    | python3 -c 'import json,sys
for r in json.load(sys.stdin)["results"]:
    print("   %.3f  %s" % (r["relevance_score"], r["document"]["text"]))' || echo "   (no se pudo probar)"

cat <<EOF

────────────────────────────────────────────────────────────────────────────
Configura Open WebUI: Panel de administración → Configuración → Documentos
────────────────────────────────────────────────────────────────────────────
 Embeddings
   Motor de embeddings ......... OpenAI
   URL ......................... http://host.docker.internal:${EMBED_PORT}/v1
   Clave ....................... sin-clave   (cualquier texto)
   Modelo de embeddings ........ ${EMBED_MODEL}
 Búsqueda y reranking
   Búsqueda híbrida ............ activada
   Motor de reranking .......... External (externo)
   URL del reranker ............ http://host.docker.internal:${RERANK_PORT}/v1/rerank
   Modelo de reranking ......... ${RERANK_MODEL}
 Extracción de contenido
   Motor ....................... Docling
   URL ......................... http://host.docker.internal:${DOCLING_PORT}
Guarda y pulsa "Reindexar" (los documentos ya subidos se vuelven a procesar
con el nuevo modelo de embeddings).
EOF