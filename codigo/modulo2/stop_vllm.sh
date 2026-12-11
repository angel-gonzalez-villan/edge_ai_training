#!/usr/bin/env bash
# Para y elimina TU servidor vLLM (libera memoria de la estación).
# No toca los servidores de otras personas.
# Uso: bash stop_vllm.sh
CONTAINER="${VLLM_CONTAINER:-vllm-$USER}"
if docker rm -f "$CONTAINER" >/dev/null 2>&1; then
    echo "Servidor '$CONTAINER' detenido y eliminado."
else
    echo "No había ningún contenedor llamado '$CONTAINER'."
fi
echo "Servidores vLLM que siguen en marcha en la estación:"
docker ps --format '   {{.Names}}  {{.Ports}}' | grep -E '^ +vllm-' || echo "   (ninguno)"
free -h | head -n 2
