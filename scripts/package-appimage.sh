#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - Empacotamento AppImage
# -----------------------------------------------------
# Gera um AppImage para um app GUI do OpenKH.
#
# Uso: ./scripts/package-appimage.sh <app>
# Exemplo: ./scripts/package-appimage.sh dpdviewer
#
# Requisitos: appimagetool (baixado automaticamente para $HOME/.local/bin se não existir)
##############################################################################

set -euo pipefail

APP="${1:-}"
if [[ -z "$APP" ]]; then
  echo "Uso: $0 <app>"
  echo "Exemplo: $0 dpdviewer"
  exit 1
fi

PORT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DIST_DIR="$PORT_DIR/dist/$APP"
APPDIR="$PORT_DIR/dist/$APP.AppDir"
OUTPUT="$PORT_DIR/dist/OpenKH-$(echo "$APP" | sed 's/./\u&/;s/://g')-x86_64.AppImage"

# Verificar se o app foi publicado (procurar qualquer binário OpenKh.Gui.* na pasta)
if [[ ! -x "$DIST_DIR/app/OpenKh.Gui.$APP" ]] && [[ ! -x "$DIST_DIR/app/OpenKh.Gui.DpdViewer" ]]; then
  # Tentar encontrar qualquer binário OpenKh.Gui.* na pasta
  found=0
  for candidate in "$DIST_DIR/app"/OpenKh.Gui.*; do
    if [[ -x "$candidate" ]]; then
      found=1
      break
    fi
  done
  if [[ $found -eq 0 ]]; then
    echo "ERRO: App '$APP' não foi publicado em $DIST_DIR/app/"
    echo "Execute primeiro: dotnet publish src/OpenKh.Gui.$APP -c Release -r linux-x64 --self-contained true -o $DIST_DIR/app/"
    exit 1
  fi
fi

# Encontrar o binário principal
APP_BIN=""
for candidate in "$DIST_DIR/app"/OpenKh.Gui.*; do
  if [[ -x "$candidate" ]]; then
    APP_BIN="$candidate"
    break
  fi
done

if [[ -z "$APP_BIN" ]]; then
  echo "ERRO: Nenhum binário executável encontrado em $DIST_DIR/app/"
  exit 1
fi

APP_BIN_NAME="$(basename "$APP_BIN")"

echo "=== Empacotando AppImage para $APP ==="
echo "Binário: $APP_BIN"
echo "Saída: $OUTPUT"

# Garantir que appimagetool esteja disponível
APPIMAGETOOL="$HOME/.local/bin/appimagetool"
if [[ ! -x "$APPIMAGETOOL" ]]; then
  echo "Baixando appimagetool..."
  mkdir -p "$HOME/.local/bin"
  curl -sL -o "$APPIMAGETOOL" "https://github.com/AppImage/AppImageKit/releases/download/continuous/appimagetool-x86_64.AppImage" || {
    echo "ERRO: Falha ao baixar appimagetool"
    exit 1
  }
  chmod +x "$APPIMAGETOOL"
fi

# Limpar e criar AppDir
rm -rf "$APPDIR"
mkdir -p "$APPDIR/usr/bin"
mkdir -p "$APPDIR/usr/share/applications"
mkdir -p "$APPDIR/usr/share/icons/hicolor/256x256/apps"

# Copiar binários publicados
cp -a "$DIST_DIR/app/." "$APPDIR/usr/bin/"

# Copiar launcher .sh como AppRun
cp "$DIST_DIR/openkh-$APP.sh" "$APPDIR/AppRun"
chmod +x "$APPDIR/AppRun"

# Copiar .desktop (nome deve corresponder ao AppDir para o appimagetool)
cp "$DIST_DIR/openkh-$APP.desktop" "$APPDIR/usr/share/applications/openkh-$APP.desktop"
cp "$DIST_DIR/openkh-$APP.desktop" "$APPDIR/openkh-$APP.desktop"

# Ícone (buscar dinamicamente em qualquer capitalização da pasta)
ICON_SRC=""
shopt -s nullglob
for candidate in "$PORT_DIR"/src/OpenKh.Gui.*/Assets/icon.png; do
  if [[ -f "$candidate" ]]; then
    ICON_SRC="$candidate"
    break
  fi
done
shopt -u nullglob

if [[ -n "$ICON_SRC" ]]; then
  cp "$ICON_SRC" "$APPDIR/usr/share/icons/hicolor/256x256/apps/openkh-$APP.png"
  cp "$ICON_SRC" "$APPDIR/openkh-$APP.png"
else
  # Criar um ícone placeholder simples (texto)
  echo "AVISO: Ícone não encontrado, usando placeholder"
  if [[ -f /usr/share/icons/hicolor/256x256/applications/utilities-text-editor.png ]]; then
    cp /usr/share/icons/hicolor/256x256/applications/utilities-text-editor.png "$APPDIR/usr/share/icons/hicolor/256x256/apps/openkh-$APP.png"
    cp /usr/share/icons/hicolor/256x256/applications/utilities-text-editor.png "$APPDIR/openkh-$APP.png"
  fi
fi

# Gerar AppImage
echo "Gerando AppImage..."
cd "$PORT_DIR/dist"
ARCH=x86_64 "$APPIMAGETOOL" "$APPDIR" "$OUTPUT" 2>&1 || {
  echo "ERRO: Falha ao gerar AppImage"
  exit 1
}

echo "AppImage gerado: $OUTPUT"
ls -lh "$OUTPUT"
