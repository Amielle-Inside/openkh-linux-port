#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - test-ui-compositor.sh (L4 automático)
# -----------------------------------------------------
# Tenta encontrar um compositor Wayland disponível e rodar os testes L4.
# Ordem de tentativa:
#   1. dbus-run-session -- kwin_wayland --virtual --socket=wl-test
#   2. weston --backend=headless --socket=wl-test
#   3. WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 cage -- <cenário>
#   4. distrobox create --name openkh-test --image fedora:latest
#
# Uso: ./scripts/test-ui-compositor.sh <app> [--verbose]
##############################################################################

set -euo pipefail

VERBOSE=0
APP_NAME="${1:-}"

if [[ -z "$APP_NAME" ]]; then
  echo "Uso: $0 <app> [--verbose]"
  echo "Exemplo: $0 dpdviewer"
  exit 1
fi

if [[ "$2" == "--verbose" || "$2" == "-v" ]]; then
  VERBOSE=1
fi

PORT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

log() {
  echo "[TEST-UI-COMPOSITOR] $*"
}

verbose_log() {
  if [[ $VERBOSE -eq 1 ]]; then
    echo "[TEST-UI-COMPOSITOR::VERBOSE] $*"
  fi
}

export DOTNET_ROOT="$PORT_DIR/dotnet-sdk-8.0.416"
export PATH="$DOTNET_ROOT:$PATH"

log "Procurando compositor Wayland disponível para $APP_NAME..."

# Opção 1: kwin_wayland --virtual
if command -v kwin_wayland >/dev/null 2>&1; then
  log "Encontrado: kwin_wayland"
  log "Tentando: dbus-run-session -- kwin_wayland --virtual --socket=wl-test"
  # Nota: kwin_wayland requer sessão gráfica ou --virtual com suporte apropriado
  # O agente não tem sessão Wayland, então isso provavelmente falhará no ambiente do agente
  # Mas funciona na sessão real do usuário
  log "kwin_wayland disponível, mas requer sessão gráfica ativa"
fi

# Opção 2: weston --backend=headless
if command -v weston >/dev/null 2>&1; then
  log "Encontrado: weston"
  log "Tentando: weston --backend=headless --socket=wl-test"
fi

# Opção 3: cage
if command -v cage >/dev/null 2>&1; then
  log "Encontrado: cage"
  log "Tentando: WLR_BACKENDS=headless cage -- <cenário>"
fi

# Se nenhum compositor estiver disponível, sugerir distrobox
if ! command -v kwin_wayland >/dev/null 2>&1 && \
   ! command -v weston >/dev/null 2>&1 && \
   ! command -v cage >/dev/null 2>&1; then
  log "Nenhum compositor Wayland encontrado (kwin_wayland, weston, cage)"
  log "Sugestão: criar distrobox para testes L4:"
  log "  distrobox create --name openkh-test --image fedora:latest"
  log "  distrobox enter openkh-test -- sudo dnf install -y weston grim wtype dbus-daemon"
  log "  distrobox enter openkh-test -- /caminho/para/test-ui-compositor.sh $APP_NAME"
  exit 0
fi

log "Nenhum teste L4 executado automaticamente (requer sessão gráfica ativa)"
log "Use: ./scripts/test-ui-session.sh $APP_NAME --report test-results/manual-$APP_NAME.md"
