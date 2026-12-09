#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ID="org.pham.widget"
TARGET_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/$PLUGIN_ID"

if ! command -v kpackagetool6 >/dev/null 2>&1; then
    echo "Error: kpackagetool6 no encontrado. Instala KDE Plasma 6 (kpackage)." >&2
    exit 1
fi

if [ -d "$TARGET_DIR" ]; then
    echo "==> Actualizando KStage ($PLUGIN_ID)..."
    kpackagetool6 -t Plasma/Applet -u "$ROOT_DIR"
else
    echo "==> Instalando KStage ($PLUGIN_ID)..."
    kpackagetool6 -t Plasma/Applet -i "$ROOT_DIR"
fi

echo ""
echo "[OK] KStage listo."
echo " - Para probarlo en una ventana aislada:  plasmawindowed $PLUGIN_ID"
echo " - Para recargar el escritorio Plasma:    kquitapp6 plasmashell && kstart plasmashell"
