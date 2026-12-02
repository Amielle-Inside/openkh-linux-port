#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - test-unit.sh (L1)
# -----------------------------------------------------
# Executa testes de unidade (xUnit) em tests/OpenKh.Gui.Tests/.
#
# Uso: ./scripts/test-unit.sh [--verbose]
##############################################################################

set -euo pipefail

VERBOSE=0
PORT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

export DOTNET_ROOT="$PORT_DIR/dotnet-sdk-8.0.416"
export PATH="$DOTNET_ROOT:$PATH"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --verbose|-v) VERBOSE=1; shift ;;
    *) echo "Opção desconhecida: $1"; exit 1 ;;
  esac
done

if [[ ! -d "$PORT_DIR/tests/OpenKh.Gui.Tests" ]]; then
  echo "[TEST-UNIT] ERRO: tests/OpenKh.Gui.Tests não encontrado."
  exit 1
fi

echo "[TEST-UNIT] Executando testes de unidade (xUnit)..."
dotnet test "$PORT_DIR/tests/OpenKh.Gui.Tests" -c Release --logger "trx;LogFileName=unit.trx"

echo "[TEST-UNIT] Testes de unidade concluídos."
