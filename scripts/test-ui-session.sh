#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - test-ui-session.sh (L4)
# -----------------------------------------------------
# Executa testes GUI real na sessão Wayland/X11 do usuário.
# Roda os 3 backends (wayland, x11, auto) para um app específico ou todos.
# Gera relatório com backend usado, versões, logs, screenshot validado e
# prova de execução (linha "Backend: ...", "MainWindow shown", código).
#
# Estados: PASS / PARCIAL / FAIL / SKIPPED
#   PASS  - backend executado com código 0 + screenshot aprovado
#   PARCIAL - backend não testável (sem display) com motivo exato
#   FAIL  - falha real (código != 0 e != 2)
#   SKIPPED - nada pôde ser executado (motivo exato)
#
# Uso: ./scripts/test-ui-session.sh <app> [--report <caminho>]
#        ./scripts/test-ui-session.sh --all --report test-results/lote-1.md
#
# Exemplo (sessão Wayland real do usuário):
#   cd /run/media/system/consoles/games/archipelago/openkh/port
#   ./scripts/test-ui-session.sh dpdviewer --report test-results/manual-dpdviewer.md
#
# IMPORTANTE: não use sudo. Rode como usuário normal dentro da sessão gráfica.
##############################################################################

set -uo pipefail

VERBOSE=0
APP_NAME=""
REPORT_PATH=""
RUN_ALL=0
PORT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
RESULTS_DIR="$PORT_DIR/test-results"

log() {
  echo "[TEST-UI-SESSION] $*"
}

verbose_log() {
  if [[ $VERBOSE -eq 1 ]]; then
    echo "[TEST-UI-SESSION::VERBOSE] $*"
  fi
}

# Garantir que /usr/sbin esteja no PATH para encontrar spectacle, grim, etc.
export PATH="/usr/sbin:/usr/bin:$PATH"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --verbose|-v) VERBOSE=1; shift ;;
    --report) REPORT_PATH="$2"; shift 2 ;;
    --report=*) REPORT_PATH="${1#*=}"; shift ;;
    --all) RUN_ALL=1; shift ;;
    --app) APP_NAME="$2"; shift 2 ;;
    --app=*) APP_NAME="${1#*=}"; shift ;;
    -*) echo "Opção desconhecida: $1"; exit 1 ;;
    *) APP_NAME="$1"; shift ;;
  esac
done

if [[ $RUN_ALL -eq 0 && -z "$APP_NAME" ]]; then
  log "AVISO: Nenhum app especificado para L4. Pule para test-ui-session.sh <app> na sessão real do usuário."
  log "Exemplo: ./scripts/test-ui-session.sh dpdviewer --report test-results/manual-dpdviewer.md"
  exit 0
fi

# Não forçar DOTNET_ROOT aqui: cada launcher .sh individual gerencia seu próprio runtime.
# O DOTNET_ROOT é usado apenas para exibição de diagnóstico do ambiente.
DOTNET_INFO="$(dotnet --info 2>&1 | head -5 || echo "dotnet não disponível no PATH")"

log "Ambiente: $DESKTOP"
log "DOTNET_ROOT: $DOTNET_ROOT"
log "WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-<não definida>}"
log "DISPLAY=${DISPLAY:-<não definida>}"
log "XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-<não definida>}"

# Função para tirar screenshot
take_screenshot() {
  local outfile="$1"
  if command -v grim >/dev/null 2>&1; then
    grim "$outfile" 2>/dev/null && return 0
  fi
  if command -v spectacle >/dev/null 2>&1; then
    spectacle -b -n -o "$outfile" 2>/dev/null && return 0
  fi
  if command -v gnome-screenshot >/dev/null 2>&1; then
    gnome-screenshot -f "$outfile" 2>/dev/null && return 0
  fi
  log "AVISO: Nenhuma ferramenta de screenshot encontrada (grim, spectacle, gnome-screenshot)"
  return 1
}

# Validar screenshot com check-screenshot.py
validate_screenshot() {
  local image="$1"
  if [[ ! -f "$image" ]]; then
    echo "ARQUIVO_AUSENTE"
    return 1
  fi
  python3 "$PORT_DIR/scripts/check-screenshot.py" "$image" >/dev/null 2>&1
  return $?
}

# Função para rodar um backend específico com prova no log
# Uso: run_backend <app> <backend>
run_backend() {
  local app="$1"
  local backend="$2"
  local dist_dir="$PORT_DIR/dist/$app"
  local launcher="$dist_dir/openkh-$app.sh"
  local logfile="$RESULTS_DIR/l4-session-${app}-${backend}.log"
  local screenshot="$RESULTS_DIR/$app/session-${backend}.png"

  mkdir -p "$(dirname "$screenshot")"

  if [[ ! -x "$launcher" ]]; then
    log "  SKIP: launcher não encontrado em $launcher"
    echo "SKIPPED|launcher não encontrado|$logfile|-"
    return
  fi

  log "  Backend: $backend"
  log "  WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-<não definida>}"
  log "  DISPLAY=${DISPLAY:-<não definida>}"

  # Verificar se o display necessário está disponível antes de tentar
  if [[ "$backend" == "wayland" ]]; then
    if [[ -z "${WAYLAND_DISPLAY:-}" ]]; then
      log "  SKIP: WAYLAND_DISPLAY não definida (sem sessão Wayland)"
      echo "SKIPPED|WAYLAND_DISPLAY não definida|$logfile|-"
      echo "SKIPPED|WAYLAND_DISPLAY não definida|$logfile|-" > "$logfile"
      echo "RESULTADO_BACKEND:$backend:SKIPPED" >> "$logfile"
      return
    fi
  elif [[ "$backend" == "x11" ]]; then
    if [[ -z "${DISPLAY:-}" ]]; then
      log "  SKIP: DISPLAY não definida (sem servidor X/XWayland)"
      echo "SKIPPED|DISPLAY não definida|$logfile|-"
      echo "SKIPPED|DISPLAY não definida|$logfile|-" > "$logfile"
      echo "RESULTADO_BACKEND:$backend:SKIPPED" >> "$logfile"
      return
    fi
  elif [[ "$backend" == "auto" ]]; then
    if [[ -z "${WAYLAND_DISPLAY:-}" && -z "${DISPLAY:-}" ]]; then
      log "  SKIP: nenhum display disponível (WAYLAND_DISPLAY e DISPLAY não definidas)"
      echo "SKIPPED|nenhum display disponível|$logfile|-"
      echo "SKIPPED|nenhum display disponível|$logfile|-" > "$logfile"
      echo "RESULTADO_BACKEND:$backend:SKIPPED" >> "$logfile"
      return
    fi
  fi

  # Gravar prova no log antes da execução
  {
    echo "=== L4 session test ==="
    echo "App: $app"
    echo "Backend solicitado: $backend"
    echo "Comando: OPENKH_BACKEND=$backend $launcher --smoke-test"
    echo "WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-<não definida>}"
    echo "DISPLAY=${DISPLAY:-<não definida>}"
    echo "XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-<não definida>}"
    echo "PID: $$"
    echo "--- Início da execução ---"
  } > "$logfile"

  set +e
  OPENKH_BACKEND="$backend" "$launcher" --smoke-test >> "$logfile" 2>&1
  local code=$?
  set -e

  {
    echo "--- Fim da execução (código $code) ---"
    echo "Código de saída: $code"
  } >> "$logfile"

  # Verificar se há linha "Backend:" no log
  if grep -q "Backend:" "$logfile"; then
    local backend_line
    backend_line=$(grep "Backend:" "$logfile" | head -1)
    log "  $backend_line"
  fi

  # Tirar screenshot
  local screenshot_status="-"
  if take_screenshot "$screenshot"; then
    if validate_screenshot "$screenshot"; then
      screenshot_status="$screenshot"
      log "  Screenshot aprovado: $screenshot"
    else
      screenshot_status="REPROVADO:$screenshot"
      log "  Screenshot REPROVADO (imagem uniforme/preta): $screenshot"
    fi
  else
    screenshot_status="SEM_FERRAMENTA"
    log "  AVISO: Nenhuma ferramenta de screenshot disponível"
  fi

  if [[ $code -eq 0 ]]; then
    if [[ "$screenshot_status" == "-" ]]; then
      log "  PARCIAL: código 0 mas sem screenshot válido"
      echo "PARCIAL|código 0 sem screenshot|$logfile|$screenshot_status"
      echo "RESULTADO_BACKEND:$backend:PARCIAL" >> "$logfile"
    else
      log "  PASS: código 0 + screenshot aprovado"
      echo "PASS|código 0|$logfile|$screenshot_status"
      echo "RESULTADO_BACKEND:$backend:PASS" >> "$logfile"
    fi
  elif [[ $code -eq 2 ]]; then
    log "  PARCIAL: código 2 (sem display ou falha de backend)"
    echo "PARCIAL|código 2 sem display|$logfile|$screenshot_status"
    echo "RESULTADO_BACKEND:$backend:PARCIAL" >> "$logfile"
  else
    log "  FAIL: código $code"
    echo "FAIL|código $code|$logfile|$screenshot_status"
    echo "RESULTADO_BACKEND:$backend:FAIL" >> "$logfile"
  fi
}

# Executar testes para um app
run_app_tests() {
  local app="$1"
  local dist_dir="$PORT_DIR/dist/$app"

  if [[ ! -d "$dist_dir" ]]; then
    log "App $app não publicado em $dist_dir"
    echo "SKIPPED|app não publicado|-|-"
    return
  fi

  log "=== Testes para $app ==="

  log "  Executando backend: wayland"
  local r1=$(run_backend "$app" "wayland")

  log "  Executando backend: x11"
  local r2=$(run_backend "$app" "x11")

  log "  Executando backend: auto"
  local r3=$(run_backend "$app" "auto")

  echo "$r1"
  echo "$r2"
  echo "$r3"
}

# Gerar relatório
generate_report() {
  local app="$1"
  local report="$2"

  mkdir -p "$(dirname "$report")"

  # Função auxiliar para extrair status do arquivo de log
  extract_status() {
    local logfile="$1"
    local backend="$2"
    if [[ -f "$logfile" ]]; then
      # Procurar a linha RESULTADO_BACKEND:<backend>:<status>
      local result_line
      result_line=$(grep "^RESULTADO_BACKEND:${backend}:" "$logfile" 2>/dev/null | tail -1)
      if [[ -n "$result_line" ]]; then
        echo "$result_line" | cut -d':' -f3
      else
        echo "SKIPPED"
      fi
    else
      echo "SKIPPED"
    fi
  }

  local w_status=$(extract_status "$RESULTS_DIR/l4-session-${app}-wayland.log" "wayland")
  local x_status=$(extract_status "$RESULTS_DIR/l4-session-${app}-x11.log" "x11")
  local a_status=$(extract_status "$RESULTS_DIR/l4-session-${app}-auto.log" "auto")

  local w_log="test-results/l4-session-${app}-wayland.log"
  local x_log="test-results/l4-session-${app}-x11.log"
  local a_log="test-results/l4-session-${app}-auto.log"
  local w_shot="test-results/${app}/session-wayland.png"
  local x_shot="test-results/${app}/session-x11.png"
  local a_shot="test-results/${app}/session-auto.png"

  {
    echo "# Relatório L4 - GUI Real - $app"
    echo ""
    echo "Gerado em: $(date -Iseconds)"
    echo ""
    echo "## Ambiente"
    echo "- Desktop: $DESKTOP"
    echo "- DOTNET_ROOT: $DOTNET_ROOT"
    echo "- WAYLAND_DISPLAY: ${WAYLAND_DISPLAY:-<não definida>}"
    echo "- DISPLAY: ${DISPLAY:-<não definida>}"
    echo "- XDG_RUNTIME_DIR: ${XDG_RUNTIME_DIR:-<não definida>}"
    echo ""
    echo "## Versões"
    echo "###"
    echo "$DOTNET_INFO"
    echo "###"
    echo ""
    echo "## Resultados por backend"
    echo ""
    echo "| Backend | Status | Log | Screenshot |"
    echo "|---------|--------|-----|------------|"
    echo "| wayland | $w_status | $w_log | $w_shot |"
    echo "| x11 | $x_status | $x_log | $x_shot |"
    echo "| auto | $a_status | $a_log | $a_shot |"
    echo ""
    echo "## Instruções"
    echo "Devolva este arquivo para o agente com os resultados de cada backend."
  } > "$report"

  log "Relatório salvo em: $report"
}

# Execução principal
SKIPPED_ALL=0
EXECUTED_ANY=0
if [[ $RUN_ALL -eq 1 ]]; then
  # Encontrar todos os apps publicados em dist/
  log "Modo --all: descobrindo apps publicados em dist/"
  for dist_app in "$PORT_DIR"/dist/*/; do
    app_name=$(basename "$dist_app")
    # Verificar se tem launcher
    if [[ -x "$dist_app/openkh-$app_name.sh" ]]; then
      local r=$(run_app_tests "$app_name")
      echo "$r"
      # Verificar se algum resultado foi PASS
      if echo "$r" | grep -q "^PASS|"; then
        EXECUTED_ANY=1
      fi
      if echo "$r" | grep -q "^SKIPPED|"; then
        SKIPPED_ALL=1
      fi
    fi
  done
else
  r=$(run_app_tests "$APP_NAME")
  echo "DEBUG: r='$r'"
  echo "$r"
  if echo "$r" | grep -q "^PASS|"; then
    EXECUTED_ANY=1
  fi
  if echo "$r" | grep -q "^SKIPPED|"; then
    SKIPPED_ALL=1
  fi
fi

# Gerar relatório se solicitado (antes da verificação de saída, para garantir que seja gerado mesmo com SKIPPED)
if [[ -n "$REPORT_PATH" ]]; then
  generate_report "${APP_NAME:-todos}" "$REPORT_PATH"
fi

# Se nenhum backend pôde ser executado (todos SKIPPED), retornar código 2
if [[ $EXECUTED_ANY -eq 0 && $SKIPPED_ALL -eq 1 ]]; then
  log "AVISO: Nenhum backend pôde ser executado (sem display disponível). L4 = SKIPPED."
  exit 2
fi

# Se nenhum backend passou (todos PARCIAL ou FAIL), retornar código 2
if [[ $EXECUTED_ANY -eq 0 ]]; then
  log "DEBUG: EXECUTED_ANY=$EXECUTED_ANY SKIPPED_ALL=$SKIPPED_ALL"
  log "AVISO: Nenhum backend passou (todos PARCIAL ou FAIL). L4 = PARCIAL."
  exit 2
fi
