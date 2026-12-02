#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - Run Script (Verbose)
# -----------------------------------------------------
# Executa ferramentas do OpenKH compiladas nativamente para Linux.
# Suporta controle por agentes de automação via argumentos e variáveis de ambiente.
#
# Uso: ./scripts/run.sh <comando> [opções]
#
# Comandos disponíveis:
#   cli <cmd>     - Executa um comando CLI headless
#   ui <tool>     - Abre uma ferramenta GUI nativa (Avalonia, sem Wine)
#   build         - Executa ./build.sh
#   install-deps  - Executa ./install-deps.sh
#   help          - Mostra esta ajuda
#
# Variáveis de ambiente suportadas:
#   OPENKH_PORT_DIR   - Diretório base do port (padrão: diretório do script)
#   OPENKH_GAME_DIR   - Diretório do jogo KH2 (obrigatório para operações de jogo; sem padrão)
#   OPENKH_VERBOSE    - 1 para saída detalhada
#   OPENKH_WINEPREFIX - Prefixo Wine para rodar o *jogo* (não a GUI)
##############################################################################

set -euo pipefail

VERBOSE="${OPENKH_VERBOSE:-0}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PORT_DIR="${OPENKH_PORT_DIR:-$(cd "$SCRIPT_DIR/.." && pwd)}"
GAME_DIR="${OPENKH_GAME_DIR:-}"
WINEPREFIX="${OPENKH_WINEPREFIX:-$PORT_DIR/../.wineprefix}"
BIN_DIR="$PORT_DIR/bin"

log() {
  echo "[RUN-OPENKH] $*"
}

verbose_log() {
  if [[ "$VERBOSE" -eq 1 ]]; then
    echo "[RUN-OPENKH::VERBOSE] $*"
  fi
}

show_help() {
  cat <<EOF
OpenKH Linux Native Port - Run Script

Uso: $0 <modo> <comando> [opções]

Modos:
  cli <comando> [opções]   Executa um comando CLI headless (sem GUI)
  ui <ferramenta>          Abre uma ferramenta GUI nativa (sem Wine)
  help                     Mostrar esta ajuda

Modo agente (CLI):
  $0 cli OpenKh.Command.Arc --help
  $0 cli OpenKh.Command.Bar --help

Modo UI (nativa, Wayland-first com fallback XWayland):
  $0 ui dpdviewer          Abre o DPD Viewer nativo (Avalonia)
  $0 ui launcher           Abre o Launcher nativo
  $0 ui modmanager         Abre o Mods Manager nativo (Caminho A)

Variáveis de ambiente:
  OPENKH_PORT_DIR      Diretório base do port (padrão: $PORT_DIR)
  OPENKH_GAME_DIR      Diretório do jogo KH2 (obrigatório para operações de jogo; sem padrão)
  OPENKH_VERBOSE       1 para saída detalhada (padrão: 0)
  OPENKH_BACKEND       auto|wayland|x11 (padrão: auto)
  OPENKH_WINEPREFIX    Prefixo Wine (apenas para rodar o *jogo*, não a GUI)

Exemplos:
  $0 cli OpenKh.Command.Arc --input arquivo.arc --output saida/
  $0 ui dpdviewer
  OPENKH_BACKEND=wayland $0 ui dpdviewer --smoke-test
EOF
}

cmd_cli() {
  local cmd_name="${1:-}"
  shift || true
  if [[ -z "$cmd_name" ]]; then
    log "ERRO: Nome do comando não especificado."
    show_help
    exit 1
  fi

  local cmd_exe=""
  if [[ -x "$BIN_DIR/$cmd_name" ]]; then
    cmd_exe="$BIN_DIR/$cmd_name"
  elif [[ -d "$BIN_DIR/$cmd_name" && -x "$BIN_DIR/$cmd_name/$cmd_name" ]]; then
    cmd_exe="$BIN_DIR/$cmd_name/$cmd_name"
  else
    log "ERRO: Comando '$cmd_name' não encontrado em $BIN_DIR."
    log "Executáveis disponíveis:"
    find "$BIN_DIR" -maxdepth 1 -type f -executable -not -name "*.dll" -not -name "*.pdb" -not -name "*.json" -not -name "*.txt" 2>/dev/null | sort | while read -r f; do
      echo "  $(basename "$f")"
    done
    exit 1
  fi

  verbose_log "Executando: $cmd_exe $*"
  "$cmd_exe" "$@"
}

cmd_ui() {
  local tool="${1:-}"
  if [[ -z "$tool" ]]; then
    log "ERRO: Nome da ferramenta não especificado."
    show_help
    exit 1
  fi

  shift || true

  case "$tool" in
    dpdviewer)
      log "Abrindo DPD Viewer nativo (Avalonia, sem Wine)..."
      LAUNCHER="$PORT_DIR/dist/dpdviewer/openkh-dpdviewer.sh"
      if [[ -x "$LAUNCHER" ]]; then
        "$LAUNCHER" "$@"
      else
        log "AVISO: Launcher .sh não encontrado. Execute primeiro: make publish APP=dpdviewer"
        exit 1
      fi
      ;;
    launcher)
      log "Abrindo Launcher nativo (Avalonia, sem Wine)..."
      LAUNCHER="$PORT_DIR/dist/launcher/openkh-launcher.sh"
      if [[ -x "$LAUNCHER" ]]; then
        "$LAUNCHER" "$@"
      else
        log "AVISO: Launcher .sh não encontrado. Execute primeiro: make publish APP=launcher"
        exit 1
      fi
      ;;
    modmanager)
      log "Abrindo Mods Manager nativo (Avalonia, sem Wine)..."
      LAUNCHER="$PORT_DIR/dist/modmanager/openkh-modmanager.sh"
      if [[ -x "$LAUNCHER" ]]; then
        "$LAUNCHER" "$@"
      else
        log "AVISO: Launcher .sh não encontrado. Execute primeiro: make publish APP=modmanager"
        exit 1
      fi
      ;;
    *)
      log "ERRO: Ferramenta '$tool' não reconhecida."
      log "Ferramentas disponíveis: dpdviewer, launcher, modmanager (GUI nativas)."
      log "Nota: Wine só pode rodar o *jogo* do usuário, não a GUI do OpenKH."
      exit 1
      ;;
  esac
}

cmd_install_deps() {
  log "Executando install-deps.sh..."
  bash "$PORT_DIR/scripts/install-deps.sh" --verbose
}

cmd_build() {
  log "Executando build.sh..."
  bash "$PORT_DIR/scripts/build.sh" --verbose
}

# Dispatch
case "${1:-help}" in
  cli)      cmd_cli "${2:-}" "${@:3}" ;;
  ui)       cmd_ui "${2:-}" "${@:3}" ;;
  install-deps) cmd_install_deps ;;
  build)        cmd_build ;;
  help|--help|-h) show_help ;;
  *) log "Comando desconhecido: $1"; show_help; exit 1 ;;
esac
