#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - apply-patches.sh
# -----------------------------------------------------
# Aplica todos os patches do Caminho A (ModManager PR #1288) em ordem,
# sobre o submódulo upstream-modmanager já checkado no pin público.
#
# Uso: ./scripts/apply-patches.sh [diretório-do-submódulo]
#
# Regras:
# - Aplica patches em ordem numérica (0001, 0002, ...)
# - Para no primeiro erro (não usa `|| true`)
# - Nunca modifica o submódulo diretamente fora dos patches
##############################################################################

set -euo pipefail

MOD_DIR="${1:-upstream-modmanager}"
PATCH_DIR="$(cd "$(dirname "$0")/.." && pwd)/patches/modmanager-linux"

if [[ ! -d "$MOD_DIR" ]]; then
  echo "ERRO: Diretório do submódulo não encontrado: $MOD_DIR" >&2
  exit 1
fi

if [[ ! -d "$PATCH_DIR" ]]; then
  echo "ERRO: Diretório de patches não encontrado: $PATCH_DIR" >&2
  exit 1
fi

# Verificar se o submódulo está no pin público (sem mudanças locais não commitadas)
cd "$MOD_DIR"
if [[ -n "$(git status --porcelain 2>/dev/null)" ]]; then
  echo "ERRO: O submódulo tem mudanças locais não commitadas. Abortando." >&2
  exit 1
fi

PIN_COMMIT="59a1b19765b48de7e73e2bdc5df74273b351b4e1"
CURRENT_COMMIT="$(git rev-parse HEAD 2>/dev/null)"
if [[ "$CURRENT_COMMIT" != "$PIN_COMMIT" ]]; then
  echo "ERRO: O submódulo está em $CURRENT_COMMIT, esperado $PIN_COMMIT" >&2
  exit 1
fi

echo "Aplicando patches do Caminho A em $MOD_DIR (pin: $PIN_COMMIT)"
echo "=== Conteudo de $PATCH_DIR ==="
ls -la "$PATCH_DIR"
echo "================================"

APLIED=0
# Aplicar apenas patches conhecidos (0001 e 0002), ignorando qualquer arquivo extra
# que possa estar no diretorio (ex: 0005 deixado por rebase/merge anterior)
for patch_name in 0001-modmanager-linux-port.patch 0002-global-json.patch; do
  patch="$PATCH_DIR/$patch_name"
  if [[ ! -f "$patch" ]]; then
    echo "ERRO: Patch nao encontrado: $patch" >&2
    exit 1
  fi
  echo "  Aplicando: $patch_name"
  if ! git apply --check "$patch" 2>/dev/null; then
    echo "  ERRO: Falha no check do patch $patch_name" >&2
    exit 1
  fi
  if ! git apply "$patch" 2>/dev/null; then
    echo "  ERRO: Falha ao aplicar o patch $patch_name" >&2
    exit 1
  fi
  APLIED=$((APLIED + 1))
done

echo "Sucesso: $APLIED patch(es) aplicado(s) em $MOD_DIR"
