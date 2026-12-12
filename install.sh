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

# Install Freedesktop hicolor icon so KDE Plasma Widget Explorer & menus show KStage's custom icon
ICON_BASE="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor"
if [ -f "$ROOT_DIR/contents/icons/kstage.svg" ]; then
    mkdir -p "$ICON_BASE/scalable/apps"
    cp -f "$ROOT_DIR/contents/icons/kstage.svg" "$ICON_BASE/scalable/apps/$PLUGIN_ID.svg"
fi
if [ -f "$ROOT_DIR/contents/icons/kstage.png" ]; then
    mkdir -p "$ICON_BASE/256x256/apps"
    cp -f "$ROOT_DIR/contents/icons/kstage.png" "$ICON_BASE/256x256/apps/$PLUGIN_ID.png"
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1 && [ -f "$ICON_BASE/index.theme" ]; then
    gtk-update-icon-cache -f -t "$ICON_BASE" >/dev/null 2>&1 || true
fi

echo ""
echo "[OK] KStage listo."
echo " - Para probarlo en una ventana aislada:  plasmawindowed $PLUGIN_ID"
echo " - Para recargar el escritorio Plasma:    kquitapp6 plasmashell && kstart plasmashell"
