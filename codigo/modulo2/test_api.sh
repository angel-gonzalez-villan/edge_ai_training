#!/usr/bin/env bash
# =============================================================================
# Ejercicio 2.3 - Pruebas de la API REST con curl (Linux / macOS / estación)
#
# Uso:
#   bash test_api.sh                         # TU servidor (tu puerto: echo $VLLM_PORT)
#   bash test_api.sh localhost 8001          # el servidor de tu compañero/a (puerto 8001)
#   bash test_api.sh 192.168.1.50 8000       # otra estación, puesto 1
#   API_KEY=claveSecreta bash test_api.sh
# =============================================================================
HOST="${1:-localhost}"
PORT="${2:-${VLLM_PORT:-8000}}"
BASE="http://${HOST}:${PORT}"
echo "Probando el servidor ${BASE}"
AUTH=()
if [[ -n "${API_KEY:-}" ]]; then AUTH=(-H "Authorization: Bearer ${API_KEY}"); fi

title() { printf '\n\033[1;34m### %s\033[0m\n' "$1"; }

title "1. ¿Está vivo el servidor?  GET /health  (200 = sí; no devuelve texto)"
curl -s -o /dev/null -w "Código HTTP: %{http_code}\n" "${BASE}/health"

title "2. ¿Qué modelo sirve?  GET /v1/models"
MODELS_RESPONSE=$(curl -s "${AUTH[@]}" "${BASE}/v1/models")
echo "$MODELS_RESPONSE" | python3 -m json.tool
MODEL=$(echo "$MODELS_RESPONSE" | python3 -c "import sys, json; print(json.load(sys.stdin)['data'][0]['id'])")
echo "Modelo detectado: $MODEL"

title "3. Chat  POST /v1/chat/completions"
curl -s "${BASE}/v1/chat/completions" "${AUTH[@]}" \
    -H "Content-Type: application/json" \
    -d '{
          "model": "'"${MODEL}"'",
          "messages": [
            {"role": "system", "content": "Eres un profesor de matemáticas. Responde en una sola frase."},
            {"role": "user", "content": "¿Cuánto es 12 x 17 y cómo lo calculo de cabeza?"}
          ],
          "max_tokens": 120,
          "temperature": 0.2
        }' | python3 -m json.tool

title "4. Solo el texto de la respuesta (extraído con Python)"
curl -s "${BASE}/v1/chat/completions" "${AUTH[@]}" \
    -H "Content-Type: application/json" \
    -d '{"model": "'"${MODEL}"'", "messages": [{"role": "user", "content": "Di hola en tres idiomas."}], "max_tokens": 60}' \
  | python3 -c "import sys, json; r = json.load(sys.stdin); print(r['choices'][0]['message']['content']); print('Tokens usados:', r['usage'])"

title "5. ¿Cuántos tokens ocupa un texto?  POST /tokenize  (específico de vLLM)"
curl -s "${BASE}/tokenize" "${AUTH[@]}" \
    -H "Content-Type: application/json" \
    -d '{"model": "'"${MODEL}"'", "prompt": "La inteligencia artificial local protege los datos del alumnado."}' \
  | python3 -c "import sys, json; r = json.load(sys.stdin); print('Tokens:', r['count'])"

title "6. Métricas del servidor  GET /metrics  (peticiones en curso, en espera...)"
curl -s "${BASE}/metrics" | grep -E '^vllm:(num_requests_running|num_requests_waiting|prompt_tokens_total|generation_tokens_total)' || echo "(sin métricas)"

title "7. Respuesta en streaming (token a token). Observa cómo llegan los trozos."
curl -sN "${BASE}/v1/chat/completions" "${AUTH[@]}" \
    -H "Content-Type: application/json" \
    -d '{"model": "'"${MODEL}"'", "messages": [{"role": "user", "content": "Cuenta del 1 al 10 en palabras."}], "max_tokens": 60, "stream": true}' \
  | head -n 8
echo "... (cortado)"
