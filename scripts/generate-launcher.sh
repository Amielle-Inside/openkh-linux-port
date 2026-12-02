#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - Gerador de launcher .sh
# -----------------------------------------------------
# Gera o launcher .sh (Wayland-first + fallback XWayland) para um app publicado.
#
# Uso: ./scripts/generate-launcher.sh <app>
#   app: dpdviewer | launcher | modmanager
##############################################################################

set -euo pipefail

APP="${1:-}"
if [[ -z "$APP" ]]; then
  echo "Uso: $0 <app>" >&2
  echo "  app: dpdviewer | launcher | modmanager" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PORT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
TEMPLATE="$PORT_DIR/packaging/launcher.sh.in"
DESKTOP_TEMPLATE="$PORT_DIR/packaging/app.desktop.in"

case "$APP" in
  dpdviewer)
    APP_TITLE="DPD Viewer"
    APP_BIN_NAME="OpenKh.Gui.DpdViewer"
    ;;
  launcher)
    APP_TITLE="Launcher"
    APP_BIN_NAME="OpenKh.Gui.Launcher"
    ;;
  modmanager)
    APP_TITLE="Mods Manager"
    APP_BIN_NAME="OpenKh.Tools.ModManager"
    ;;
  *)
    echo "ERRO: App '$APP' não reconhecido. Use: dpdviewer | launcher | modmanager" >&2
    exit 1
    ;;
esac

OUT_DIR="$PORT_DIR/dist/$APP"
mkdir -p "$OUT_DIR"

# Gerar launcher .sh a partir do template
sed -e "s/@APP_NAME@/$APP/g" \
    -e "s/@APP_TITLE@/$APP_TITLE/g" \
    -e "s/@APP_BIN_NAME@/$APP_BIN_NAME/g" \
    "$TEMPLATE" > "$OUT_DIR/openkh-$APP.sh"
chmod +x "$OUT_DIR/openkh-$APP.sh"

# Copiar .desktop se o template existir
if [[ -f "$DESKTOP_TEMPLATE" ]]; then
  sed -e "s/@APP_NAME@/$APP/g" \
      -e "s/@APP_TITLE@/$APP_TITLE/g" \
      -e "s|@APP_INSTALL_DIR@|$OUT_DIR|g" \
      "$DESKTOP_TEMPLATE" > "$OUT_DIR/openkh-$APP.desktop"
  chmod +x "$OUT_DIR/openkh-$APP.desktop"
fi

echo "Launcher gerado: $OUT_DIR/openkh-$APP.sh"
