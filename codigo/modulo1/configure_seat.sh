#!/usr/bin/env bash
# =============================================================================
# Asigna (o cambia) el PUESTO de tu usuario en la estación.
#
# El puesto decide TUS puertos y los nombres de TUS contenedores, para que dos
# personas en la misma estación no se pisen:
#
#     Puesto | vLLM (API) | Open WebUI (web)
#     -------+------------+-----------------
#        1   |    8000    |      3000
#        2   |    8001    |      3001
#        3   |    8002    |      3002
#        4   |    8003    |      3003
#
# Uso:   bash ~/edge_ai_training/codigo/modulo1/configure_seat.sh <1|2|3|4>
#        source ~/.zgx_course        (o cierra y abre la terminal)
#
# Lo ejecuta automáticamente create_user.sh; puedes volver a ejecutarlo para
# cambiar de puesto.
# =============================================================================
set -euo pipefail

SEAT="${1:-}"
if [[ ! "$SEAT" =~ ^[1-4]$ ]]; then
    echo "Uso: bash configure_seat.sh <1|2|3|4>"
    exit 1
fi

BASE=/srv/ia
REGISTRY="$BASE/seats"
REPO_DIR="$(cd "$(dirname "$0")/../.." && pwd)"

if [[ -d "$REGISTRY" && -w "$REGISTRY" ]]; then
    if [[ -f "$REGISTRY/$SEAT" && "$(cat "$REGISTRY/$SEAT")" != "$USER" ]]; then
        echo "❌ El puesto $SEAT ya está asignado a '$(cat "$REGISTRY/$SEAT")'."
        echo "   Puestos ocupados en esta estación:"
        for f in "$REGISTRY"/*; do [[ -f "$f" ]] && echo "     puesto $(basename "$f"): $(cat "$f")"; done
        echo "   Elige uno libre."
        exit 1
    fi
    # Liberamos el puesto que tuviéramos antes (si cambiamos de puesto)
    for f in "$REGISTRY"/*; do
        if [[ -f "$f" && "$(cat "$f")" == "$USER" ]]; then rm -f "$f"; fi
    done
    echo "$USER" > "$REGISTRY/$SEAT"
    HF_HUB="$BASE/hf-cache/hub"
    PIP_CACHE="$BASE/pip-cache"
else
    echo "⚠️  No existe la carpeta compartida $BASE: se usará la configuración local de tu usuario."
    echo "   (No se puede comprobar si otra persona usa el mismo puesto: acordadlo en voz alta)."
    HF_HUB="$HOME/.cache/huggingface/hub"
    PIP_CACHE="$HOME/.cache/pip"
fi

VLLM_PORT=$((8000 + SEAT - 1))
WEB_PORT=$((3000 + SEAT - 1))

cat > "$HOME/.zgx_course" <<EOF
# Configuración del curso IA - HP ZGX Nano (generada por configure_seat.sh)
# Para cambiar de puesto, vuelve a ejecutar configure_seat.sh (no edites a mano).
export SEAT=$SEAT
export VLLM_PORT=$VLLM_PORT
export WEB_PORT=$WEB_PORT
export VLLM_CONTAINER=vllm-$USER
export WEB_CONTAINER=open-webui-$USER
export VLLM_URL=http://localhost:$VLLM_PORT/v1
export HF_HUB_CACHE=$HF_HUB
export PIP_CACHE_DIR=$PIP_CACHE
EOF

if ! grep -qs 'zgx_course' "$HOME/.bashrc"; then
    printf '\n# Curso IA - HP ZGX Nano\n[ -f ~/.zgx_course ] && . ~/.zgx_course\n' >> "$HOME/.bashrc"
fi

# Carpeta de trabajo con una copia del código: el repositorio queda intacto para recibir
# las soluciones con git pull sin conflictos
if [[ ! -d "$HOME/trabajo" ]]; then
    mkdir -p "$HOME/trabajo"
    cp -r "$REPO_DIR/codigo/." "$HOME/trabajo/"
    find "$HOME/trabajo" -name '*.sh' -exec sed -i 's/\r$//' {} +
fi

IP=$(hostname -I 2>/dev/null | awk '{print $1}')
cat <<EOF

✅ Usuario '$USER' configurado en el PUESTO $SEAT
   ┌──────────────────────┬──────────────────────────────────────┐
   │ Tu API de vLLM       │ http://${IP:-<IP>}:$VLLM_PORT/v1
   │ Tu Open WebUI        │ http://${IP:-<IP>}:$WEB_PORT
   │ Tus contenedores     │ vllm-$USER  ·  open-webui-$USER
   │ Tu carpeta de trabajo│ ~/trabajo
   │ Repositorio del curso│ $REPO_DIR
   └──────────────────────┴──────────────────────────────────────┘
   Para aplicar los cambios en ESTA terminal:  source ~/.zgx_course
EOF
