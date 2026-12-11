#!/usr/bin/env bash
# =============================================================================
# Crea el usuario de Linux de un/a docente (o de una pareja) y le asigna un PUESTO.
#
#   - Si sois DOS personas con DOS portátiles  -> un usuario cada una (puestos 1 y 2).
#   - Si sois DOS personas con UN solo portátil -> un único usuario para la pareja (puesto 1).
#
# Se ejecuta UNA vez por usuario, desde la cuenta de administración de la estación,
# con el repositorio del curso ya descargado en su carpeta personal:
#
#   ssh <cuenta_admin>@<IP>
#   git clone https://github.com/angel-gonzalez-villan/edge_ai_training
#   sudo bash ~/edge_ai_training/codigo/modulo1/create_user.sh <usuario> <puesto>
#
#   Ejemplos:   sudo bash .../create_user.sh ana 1
#               sudo bash .../create_user.sh luis 2
#               sudo bash .../create_user.sh ana_luis 1     (pareja con un portátil)
#
# La primera vez que se ejecuta en una estación también la prepara para el curso
# (paquetes que falten, carpetas compartidas en /srv/ia y puertos del cortafuegos).
# El usuario nuevo recibe su propia copia del repositorio en ~/edge_ai_training.
#
# Después: exit  y entrar con el usuario nuevo:  ssh ana@<IP>
# =============================================================================
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "Ejecútalo con sudo:  sudo bash $0 <usuario> <puesto>"
    exit 1
fi

NEW_USER="${1:-}"
SEAT="${2:-}"
if [[ ! "$NEW_USER" =~ ^[a-z][a-z0-9_]{1,30}$ ]]; then
    echo "❌ Nombre de usuario no válido: usa minúsculas, números o '_', sin espacios ni tildes (p. ej. ana, luis, ana_luis)."
    exit 1
fi
if [[ ! "$SEAT" =~ ^[1-4]$ ]]; then
    echo "❌ El puesto debe ser 1, 2, 3 o 4."
    exit 1
fi

BASE=/srv/ia
REGISTRY="$BASE/seats"
REPO_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
REPO_NAME=edge_ai_training

if [[ -f "$REGISTRY/$SEAT" && "$(cat "$REGISTRY/$SEAT")" != "$NEW_USER" ]]; then
    echo "❌ El puesto $SEAT ya pertenece a '$(cat "$REGISTRY/$SEAT")'. Elige otro."
    exit 1
fi

# --- Preparación de la estación (solo hace algo la primera vez) ---------------
# Paquetes del sistema que usa el curso y que pueden faltar en una instalación limpia
PACKAGES=(git python3-venv python3-pip acl curl jq htop)
MISSING=()
for pkg in "${PACKAGES[@]}"; do
    dpkg -s "$pkg" >/dev/null 2>&1 || MISSING+=("$pkg")
done
if (( ${#MISSING[@]} )); then
    echo "ℹ️  Instalando paquetes que faltan en la estación: ${MISSING[*]}"
    if apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${MISSING[@]}" >/dev/null; then
        echo "✅ Paquetes instalados."
    else
        echo "⚠️  No se pudieron instalar (¿hay Internet?). Puedes continuar, pero avisa al formador."
    fi
fi

# Acceso a Docker (contenedores y GPU). El grupo docker es también el grupo del curso.
if ! getent group docker >/dev/null; then
    echo "ℹ️  No existía el grupo 'docker': se crea y se reinicia Docker para que lo use."
    groupadd docker
    systemctl restart docker
fi
SOCKET_GROUP=$(stat -c %G /var/run/docker.sock 2>/dev/null || echo "")
if [[ -n "$SOCKET_GROUP" && "$SOCKET_GROUP" != "docker" ]]; then
    echo "⚠️  /var/run/docker.sock pertenece al grupo '$SOCKET_GROUP' (debería ser 'docker'). Se corrige."
    chgrp docker /var/run/docker.sock
fi

# Carpetas compartidas: los modelos y la caché de pip se descargan una sola vez por estación
if [[ ! -d "$REGISTRY" ]]; then
    echo "ℹ️  Primera vez en esta estación: se crean las carpetas compartidas en $BASE."
fi
mkdir -p "$BASE/hf-cache/hub" "$BASE/pip-cache" "$REGISTRY"
chmod 755 "$BASE"
chgrp docker "$BASE/hf-cache" "$BASE/hf-cache/hub" "$BASE/pip-cache" "$REGISTRY"
chmod 2775 "$BASE/hf-cache" "$BASE/hf-cache/hub" "$BASE/pip-cache"
# Escritura para todo el grupo también en ficheros nuevos, incluidos los que crean los contenedores como root
if command -v setfacl >/dev/null; then
    setfacl -m g:docker:rwX -m d:g:docker:rwX "$BASE/hf-cache" "$BASE/hf-cache/hub" "$BASE/pip-cache"
fi
# Registro de puestos: cada usuario solo puede borrar su propio fichero (bit sticky)
chmod 3775 "$REGISTRY"

# Puertos del curso en el cortafuegos (solo si está activo)
if command -v ufw >/dev/null && ufw status 2>/dev/null | grep -q "Status: active"; then
    ufw allow 22/tcp >/dev/null
    ufw allow 8000:8003/tcp >/dev/null
    ufw allow 3000:3003/tcp >/dev/null
fi

# --- Usuario --------------------------------------------------------------------
if id "$NEW_USER" >/dev/null 2>&1; then
    echo "ℹ️  El usuario '$NEW_USER' ya existe: solo se actualiza su configuración."
    echo "   Si tenía sesiones abiertas (terminal o VS Code), tendrá que cerrarlas y volver a entrar"
    echo "   para que el grupo docker tenga efecto (en VS Code: F1 → 'Remote-SSH: Kill VS Code Server on Host')."
else
    useradd --create-home --shell /bin/bash "$NEW_USER"
    echo "Elige la contraseña de '$NEW_USER' (no se ve al escribir):"
    until passwd "$NEW_USER"; do echo "Inténtalo de nuevo."; done
fi
USER_HOME=$(getent passwd "$NEW_USER" | cut -d: -f6)

usermod -aG docker "$NEW_USER"
if ! id -nG "$NEW_USER" | tr ' ' '\n' | grep -qx docker; then
    echo "❌ No se ha podido añadir '$NEW_USER' al grupo docker."
    exit 1
fi
# Prueba real: 'sudo -u' abre una sesión nueva, así que ya incluye el grupo recién añadido
if sudo -u "$NEW_USER" -H docker info >/dev/null 2>&1; then
    echo "✅ '$NEW_USER' puede usar Docker."
else
    echo "❌ '$NEW_USER' está en el grupo docker pero Docker no le responde. Revisa: systemctl status docker"
    exit 1
fi

# Copia propia del repositorio del curso (con su historial git, para recibir las soluciones con git pull)
USER_REPO="$USER_HOME/$REPO_NAME"
if [[ "$REPO_DIR" != "$USER_REPO" && ! -e "$USER_REPO" ]]; then
    cp -a "$REPO_DIR" "$USER_REPO"
    chown -R "$NEW_USER:$NEW_USER" "$USER_REPO"
    find "$USER_REPO" -name '*.sh' -exec sed -i 's/\r$//' {} +
    echo "✅ Repositorio del curso copiado en $USER_REPO"
elif [[ -e "$USER_REPO" ]]; then
    echo "ℹ️  '$NEW_USER' ya tiene el repositorio en $USER_REPO: no se toca."
fi

sudo -u "$NEW_USER" -H bash "$USER_REPO/codigo/modulo1/configure_seat.sh" "$SEAT"

echo
echo "Siguiente paso:  exit   y luego   ssh $NEW_USER@$(hostname -I | awk '{print $1}')"