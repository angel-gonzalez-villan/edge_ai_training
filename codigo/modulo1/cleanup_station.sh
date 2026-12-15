#!/usr/bin/env bash
# =============================================================================
# Deja la estación como estaba antes del curso: borra todo lo que el curso ha instalado.
#
# Se ejecuta UNA vez, al final, desde la cuenta de administración de la estación:
#   sudo bash ~/edge_ai_training/codigo/modulo1/cleanup_station.sh                 # todo
#   sudo bash ~/edge_ai_training/codigo/modulo1/cleanup_station.sh --keep-models   # conserva modelos e imágenes
#
# Qué borra (primero lo enseña y pide confirmación):
#   - Los contenedores del curso y de los extras (vLLM, Open WebUI, ...) y los datos de Open WebUI
#   - Los usuarios creados con create_user.sh, con sus carpetas (trabajo, entornos de Python,
#     tokens de Hugging Face, copias del repositorio)
#   - /srv/ia: modelos descargados, caché de pip y registro de puestos   (salvo --keep-models)
#   - Las imágenes Docker del curso                                       (salvo --keep-models)
#   - Las reglas del cortafuegos para los puertos 8000-8003 y 3000-3003 (el 22, SSH, se mantiene)
#   Al final indica cómo borrar este repositorio (el último paso, a mano: el script se ejecuta desde él).
# Con --remove-vscode desinstala también VS Code (si se instaló en la estación con install_vscode.sh).
#
# NO toca: la cuenta de administración, el grupo docker, ni los paquetes básicos del sistema
# (git, python3-venv, curl...), que son útiles y pueden usarlos otros programas.
# =============================================================================
set -uo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "Ejecútalo con sudo desde la cuenta de administración:  sudo bash $0"
    exit 1
fi

KEEP_MODELS=0; REMOVE_VSCODE=0; ASSUME_YES=0
for arg in "$@"; do
    case "$arg" in
        --keep-models) KEEP_MODELS=1 ;;
        --remove-vscode) REMOVE_VSCODE=1 ;;
        --yes) ASSUME_YES=1 ;;
        *) echo "Opción desconocida: $arg  (usa --keep-models, --remove-vscode o --yes)"; exit 1 ;;
    esac
done

ADMIN_USER="${SUDO_USER:-root}"
BASE=/srv/ia
REPO_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
# Propietario del terminal: si se abrió dentro de la sesión de un usuario del curso (por ejemplo,
# con "su" desde su escritorio), al cerrar sus sesiones se cerraría también este script.
TTY_NAME=$(ps -o tty= -p $$ 2>/dev/null | tr -d ' ')
TTY_OWNER=""
[[ -n "$TTY_NAME" && "$TTY_NAME" != "?" ]] && TTY_OWNER=$(stat -c %U "/dev/$TTY_NAME" 2>/dev/null || echo "")
CONTAINER_PATTERN='^(vllm|open-webui|qwen4|vision|coder|autocomplete|embed|rerank|docling|mcpo)-|^(vllm-test|owui-test)$'
IMAGES=(
    "${VLLM_IMAGE:-nvcr.io/nvidia/vllm:26.05-py3}"
    "ghcr.io/open-webui/open-webui:main"
    "vllm/vllm-openai:qwen4"
    "quay.io/docling-project/docling-serve-cpu"
    "ghcr.io/open-webui/mcpo:main"
)

# --- Qué hay que borrar ---------------------------------------------------------
# Usuarios del curso: los que tienen ~/.zgx_course (lo crea configure_seat.sh). Nunca la
# cuenta de administración, root ni usuarios del sistema.
COURSE_USERS=()
for config in /home/*/.zgx_course; do
    [[ -f "$config" ]] || continue
    user=$(stat -c %U "$config")
    uid=$(id -u "$user" 2>/dev/null || echo 0)
    [[ "$user" == "$ADMIN_USER" || "$user" == root || "$uid" -lt 1000 ]] && continue
    COURSE_USERS+=("$user")
done
for user in "${COURSE_USERS[@]}"; do
    if [[ "$TTY_OWNER" == "$user" ]]; then
        echo "❌ Este terminal pertenece a la sesión de '$user', un usuario del curso que se va a borrar:"
        echo "   al cerrar sus sesiones se cerraría también este script a medio trabajo."
        echo "   Cierra la sesión de '$user' y entra con la cuenta de administración (en el escritorio"
        echo "   de la estación o por SSH); después, desde un terminal nuevo, repite el comando."
        exit 1
    fi
done
mapfile -t CONTAINERS < <(docker ps -a --format '{{.Names}}' 2>/dev/null | grep -E "$CONTAINER_PATTERN" || true)
mapfile -t VOLUMES < <(docker volume ls --format '{{.Name}}' 2>/dev/null | grep -E '^open-webui-|^owui-test$' || true)
PRESENT_IMAGES=()
if (( ! KEEP_MODELS )); then
    for image in "${IMAGES[@]}"; do
        docker image inspect "$image" >/dev/null 2>&1 && PRESENT_IMAGES+=("$image")
    done
fi

echo "════════════════════════════════════════════════════════════════════"
echo " LIMPIEZA DE LA ESTACIÓN $(hostname) — se borrará:"
echo "════════════════════════════════════════════════════════════════════"
echo " Usuarios del curso y sus carpetas: ${COURSE_USERS[*]:-(ninguno)}"
echo " Contenedores:                      ${CONTAINERS[*]:-(ninguno)}"
echo " Datos de Open WebUI (volúmenes):   ${VOLUMES[*]:-(ninguno)}"
if (( KEEP_MODELS )); then
    echo " Modelos e imágenes Docker:         SE CONSERVAN (--keep-models)"
    [[ -d "$BASE" ]] && echo " En $BASE solo se borran:         caché de pip y registro de puestos"
else
    [[ -d "$BASE" ]] && echo " Modelos y cachés compartidas:      $BASE ($(du -sh "$BASE" 2>/dev/null | cut -f1))"
    echo " Imágenes Docker:                   ${PRESENT_IMAGES[*]:-(ninguna)}"
fi
echo " Reglas del cortafuegos:            puertos 8000-8003 y 3000-3003 (si existen)"
(( REMOVE_VSCODE )) && echo " VS Code:                           paquete 'code' y repositorio de Microsoft"
echo " Restos en la cuenta $ADMIN_USER:     herramientas y descargas del curso (el repositorio, al final a mano)"
echo "════════════════════════════════════════════════════════════════════"
echo " ⚠️  No se puede deshacer. Si alguien quiere conservar sus scripts, que los copie antes"
echo "    a su portátil (por ejemplo: scp -r <usuario>@<IP>:~/trabajo .)"
echo

if (( ! ASSUME_YES )); then
    read -r -p "Escribe BORRAR para continuar: " answer
    [[ "$answer" == "BORRAR" ]] || { echo "Cancelado: no se ha borrado nada."; exit 0; }
fi

# --- 1. Contenedores y volúmenes --------------------------------------------------
for container in "${CONTAINERS[@]}"; do
    docker rm -f "$container" >/dev/null 2>&1 && echo "🗑️  Contenedor $container"
done
for volume in "${VOLUMES[@]}"; do
    docker volume rm "$volume" >/dev/null 2>&1 && echo "🗑️  Volumen $volume"
done

# --- 2. Usuarios del curso ----------------------------------------------------------
for user in "${COURSE_USERS[@]}"; do
    # Cierra sus sesiones y procesos (terminales, VS Code, descargas, servidores MCP...)
    loginctl terminate-user "$user" >/dev/null 2>&1 || true
    pkill -KILL -u "$user" >/dev/null 2>&1 || true
    sleep 1
    if userdel -r "$user" >/dev/null 2>&1 || ! id "$user" >/dev/null 2>&1; then
        echo "🗑️  Usuario $user y su carpeta"
    else
        echo "⚠️  No se pudo borrar el usuario $user (¿sigue conectado?). Repite: sudo userdel -r $user"
    fi
done

# --- 3. Modelos, cachés e imágenes ---------------------------------------------------
if [[ -d "$BASE" ]]; then
    if (( KEEP_MODELS )); then
        rm -rf "$BASE/pip-cache" "$BASE/seats"
        mkdir -p "$BASE/seats"; chgrp docker "$BASE/seats" 2>/dev/null; chmod 3775 "$BASE/seats"
        echo "🗑️  Caché de pip y registro de puestos (modelos conservados en $BASE/hf-cache)"
    else
        rm -rf "$BASE" && echo "🗑️  $BASE (modelos y cachés compartidas)"
    fi
fi
for image in "${PRESENT_IMAGES[@]}"; do
    docker image rm "$image" >/dev/null 2>&1 && echo "🗑️  Imagen $image"
done
(( KEEP_MODELS )) || docker image prune -f >/dev/null 2>&1 || true

# --- 4. Cortafuegos -------------------------------------------------------------------
if command -v ufw >/dev/null 2>&1 && ufw status 2>/dev/null | grep -q "Status: active"; then
    ufw delete allow 8000:8003/tcp >/dev/null 2>&1 || true
    ufw delete allow 3000:3003/tcp >/dev/null 2>&1 || true
    echo "🗑️  Reglas del cortafuegos 8000-8003 y 3000-3003 (SSH sigue permitido)"
fi

# --- 5. VS Code (opcional) --------------------------------------------------------------
if (( REMOVE_VSCODE )); then
    apt-get purge -y -qq code >/dev/null 2>&1 && echo "🗑️  VS Code"
    rm -f /etc/apt/sources.list.d/vscode.sources /etc/apt/sources.list.d/vscode.list /usr/share/keyrings/microsoft.gpg
fi

# --- 6. Restos en la cuenta de administración ------------------------------------------------
ADMIN_HOME=$(getent passwd "$ADMIN_USER" | cut -d: -f6)
if [[ -n "$ADMIN_HOME" && "$ADMIN_HOME" != / ]]; then
    rm -rf "$ADMIN_HOME/.cache/zgx-hf-tools" "$ADMIN_HOME/.venv-reference" \
           "$ADMIN_HOME"/edge_ai_training-main.zip 2>/dev/null || true
fi

echo
echo "✅ Estación limpia."
echo "   Último paso, el repositorio del curso de esta cuenta:  rm -rf $REPO_DIR"
echo "   (Si iniciaste sesión en Hugging Face con esta cuenta:  hf auth logout)"