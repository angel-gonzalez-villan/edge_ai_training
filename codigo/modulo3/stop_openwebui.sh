#!/usr/bin/env bash
# Para TU Open WebUI (no toca el de otras personas).
#   bash stop_openwebui.sh           -> para y elimina el contenedor (cuentas y chats SE CONSERVAN)
#   bash stop_openwebui.sh --delete  -> además borra TODOS tus datos de Open WebUI (usuarios, chats, documentos)
CONTAINER="${WEB_CONTAINER:-open-webui-$USER}"
docker rm -f "$CONTAINER" >/dev/null 2>&1 && echo "Contenedor '$CONTAINER' eliminado." || echo "No había contenedor '$CONTAINER'."
if [[ "${1:-}" == "--delete" ]]; then
    read -r -p "¿Seguro que quieres borrar TODOS los datos de '$CONTAINER'? (escribe SI): " answer
    if [[ "$answer" == "SI" ]]; then docker volume rm "$CONTAINER" && echo "Datos borrados."; else echo "Cancelado."; fi
fi
