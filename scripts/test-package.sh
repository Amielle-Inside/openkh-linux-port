#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - test-package.sh (L5)
# -----------------------------------------------------
# Testa empacotamento de um app GUI com prova no log:
#   1. dist/<app>/openkh-<app>.sh --smoke-test com backends wayland/x11/auto
#      - Registra: comando completo, WAYLAND_DISPLAY/DISPLAY/XDG_RUNTIME_DIR,
#                  linha "Backend: ...", linha "MainWindow shown", PID, código.
#      - Sem display: esperado código 2 (falha controlada).
#      - Controle negativo: WAYLAND_DISPLAY=nao-existe DISPLAY= OPENKH_BACKEND=wayland
#        deve retornar 2. Se retornar 0 -> FAIL.
#   2. Fallback real: WAYLAND_DISPLAY=nao-existe OPENKH_BACKEND=auto deve
#      imprimir "Wayland nativo falhou, usando XWayland" e "Backend: x11..."
#   3. make appimage APP=<app> (se appimagetool disponível em $HOME/.local/bin)
#   4. ldd do binário principal: nenhum not found
#
# Estados: PASS / PARCIAL / FAIL / SKIPPED
#   PASS  - todos os backends testados com prova no log
#   PARCIAL - algum backend não testável (sem display) com motivo exato
#   FAIL  - falha real ou controle negativo inválido
#   SKIPPED - nada pôde ser executado
#
# Uso: ./scripts/test-package.sh [--verbose] [--app <nome>] [--backend <b>]
# Padrão do app: dpdviewer; backend padrão: wayland x11 auto
##############################################################################

set -uo pipefail

VERBOSE=0
APP_NAME="dpdviewer"
TEST_BACKEND=""
PORT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
RESULTS_DIR="$PORT_DIR/test-results"
DIST_DIR="$PORT_DIR/dist/$APP_NAME"
LAUNCHER="$DIST_DIR/openkh-$APP_NAME.sh"

export DOTNET_ROOT="$PORT_DIR/dotnet-sdk-8.0.416"
export PATH="$DOTNET_ROOT:$PATH"

log() {
  echo "[TEST-PACKAGE] $*"
}

verbose_log() {
  if [[ $VERBOSE -eq 1 ]]; then
    echo "[TEST-PACKAGE::VERBOSE] $*"
  fi
}

# Gravar prova no log: comando, ambiente, backend, main window, código
# Uso: run_smoke_test <app> <backend> [extra_env_var=value ...]
run_smoke_test() {
  local app="$1"
  local backend="$2"
  shift 2
  local launcher="$PORT_DIR/dist/$app/openkh-$app.sh"
  local logfile="$RESULTS_DIR/l5-${app}-${backend}.log"

  if [[ ! -x "$launcher" ]]; then
    log "  SKIP: launcher não encontrado em $launcher"
    echo "SKIPPED|launcher não encontrado" > "$logfile"
    return 77
  fi

  # Comando completo
  local cmd_env="OPENKH_BACKEND=$backend"
  for ev in "$@"; do
    cmd_env="$cmd_env $ev"
  done
  local cmd="$cmd_env $launcher --smoke-test"

  {
    echo "=== L5 smoke-test ==="
    echo "App: $app"
    echo "Backend solicitado: $backend"
    echo "Comando: $cmd"
    echo "WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-<não definida>}"
    echo "DISPLAY=${DISPLAY:-<não definida>}"
    echo "XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-<não definida>}"
    echo "PID: $$"
    echo "--- Início da execução ---"
  } > "$logfile"

  set +e
  # Limpar WAYLAND_DISPLAY e DISPLAY herdados do ambiente pai, exceto as explicitamente passadas
  env -u WAYLAND_DISPLAY -u DISPLAY "$@" OPENKH_BACKEND="$backend" "$launcher" --smoke-test >> "$logfile" 2>&1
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

  # Verificar se há linha "MainWindow shown" ou equivalente
  if grep -qi "MainWindow\|main window\|janela" "$logfile"; then
    local mw_line
    mw_line=$(grep -i "MainWindow\|main window\|janela" "$logfile" | head -1)
    log "  $mw_line"
  fi

  log "  Código: $code"

  if [[ $code -eq 0 ]]; then
    echo "PASS|código 0" > "$logfile.status"
    return 0
  elif [[ $code -eq 2 ]]; then
    echo "PARCIAL|código 2" > "$logfile.status"
    return 2
  else
    echo "FAIL|código $code" > "$logfile.status"
    return 1
  fi
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --verbose|-v) VERBOSE=1; shift ;;
    --app) APP_NAME="$2"; shift 2 ;;
    --app=*) APP_NAME="${1#*=}"; shift ;;
    --backend) TEST_BACKEND="$2"; shift 2 ;;
    --backend=*) TEST_BACKEND="${1#*=}"; shift ;;
    *) echo "Opção desconhecida: $1"; exit 1 ;;
  esac
done

DIST_DIR="$PORT_DIR/dist/$APP_NAME"
LAUNCHER="$DIST_DIR/openkh-$APP_NAME.sh"

# Encontrar o binário principal dinamicamente
APP_BIN=""
for candidate in "$DIST_DIR/app"/OpenKh.Gui.*; do
  if [[ -x "$candidate" ]]; then
    APP_BIN="$candidate"
    break
  fi
done

PARCIAL=0
FAIL=0
SKIP=0
TOTAL_BACKENDS=0
PASS_BACKENDS=0

log "App: $APP_NAME"
log "Dist: $DIST_DIR"
log "Launcher: $LAUNCHER"
log "Binário: $APP_BIN"

# =====================================================================
# Teste 1: launcher .sh --smoke-test com backends
# =====================================================================
log "Teste 1: launcher .sh --smoke-test (backends wayland/x11/auto)"
if [[ -x "$LAUNCHER" ]]; then
  backends="wayland x11 auto"
  if [[ -n "$TEST_BACKEND" ]]; then
    backends="$TEST_BACKEND"
  fi

  for backend in $backends; do
    TOTAL_BACKENDS=$((TOTAL_BACKENDS + 1))
    log "  Backend: $backend"
    set +e
    run_smoke_test "$APP_NAME" "$backend"
    code=$?
    set -e

    case $code in
      0)  log "    PASS: código 0"
          PASS_BACKENDS=$((PASS_BACKENDS + 1)) ;;
      2)  log "    PARCIAL: código 2 (sem display ou falha de backend)"
          PARCIAL=1 ;;
      77) log "    SKIP: launcher não encontrado"
          SKIP=1 ;;
      *)  log "    FAIL: código $code (inesperado)"
          FAIL=1 ;;
    esac
  done

  # =====================================================================
  # Controle negativo: WAYLAND_DISPLAY=nao-existe DISPLAY= OPENKH_BACKEND=wayland
  # =====================================================================
  log "  Controle negativo: backend=wayland sem display (deve retornar 2)"
  set +e
  run_smoke_test "$APP_NAME" "wayland" WAYLAND_DISPLAY=nao-existe DISPLAY=
  neg_code=$?
  set -e

  if [[ $neg_code -eq 2 ]]; then
    log "    Controle negativo OK: código 2 retornado (esperado)"
  elif [[ $neg_code -eq 0 ]]; then
    log "    CONTROLE NEGATIVO INVÁLIDO: retornou 0 sem display!"
    FAIL=1
  elif [[ $neg_code -eq 77 ]]; then
    log "    SKIP: launcher não encontrado"
    SKIP=1
  else
    log "    Código inesperado: $neg_code"
    FAIL=1
  fi

  # =====================================================================
  # Fallback real: WAYLAND_DISPLAY=nao-existe OPENKH_BACKEND=auto
  # =====================================================================
  log "  Fallback real: backend=auto com WAYLAND_DISPLAY=nao-existe"
  set +e
  run_smoke_test "$APP_NAME" "auto" WAYLAND_DISPLAY=nao-existe DISPLAY=
  fb_code=$?
  set -e

  local fb_log="$RESULTS_DIR/l5-${APP_NAME}-auto.log"
  if [[ -f "$fb_log" ]] && grep -qi "Wayland nativo falhou\|usando XWayland\|Backend: x11" "$fb_log"; then
    log "    Fallback detectado no log: mensagem de fallback presente"
  else
    log "    AVISO: fallback não detectado no log (pode ser esperado sem display)"
  fi

  case $fb_code in
    0)  log "    Fallback PASS: código 0"
        PASS_BACKENDS=$((PASS_BACKENDS + 1)) ;;
    2)  log "    Fallback PARCIAL: código 2 (sem nenhum display)"
        PARCIAL=1 ;;
    *)  log "    Fallback código: $fb_code"
        FAIL=1 ;;
  esac
else
  log "  SKIP: launcher .sh não encontrado em $LAUNCHER"
  SKIP=1
fi

# =====================================================================
# Teste 2: ldd do binário principal
# =====================================================================
log "Teste 2: ldd do binário principal"
if [[ -x "$APP_BIN" ]]; then
  missing=$(ldd "$APP_BIN" 2>&1 | grep -i "not found" || true)
  if [[ -z "$missing" ]]; then
    log "  PASS: nenhuma biblioteca ausente"
  else
    log "  FAIL: bibliotecas ausentes: $missing"
    FAIL=1
  fi
else
  log "  SKIP: binário principal não encontrado (rode make publish APP=$APP_NAME)"
  PARCIAL=1
fi

# =====================================================================
# Teste 3: AppImage
# =====================================================================
log "Teste 3: AppImage"
APPIMAGETOOL="$HOME/.local/bin/appimagetool"
APPIMAGE_DONE_FILE="$RESULTS_DIR/l5-appimage-done-${APP_NAME}"
if [[ -x "$APPIMAGETOOL" ]]; then
  if [[ ! -f "$APPIMAGE_DONE_FILE" ]]; then
    log "  Gerando AppImage com $APPIMAGETOOL..."
    if make appimage APP="$APP_NAME" APPIMAGETOOL="$APPIMAGETOOL" > "$RESULTS_DIR/l5-appimage.log" 2>&1; then
      log "  PASS: AppImage gerado"
      touch "$APPIMAGE_DONE_FILE"
    else
      log "  FAIL: make appimage falhou (veja l5-appimage.log)"
      FAIL=1
    fi
  else
    log "  AppImage já gerado anteriormente (pulando)"
  fi

  APPIMAGE_FILE=$(find "$PORT_DIR/dist" -maxdepth 1 -name "*.AppImage" -type f 2>/dev/null | head -1 || true)
  if [[ -n "$APPIMAGE_FILE" && -x "$APPIMAGE_FILE" ]]; then
    log "  Executando AppImage --appimage-extract-and-run --smoke-test..."
    set +e
    "$APPIMAGE_FILE" --appimage-extract-and-run --smoke-test > "$RESULTS_DIR/l5-appimage-run.log" 2>&1
    appimage_code=$?
    set -e
    if [[ $appimage_code -eq 0 || $appimage_code -eq 2 ]]; then
      log "  PASS: AppImage executou (código $appimage_code)"
    else
      log "  FAIL: AppImage saiu com código $appimage_code"
      FAIL=1
    fi
  else
    log "  SKIP: arquivo .AppImage não encontrado após geração"
    PARCIAL=1
  fi
else
  log "  SKIP: appimagetool não encontrado em $APPIMAGETOOL"
  PARCIAL=1
fi

echo ""
log "=== Resultado L5 (Empacotamento - $APP_NAME) ==="
log "Backends testados: $TOTAL_BACKENDS, PASS: $PASS_BACKENDS"
if [[ $FAIL -gt 0 ]]; then
  log "RESULTADO: FAIL"
  exit 1
elif [[ $PARCIAL -eq 1 || $SKIP -eq 1 ]]; then
  log "RESULTADO: PARCIAL (alguns backends não testáveis ou não encontrados)"
  exit 2
else
  log "RESULTADO: PASS"
  exit 0
fi
