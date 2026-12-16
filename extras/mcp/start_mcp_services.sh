#!/usr/bin/env bash
# =============================================================================
# EXTRA — Servidores MCP para Open WebUI:
#   1. grades_server.py (calificaciones seudonimizadas) -> MCP nativo (Streamable HTTP)
#      en el puerto  tu puerto + 400  (8400, 8401...)
#   2. mcp-server-time (fecha y hora) a través de mcpo, que traduce MCP a OpenAPI,
#      en el puerto  tu puerto + 500  (8500, 8501...)
#
#   bash start_mcp_services.sh          # lanzar los dos y mostrar cómo añadirlos a Open WebUI
#   bash start_mcp_services.sh --stop   # pararlos
#
# Open WebUI llega a ellos desde su contenedor con host.docker.internal: no hace falta
# abrir estos puertos en el cortafuegos.
# =============================================================================
set -euo pipefail

[[ -f "$HOME/.zgx_course" ]] && . "$HOME/.zgx_course"

BASE_PORT="${VLLM_PORT:-8000}"
export MCP_PORT="${MCP_PORT:-$((BASE_PORT + 400))}"
MCPO_PORT="${MCPO_PORT:-$((BASE_PORT + 500))}"
MCPO_CONTAINER="mcpo-$USER"
TIMEZONE="${TIMEZONE:-Europe/Madrid}"
VENV="${VENV:-$HOME/trabajo/.venv}"
HERE="$(cd "$(dirname "$0")" && pwd)"
PID_FILE="$HOME/.mcp-grades.pid"
LOG_FILE="$HOME/mcp-grades.log"

stop_grades() {
    if [[ -f "$PID_FILE" ]] && kill "$(cat "$PID_FILE")" 2>/dev/null; then
        echo "Servidor MCP de calificaciones parado."
    fi
    rm -f "$PID_FILE"
}

if [[ "${1:-}" == "--stop" ]]; then
    stop_grades
    docker rm -f "$MCPO_CONTAINER" >/dev/null 2>&1 && echo "mcpo parado." || true
    exit 0
fi

# --- 1. Servidor de calificaciones (Python, en el entorno virtual del curso) ------------
if [[ ! -x "$VENV/bin/python" ]]; then
    echo "❌ No encuentro el entorno virtual $VENV (módulo 1, práctica 1.3). Indica otro con VENV=..."
    exit 1
fi
"$VENV/bin/python" -c "import mcp.server" 2>/dev/null || {
    echo "Instalando la librería mcp en $VENV ..."
    "$VENV/bin/pip" install -q "mcp>=2.3"
}
stop_grades
nohup "$VENV/bin/python" "$HERE/grades_server.py" --http > "$LOG_FILE" 2>&1 &
echo $! > "$PID_FILE"

# --- 2. mcp-server-time a través de mcpo (Docker) ------------------------------------
docker rm -f "$MCPO_CONTAINER" >/dev/null 2>&1 || true
docker run -d --name "$MCPO_CONTAINER" -p "${MCPO_PORT}:8000" \
    ghcr.io/open-webui/mcpo:main --port 8000 \
    -- uvx mcp-server-time --local-timezone="$TIMEZONE" >/dev/null

# --- Esperar y comprobar ------------------------------------------------------------
echo "Esperando a los servidores (la primera vez mcpo descarga mcp-server-time)..."
for _ in $(seq 1 30); do
    grades_ok=0; time_ok=0
    curl -s -o /dev/null -w '%{http_code}' -X POST "http://localhost:${MCP_PORT}/mcp" \
        -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' \
        -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"check","version":"1"}}}' \
        | grep -q 200 && grades_ok=1
    curl -sf "http://localhost:${MCPO_PORT}/openapi.json" >/dev/null 2>&1 && time_ok=1
    (( grades_ok && time_ok )) && break
    sleep 3
done
(( grades_ok )) && echo "✅ Calificaciones (MCP)  http://localhost:${MCP_PORT}/mcp" \
                || echo "❌ El servidor de calificaciones no responde: cat $LOG_FILE"
(( time_ok ))   && echo "✅ Hora (mcpo/OpenAPI)   http://localhost:${MCPO_PORT}/docs" \
                || echo "❌ mcpo no responde: docker logs $MCPO_CONTAINER"

cat <<EOF

────────────────────────────────────────────────────────────────────────────
Añádelos a Open WebUI: Panel de administración → Configuración → Integraciones
→ Herramientas → "+"
────────────────────────────────────────────────────────────────────────────
 Calificaciones   Tipo: MCP (Streamable HTTP)
                  URL:  http://host.docker.internal:${MCP_PORT}/mcp
                  Autenticación: ninguna · ID de conexión: notas
 Hora             Tipo: OpenAPI
                  URL:  http://host.docker.internal:${MCPO_PORT}
                  Autenticación: ninguna
Después, en un chat: "+" → Herramientas → activa las dos.
EOF