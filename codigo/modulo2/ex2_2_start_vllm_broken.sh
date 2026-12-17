#!/usr/bin/env bash
# =============================================================================
# Ejercicio 2.2 - "El servidor que no arranca"   (VERSIÓN CON ERRORES)
#
# Este script debería lanzar TU servidor vLLM con el modelo Qwen2.5-7B-Instruct,
# accesible en TU puerto de la estación (echo $VLLM_PORT)... pero tiene 4 ERRORES.
#
# Tu misión (si compartís usuario, en pareja):
#   1. Ejecútalo:            bash ex2_2_start_vllm_broken.sh
#   2. Lee los mensajes y el registro:   docker logs --tail 60 $VLLM_CONTAINER
#   3. Corrige UN error, vuelve a ejecutar, y repite hasta que veas "✅ Servidor listo".
#   4. Anota en el cuaderno de grupo cada error: síntoma -> causa -> solución.
#
# Pistas generales (léelas solo si te atascas):
#   - Compara con los comandos de la guía del módulo 2 y con 'docker run --help'.
#   - Los errores reales casi siempre están en las ÚLTIMAS líneas del registro.
#   - Un modelo de 7.000 millones de parámetros, ¿cuánto contexto admite? Mira su
#     ficha en huggingface.co (fichero config.json -> max_position_embeddings).
# =============================================================================
set -euo pipefail

CONTAINER="${VLLM_CONTAINER:-vllm-$USER}"     # tu contenedor (no toques el de tu compañero/a)
IMAGE="${VLLM_IMAGE:-nvcr.io/nvidia/vllm:26.05-py3}"
MODEL="Qwen/Qwen2.5-7B-Instruc"
PORT="${VLLM_PORT:-8000}"                     # tu puerto (según tu puesto)
GPU_MEM=0.3
MAX_CONTEXT=200000
HF_HUB="${HF_HUB_CACHE:-$HOME/.cache/huggingface/hub}"

docker rm -f "$CONTAINER" >/dev/null 2>&1 || true

# (Comprobación, sin errores) ¿Responde ya otro servicio en tu puerto? Por ejemplo, un servidor
# de Kubernetes que no aparece en docker ps. Si es así, el resto del ejercicio no tendría sentido.
if curl -s -m 3 -o /dev/null "http://localhost:${PORT}/" 2>/dev/null; then
    echo "❌ Ya hay otro servicio respondiendo en el puerto $PORT. Avisa al formador (o usa VLLM_PORT=8005)."
    exit 1
fi

echo "Lanzando $MODEL ..."
docker run -d --name "$CONTAINER" \
    --ipc=host \
    -e HF_TOKEN="${HF_TOKEN:-}" \
    -v "${HF_HUB}:/root/.cache/huggingface/hub" \
    "$IMAGE" \
    vllm serve "$MODEL" \
        --host 0.0.0.0 \
        --port 8000 \
        --gpu-memory-utilization "$GPU_MEM" \
        --max-model-len "$MAX_CONTEXT" \
        --enable-auto-tool-choice --tool-call-parser hermes

# ---------------- A partir de aquí NO hay errores: solo espera y avisa ----------------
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
echo "Esperando a que el servidor esté listo. Detalle con: docker logs -f $CONTAINER"
for attempt in $(seq 1 90); do
    # Primero, que TU contenedor siga vivo (si se ha caído, lo que responda en el puerto no es tuyo)
    if [[ "$(docker inspect -f '{{.State.Running}}' "$CONTAINER" 2>/dev/null)" != "true" ]]; then
        show_failure "El contenedor se ha detenido."
        exit 1
    fi
    if docker logs "$CONTAINER" 2>&1 | grep -q "Engine core initialization failed"; then
        show_failure "vLLM no ha podido arrancar el motor del modelo."
        exit 1
    fi
    if curl -sf "http://localhost:${PORT}/health" >/dev/null 2>&1; then
        MODELS_JSON=$(curl -s "http://localhost:${PORT}/v1/models")
        if ! grep -qF "\"$MODEL\"" <<< "$MODELS_JSON"; then
            echo
            echo "❌ En el puerto $PORT responde OTRO servidor, no el tuyo. Avisa al formador."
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
