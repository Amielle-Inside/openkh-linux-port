#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - publish-docs.sh
# -----------------------------------------------------
# Calcula o sha256 de todos os documentos em md/, compara com ENVIOS.log,
# e imprime somente o que mudou. Não reenvia arquivos inalterados.
#
# Convenção de nomes (fuso America/Sao_Paulo):
#   Documento:       <NOME>_<AAAAMMDD-HHMM>.md
#   Consolidado:     DOCUMENTO_CONSOLIDADO_<AAAAMMDD-HHMM>.md
#   Relatório:       manual-rodada<N>_<AAAAMMDD-HHMM>.md
#   Manifesto:       MANIFESTO_<AAAAMMDD-HHMM>.md
#
# Uso: ./scripts/publish-docs.sh [md_dir]
##############################################################################

set -uo pipefail

PORT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
MD_DIR="${1:-$PORT_DIR/md}"
ENVIOS_LOG="$MD_DIR/ENVIOS.log"
TS=$(date +%Y%m%d-%H%M)

if [[ ! -d "$MD_DIR" ]]; then
  echo "ERRO: Diretório md/ não encontrado: $MD_DIR" >&2
  exit 1
fi

# Garantir que ENVIOS.log existe
touch "$ENVIOS_LOG"

echo "=== Publicação de documentos ==="
echo "Timestamp: $TS"
echo "Diretório: $MD_DIR"
echo ""

CHANGED=0
UNCHANGED=0

for f in "$MD_DIR"/*.md "$MD_DIR"/docs/*.md "$MD_DIR"/test-results/*.md; do
  [[ -f "$f" ]] || continue
  fname=$(basename "$f")
  # Pular ENVIOS.log e MANIFESTO
  [[ "$fname" == "ENVIOS.log" ]] && continue
  [[ "$fname" == MANIFESTO_* ]] && continue

  sha=$(sha256sum "$f" | cut -d' ' -f1)
  size=$(stat -c%s "$f")
  modified=$(stat -c%y "$f" | cut -d'.' -f1)

  # Verificar se já consta no ENVIOS.log com o mesmo sha256
  if grep -q "$sha" "$ENVIOS_LOG" 2>/dev/null; then
    echo "JA ENVIADO: $fname (sha8 ${sha:0:8}, $size bytes)"
    UNCHANGED=$((UNCHANGED + 1))
    continue
  fi

  echo "NOVO: $fname (sha8 ${sha:0:8}, $size bytes)"
  # Registrar no ENVIOS.log
  echo "$TS | $fname | $sha | $MD_DIR" >> "$ENVIOS_LOG"
  CHANGED=$((CHANGED + 1))
done

echo ""
if [[ $CHANGED -eq 0 ]]; then
  echo "NADA NOVO desde a última publicação."
else
  echo "$CHANGED arquivo(s) novo(s), $UNCHANGED inalterado(s)."
fi

echo ""
echo "=== ENVIOS.log ==="
cat "$ENVIOS_LOG"
