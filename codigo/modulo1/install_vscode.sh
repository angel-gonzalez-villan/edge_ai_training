#!/usr/bin/env bash
# =============================================================================
# Instala Visual Studio Code EN LA ESTACIÓN ZGX Nano (Ubuntu para ARM64 / aarch64).
#
# Solo hace falta si vas a trabajar sentado delante de la estación (monitor, teclado
# y escritorio). Si trabajas desde tu portátil con Remote-SSH NO lo necesitas: la
# extensión instala sola en la estación la parte de servidor que le hace falta.
#
# Se ejecuta UNA vez por estación, desde la cuenta de administración:
#   sudo bash ~/edge_ai_training/codigo/modulo1/install_vscode.sh
#
# Hace lo mismo que a mano: descarga el paquete .deb **Arm64** de la página de
# descargas (code.visualstudio.com/download) y lo instala con apt.
# OJO: el botón principal ".deb" de la web es para PCs x64 (amd64); en la estación
# falla con "package architecture (amd64) does not match system (arm64)".
# =============================================================================
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "Ejecútalo con sudo:  sudo bash $0"
    exit 1
fi

# Arquitectura de la estación -> paquete que corresponde en la página de descargas
ARCH=$(dpkg --print-architecture)
case "$ARCH" in
    arm64) DOWNLOAD_OS=linux-deb-arm64 ;;
    amd64) DOWNLOAD_OS=linux-deb-x64 ;;
    *) echo "❌ Arquitectura no soportada por VS Code: $ARCH"; exit 1 ;;
esac
echo "Arquitectura del sistema: $ARCH"

if dpkg-query -W code >/dev/null 2>&1; then
    echo "ℹ️  VS Code ya está instalado ($(dpkg-query -W -f='${Version}' code)): se instala la última versión."
fi

DEB="/tmp/code_latest_${ARCH}.deb"
echo "1/2 Descargando el paquete .deb ($ARCH, ~230 MB)..."
wget -q --show-progress -O "$DEB" "https://code.visualstudio.com/sha/download?build=stable&os=${DOWNLOAD_OS}"

echo "2/2 Instalando..."
# Respuesta automática a la pregunta del paquete: añadir el repositorio de Microsoft para que
# VS Code se actualice con el resto del sistema (sudo apt update && sudo apt upgrade)
echo "code code/add-microsoft-repo boolean true" | debconf-set-selections
# Un repositorio de terceros mal configurado no debe impedir la instalación: solo se avisa
apt-get update -qq || echo "⚠️  'apt update' ha dado errores (revisa los repositorios con: sudo apt update). Se continúa."
# gpg: el paquete lo necesita para instalar la clave del repositorio de Microsoft
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq gpg "$DEB" >/dev/null
rm -f "$DEB"

echo
echo "✅ VS Code $(dpkg-query -W -f='${Version} (${Architecture})' code) instalado."
echo "   Ábrelo desde el menú de aplicaciones o, en una terminal del escritorio, con:  code ~/trabajo"
echo "   Instala después la extensión Python (Ctrl+Shift+X → 'Python', de Microsoft)."