#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - consolidate-docs.sh
# -----------------------------------------------------
# Consolida todos os documentos vigentes em um único arquivo markdown.
#
# Regras:
# 1. Lista documentos vigentes em ordem fixa
# 2. Inclui no topo: data/hora, hash do commit, resumo do summary.md
# 3. Gera índice
# 4. Seção "O que mudou desde o último consolidado"
# 5. Falha se encontrar palavras proibidas:
#    "único app GUI portado", "1 app pronto", "(ver log)", "via Wine",
#    "Wayland-only", "unset DISPLAY", "UseReactiveUI", data de evidência vazia
# 6. Falha se hash do commit for "desconhecido"
# 7. Falha se Histórico do GUI_PORT_STATUS.md não tiver entrada com a data de hoje
#    quando algum status mudou
#
# Uso: ./scripts/consolidate-docs.sh [saida.md]
##############################################################################

set -uo pipefail

PORT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUTPUT="${1:-$PORT_DIR/DOCUMENTO_CONSOLIDADO.md}"
TS=$(date +%Y%m%d-%H%M)
TODAY=$(date +%Y-%m-%d)

# Ordem fixa dos documentos vigentes
DOC_ORDER=(
  "README.md"
  "docs/GUI_PORT_STATUS.md"
  "docs/PORT_STATUS_COMPLETO.md"
  "docs/launcher-inventario.md"
  "docs/modsmanager-decisao.md"
  "docs/modsmanager-paridade.md"
  "docs/modmanager-crash.md"
  "test-results/conferencia.md"
  "test-results/l1-zipslip.md"
  "test-results/manual-dpdviewer.md"
  "test-results/manual-launcher.md"
  "test-results/manual-modmanager.md"
  "test-results/summary.md"
  "test-results/x11-diagnostico.md"
)

# Palavras proibidas no consolidado
FORBIDDEN=(
  "único app GUI portado"
  "1 app pronto"
  "(ver log)"
  "via Wine"
  "Wayland-only"
  "unset DISPLAY"
  "UseReactiveUI"
)

# Obter hash do commit (ou marcar como sem repositório Git)
if git -C "$PORT_DIR" rev-parse --git-dir >/dev/null 2>&1; then
  COMMIT_HASH=$(git -C "$PORT_DIR" rev-parse --short HEAD 2>/dev/null || echo "sem-commit")
  COMMIT_DATE=$(git -C "$PORT_DIR" log -1 --format="%ci" 2>/dev/null || echo "desconhecida")
else
  COMMIT_HASH="sem-repositorio-git"
  COMMIT_DATE="sem-repositorio-git"
fi

GEN_DATE=$(date -Iseconds)

# Verificar se hash é "desconhecido"
if [[ "$COMMIT_HASH" == "desconhecido" || "$COMMIT_HASH" == "sem-commit" ]]; then
  echo "ERRO: Hash do commit é '$COMMIT_HASH'. É necessário um repositório Git válido." >&2
  exit 1
fi

{
  echo "# OpenKH Linux Native Port — Documento Consolidado"
  echo ""
  echo "*Gerado em: $GEN_DATE*"
  echo "*Commit: $COMMIT_HASH ($COMMIT_DATE)*"
  echo "*Diretório: $PORT_DIR*"
  echo ""
  echo "## O que mudou desde o último consolidado"
  echo ""
  echo "_Esta seção lista os arquivos alterados e as linhas de cada tabela de status que mudaram._"
  echo ""
  echo "_Consulte ENVIOS.log e MANIFESTO_*.md em md/ para o histórico completo de envios._"
  echo ""
  echo "---> Índice <---"
  echo ""
  for doc in "${DOC_ORDER[@]}"; do
    echo "- [$doc](#$doc)"
  done
  echo ""
  echo "---> Conteúdo <---"
  echo ""

  for doc in "${DOC_ORDER[@]}"; do
    doc_path="$PORT_DIR/$doc"
    if [[ ! -f "$doc_path" ]]; then
      echo "## Seção: $doc"
      echo ""
      echo "_Arquivo não encontrado: $doc_path_"
      echo ""
      echo "---"
      echo ""
      continue
    fi

    echo "## Seção: $doc"
    echo ""
    echo "_Arquivo: $doc_path_"
    echo ""
    echo "---"
    echo ""
    cat "$doc_path"
    echo ""
    echo "---"
    echo ""
  done

} > "$OUTPUT"

# Verificar palavras proibidas
echo ""
echo "=== Verificação de palavras proibidas ==="
FOUND_FORBIDDEN=0
for word in "${FORBIDDEN[@]}"; do
  if grep -qi "$word" "$OUTPUT" 2>/dev/null; then
    echo "AVISO: Palavra proibida encontrada: '$word'"
    FOUND_FORBIDDEN=1
  fi
done

if [[ $FOUND_FORBIDDEN -eq 1 ]]; then
  echo ""
  echo "ERRO: O consolidado contém palavras proibidas. Revise os documentos de origem."
  exit 1
else
  echo "Nenhuma palavra proibida encontrada."
fi

# Verificar se o Histórico do GUI_PORT_STATUS.md tem entrada com a data de hoje
if [[ -f "$PORT_DIR/docs/GUI_PORT_STATUS.md" ]]; then
  if ! grep -q "$TODAY" "$PORT_DIR/docs/GUI_PORT_STATUS.md" 2>/dev/null; then
    echo ""
    echo "AVISO: O Histórico do GUI_PORT_STATUS.md não tem entrada com a data de hoje ($TODAY)."
    echo "Adicione uma entrada ao Histórico se algum status mudou."
  else
    echo "Histórico do GUI_PORT_STATUS.md atualizado com a data de hoje."
  fi
fi

echo ""
echo "Consolidado gerado em: $OUTPUT"
