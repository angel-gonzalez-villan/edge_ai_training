#!/usr/bin/env bash
# =============================================================================
# Crea el usuario de Linux de un/a docente (o de una pareja) y le asigna un PUESTO.
#
#   - Si sois DOS personas con DOS portátiles  -> un usuario cada una (puestos 1 y 2).
#   - Si sois DOS personas con UN solo portátil -> un único usuario para la pareja (puesto 1).
#
# Se ejecuta UNA vez por usuario, desde la cuenta de arranque 'formacion'
# (que tiene permisos de administración):
#
#   ssh formacion@<IP>
#   sudo bash /srv/ia/material/codigo/modulo1/create_user.sh <usuario> <puesto>
#
#   Ejemplos:   sudo bash .../create_user.sh ana 1
#               sudo bash .../create_user.sh luis 2
#               sudo bash .../create_user.sh ana_luis 1     (pareja con un portátil)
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

REGISTRY=/srv/ia/seats
if [[ -f "$REGISTRY/$SEAT" && "$(cat "$REGISTRY/$SEAT")" != "$NEW_USER" ]]; then
    echo "❌ El puesto $SEAT ya pertenece a '$(cat "$REGISTRY/$SEAT")'. Elige otro."
    exit 1
fi

if id "$NEW_USER" >/dev/null 2>&1; then
    echo "ℹ️  El usuario '$NEW_USER' ya existe: solo se actualiza su configuración."
    echo "   Si tenía sesiones abiertas (terminal o VS Code), tendrá que cerrarlas y volver a entrar"
    echo "   para que el grupo docker tenga efecto (en VS Code: F1 → 'Remote-SSH: Kill VS Code Server on Host')."
else
    useradd --create-home --shell /bin/bash "$NEW_USER"
    echo "Elige la contraseña de '$NEW_USER' (no se ve al escribir):"
    until passwd "$NEW_USER"; do echo "Inténtalo de nuevo."; done
fi

# Acceso a Docker (contenedores y GPU) y a las carpetas compartidas del curso (/srv/ia es del grupo docker)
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

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
sudo -u "$NEW_USER" -H bash "$SCRIPT_DIR/configure_seat.sh" "$SEAT"

echo
echo "Siguiente paso:  exit   y luego   ssh $NEW_USER@$(hostname -I | awk '{print $1}')"
