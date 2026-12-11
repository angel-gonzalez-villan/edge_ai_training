#!/usr/bin/env bash
# Módulo 1 - Diagnóstico rápido de la estación HP ZGX Nano.
# Uso:  bash diagnostics.sh
# No modifica nada: solo muestra información del sistema.

section() { printf '\n==================== %s ====================\n' "$1"; }

section "EQUIPO"
echo "Nombre del equipo : $(hostname)"
echo "Usuario           : $(whoami)"
echo "Arquitectura      : $(uname -m)   (esperado: aarch64 = ARM de 64 bits)"
echo "Sistema operativo : $(. /etc/os-release && echo "$PRETTY_NAME")"
echo "Núcleo (kernel)   : $(uname -r)"

section "RED"
echo "Direcciones IP (compártelas con tu grupo):"
hostname -I | tr ' ' '\n' | grep -v '^$' | sed 's/^/   - /'

section "CPU"
lscpu | grep -E 'Model name|^CPU\(s\)|Thread|Core' | sed 's/^/   /'

section "MEMORIA (unificada CPU+GPU)"
free -h

section "DISCO"
df -h / "$HOME" 2>/dev/null | awk 'NR==1 || !seen[$0]++'

section "GPU (nvidia-smi)"
if command -v nvidia-smi >/dev/null 2>&1; then
    nvidia-smi
    echo
    echo "NOTA: en la ZGX Nano la memoria es UNIFICADA. Es normal que nvidia-smi"
    echo "      muestre 'Not Supported' o 'N/A' en el uso de memoria. Usa 'free -h'."
else
    echo "nvidia-smi no encontrado: ¿están instalados los drivers de NVIDIA?"
fi

section "CUDA"
if command -v nvcc >/dev/null 2>&1; then nvcc --version | tail -n 2; else echo "nvcc no está en el PATH (no es imprescindible para el curso)"; fi

section "DOCKER"
if docker info >/dev/null 2>&1; then
    echo "Docker OK. Contenedores en marcha en la estación (de todos los usuarios):"
    docker ps --format '   {{.Names}}\t{{.Status}}\t{{.Ports}}'
elif id -nG "$USER" | tr ' ' '\n' | grep -qx docker && ! id -nG | tr ' ' '\n' | grep -qx docker; then
    echo "Estás en el grupo docker, pero esta sesión es anterior: cierra la sesión y vuelve a entrar"
    echo "(en VS Code: F1 → 'Remote-SSH: Kill VS Code Server on Host' y reconecta)."
elif ! id -nG "$USER" | tr ' ' '\n' | grep -qx docker; then
    echo "Tu usuario NO está en el grupo docker. Desde la cuenta de administración de la estación:"
    echo "   sudo bash ~/edge_ai_training/codigo/modulo1/create_user.sh $USER <tu_puesto>"
else
    echo "Docker no responde (¿está arrancado? systemctl status docker)."
fi

section "MI PUESTO"
if [[ -n "${SEAT:-}" ]]; then
    echo "   Usuario $USER -> puesto $SEAT"
    echo "   vLLM: puerto $VLLM_PORT (contenedor $VLLM_CONTAINER)"
    echo "   Open WebUI: puerto $WEB_PORT (contenedor $WEB_CONTAINER)"
else
    echo "   Sin puesto configurado. Ejecuta: bash ~/edge_ai_training/codigo/modulo1/configure_seat.sh <1|2|3|4>"
fi
if [[ -d /srv/ia/seats ]]; then
    echo "   Puestos ocupados en la estación:"
    for f in /srv/ia/seats/*; do [[ -f "$f" ]] && echo "     puesto $(basename "$f"): $(cat "$f")"; done
fi

section "PYTHON"
python3 --version
echo "Entorno virtual activo: ${VIRTUAL_ENV:-ninguno}"

MODEL_CACHE="${HF_HUB_CACHE:-$HOME/.cache/huggingface/hub}"
section "MODELOS DESCARGADOS ($MODEL_CACHE)"
if ls "$MODEL_CACHE" 2>/dev/null | grep -q '^models--'; then
    ls -1 "$MODEL_CACHE" | grep '^models--' | sed 's/^models--/   /; s/--/\//'
    du -sh "$MODEL_CACHE" 2>/dev/null | sed 's/^/   Tamaño total: /'
else
    echo "   (ninguno todavía)"
fi
