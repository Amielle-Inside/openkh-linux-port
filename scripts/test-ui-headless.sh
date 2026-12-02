#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - test-ui-headless.sh (L3)
# -----------------------------------------------------
# Executa testes UI headless com Avalonia.Headless (xUnit).
#
# Uso: ./scripts/test-ui-headless.sh [--verbose]
##############################################################################

set -euo pipefail

VERBOSE=0
PORT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

log() {
  echo "[TEST-UI-HEADLESS] $*"
}

verbose_log() {
  if [[ $VERBOSE -eq 1 ]]; then
    echo "[TEST-UI-HEADLESS::VERBOSE] $*"
  fi
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --verbose|-v) VERBOSE=1; shift ;;
    *) echo "Opção desconhecida: $1"; exit 1 ;;
  esac
done

export DOTNET_ROOT="$PORT_DIR/dotnet-sdk-8.0.416"
export PATH="$DOTNET_ROOT:$PATH"

if [[ ! -d "$PORT_DIR/tests/OpenKh.Gui.HeadlessTests" ]]; then
  log "ERRO: tests/OpenKh.Gui.HeadlessTests não encontrado."
  exit 1
fi

log "Executando testes UI headless (Avalonia.Headless)..."
dotnet test "$PORT_DIR/tests/OpenKh.Gui.HeadlessTests" -c Release --logger "trx;LogFileName=headless.trx"

log "Testes UI headless concluídos."
