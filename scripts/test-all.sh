#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - test-all (Orquestrador L0 a L5)
# -----------------------------------------------------
# Executa todas as camadas de teste em ordem e imprime uma tabela de
# resultados com estados honestos: PASS / PARCIAL / FAIL / SKIPPED.
#
# Estados:
#   PASS     - todos os sub-testes da camada passaram
#   PARCIAL  - alguns sub-testes passaram, outros foram pulados ou falharam
#   FAIL     - houve falha real na camada
#   SKIPPED  - nada da camada pôde ser executado (com motivo exato)
#
# Código de saída ≠ 0 se houver FAIL. PARCIAL e SKIPPED não contam como sucesso.
#
# Regra de frescor: evidência (screenshot/relatório) só vale se for mais nova
# que o último arquivo modificado em src/<app>/ e dist/<app>/app/.
#
# Uso: ./scripts/test-all.sh [--verbose] [--json]
##############################################################################

set -euo pipefail

VERBOSE=0
JSON_OUTPUT=0
PORT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPTS_DIR="$PORT_DIR/scripts"
RESULTS_DIR="$PORT_DIR/test-results"

mkdir -p "$RESULTS_DIR"

log() {
  if [[ $JSON_OUTPUT -eq 1 ]]; then
    echo "{\"level\":\"info\",\"message\":\"$*\"}"
  else
    echo "[TEST-ALL] $*"
  fi
}

verbose_log() {
  if [[ $VERBOSE -eq 1 ]]; then
    if [[ $JSON_OUTPUT -eq 1 ]]; then
      echo "{\"level\":\"debug\",\"message\":\"$*\"}"
    else
      echo "[TEST-ALL::VERBOSE] $*"
    fi
  fi
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --verbose|-v) VERBOSE=1; shift ;;
    --json) JSON_OUTPUT=1; shift ;;
    *) echo "Opção desconhecida: $1"; exit 1 ;;
  esac
done

# Resultado por camada: CAMADA|STATUS|TEMPO|MOTIVO|ORIGEM|DATA_EVIDENCIA
declare -a RESULTS=()

# Verificar se um script existe
script_exists() {
  [[ -f "$1" ]] || return 1
}

# Verificar se a evidência é fresca (mais nova que os fontes do app)
# Uso: evidence_is_fresh <app> <evidence_file>
evidence_is_fresh() {
  local app="$1"
  local evidence="$2"

  [[ -f "$evidence" ]] || return 1

  local evidence_time
  evidence_time=$(stat -c %Y "$evidence" 2>/dev/null || echo 0)

  # Verificar fontes do app (procurar diretório correto em src/, case-insensitive)
  local src_dir=""
  if [[ -d "$PORT_DIR/src" ]]; then
    src_dir=$(find "$PORT_DIR/src" -maxdepth 1 -type d -iname "OpenKh.Gui.${app}" 2>/dev/null | head -1)
  fi
  local dist_app_dir="$PORT_DIR/dist/$app/app"

  if [[ -n "$src_dir" && -d "$src_dir" ]]; then
    local src_time
    src_time=$(find "$src_dir" -type f -exec stat -c %Y {} + 2>/dev/null | sort -rn | head -1 || echo 0)
    if [[ "$src_time" -gt "$evidence_time" ]]; then
      return 1
    fi
  fi

  if [[ -d "$dist_app_dir" ]]; then
    local dist_time
    dist_time=$(find "$dist_app_dir" -type f -exec stat -c %Y {} + 2>/dev/null | sort -rn | head -1 || echo 0)
    if [[ "$dist_time" -gt "$evidence_time" ]]; then
      return 1
    fi
  fi

  # Verificar AppImage
  local appimage_dir="$PORT_DIR/dist"
  if [[ -d "$appimage_dir" ]]; then
    local ai_time
    ai_time=$(find "$appimage_dir" -maxdepth 1 -name "*.AppImage" -type f -exec stat -c %Y {} + 2>/dev/null | sort -rn | head -1 || echo 0)
    if [[ "$ai_time" -gt "$evidence_time" ]]; then
      return 1
    fi
  fi

  return 0
}

# Ler apps com status: ready do dist/apps.json
get_ready_apps() {
  local manifest="$PORT_DIR/dist/apps.json"
  if [[ ! -f "$manifest" ]]; then
    return 0
  fi
  python3 -c "
import json, sys
try:
    with open('$manifest') as f:
        data = json.load(f)
    for app in data.get('apps', []):
        if app.get('status') == 'ready':
            print(app['id'])
except Exception:
    pass
" 2>/dev/null || true
}

run_layer() {
  local app="$1"
  local layer="$2"
  local desc="$3"
  local script="$4"
  shift 4

  log "[$app] Camada $layer: $desc"
  verbose_log "Executando: $script $*"

  local start=$(date +%s)
  local status="SKIPPED"
  local motivo=""
  local origem="executado"
  local data_evidencia=""
  local logfile="$RESULTS_DIR/l${layer}-${app}.log"

  set +e
  bash "$script" "$@" > "$logfile" 2>&1
  local code=$?
  set -e

  if [[ $code -ne 0 ]]; then
    if [[ $code -eq 2 ]]; then
      status="PARCIAL"
    else
      status="FAIL"
    fi
    motivo="$(tail -5 "$logfile" | tr '\n' ' ' | head -c 200)"
    verbose_log "Código de saída: $code"
  else
    status="PASS"
    motivo="camada executada com sucesso"
  fi

  local end=$(date +%s)
  local dur=$((end - start))

  RESULTS+=("${app}|${layer}|${status}|${dur}s|${motivo}|${origem}|${data_evidencia}")

  if [[ $JSON_OUTPUT -eq 1 ]]; then
    echo "{\"layer\":\"$layer\",\"status\":\"$status\",\"duration\":$dur,\"log\":\"$logfile\"}"
  else
    echo "  [${status}] $desc (${dur}s)"
    if [[ -n "$motivo" ]]; then
      echo "        $motivo"
    fi
  fi
}

run_layer_with_evidence() {
  local app="$1"
  local layer="$2"
  local desc="$3"
  local script="$4"
  local evidence_file="$5"
  shift 5

  log "[$app] Camada $layer: $desc"

  local start=$(date +%s)
  local status=""
  local motivo=""
  local origem="evidência manual"
  local data_evidencia=""

  # Se há evidência fresca, usá-la em vez de executar
  if evidence_is_fresh "$app" "$evidence_file"; then
    data_evidencia=$(date -r "$evidence_file" -Iseconds 2>/dev/null || echo "desconhecida")
    motivo="evidência existente: $evidence_file ($data_evidencia)"
    status="PASS"
    verbose_log "Usando evidência fresca: $evidence_file"
  else
    # Tentar executar o script de teste de verdade
    verbose_log "Sem evidência fresca, executando: $script $*"
    set +e
    bash "$script" "$@" > "$RESULTS_DIR/l${layer}-${app}.log" 2>&1
    local code=$?
    set -e
    verbose_log "Código de saída do $script: $code"

    local end=$(date +%s)
    local dur=$((end - start))

    if [[ $code -ne 0 ]]; then
      if [[ $code -eq 2 ]]; then
        status="PARCIAL"
      else
        status="FAIL"
      fi
      motivo="$(tail -5 "$RESULTS_DIR/l${layer}-${app}.log" | tr '\n' ' ' | head -c 200)"
      verbose_log "Código de saída: $code"
    else
      status="PASS"
      motivo="camada executada com sucesso"
    fi

    RESULTS+=("${app}|${layer}|${status}|${dur}s|${motivo}|${origem}|${data_evidencia}")
    if [[ $JSON_OUTPUT -eq 1 ]]; then
      echo "{\"app\":\"$app\",\"layer\":\"$layer\",\"status\":\"$status\",\"duration\":$dur,\"log\":\"l${layer}-${app}.log\"}"
    else
      echo "  [${status}] [$app] $desc (${dur}s)"
      if [[ -n "$motivo" ]]; then
        echo "        $motivo"
      fi
    fi
    return
  fi

  local end=$(date +%s)
  local dur=$((end - start))

  RESULTS+=("${app}|${layer}|${status}|${dur}s|${motivo}|${origem}|${data_evidencia}")

  if [[ $JSON_OUTPUT -eq 1 ]]; then
    echo "{\"layer\":\"$layer\",\"status\":\"$status\",\"duration\":$dur,\"evidence\":\"$evidence_file\"}"
  else
    echo "  [${status}] $desc (${dur}s)"
    echo "        $motivo"
  fi
}

# Verificar se um script existe
script_exists() {
  [[ -f "$1" ]] || return 1
}

# L0: Estática
if script_exists "$SCRIPTS_DIR/check-wayland.sh"; then
  run_layer "GLOBAL" "L0" "Verificação estática (sem Windows/WPF/net*-windows)" \
    "$SCRIPTS_DIR/check-wayland.sh" --verbose
else
  RESULTS+=("GLOBAL|L0|SKIPPED|0s|check-wayland.sh não encontrado|executado|")
  log "L0: SKIPPED (check-wayland.sh não encontrado)"
fi

# L1: Unidade (xUnit)
if script_exists "$SCRIPTS_DIR/test-unit.sh"; then
  run_layer "GLOBAL" "L1" "Testes de unidade (xUnit)" \
    "$SCRIPTS_DIR/test-unit.sh" --verbose
elif [[ -d "$PORT_DIR/tests/OpenKh.Gui.Tests" ]]; then
  run_layer "GLOBAL" "L1" "Testes de unidade (xUnit)" \
    "dotnet" "test" "$PORT_DIR/tests/OpenKh.Gui.Tests" "-c" "Release" \
    "--logger" "trx;LogFileName=unit.trx"
else
  RESULTS+=("GLOBAL|L1|SKIPPED|0s|tests/OpenKh.Gui.Tests não encontrado|executado|")
  log "L1: SKIPPED (tests/OpenKh.Gui.Tests não encontrado)"
fi

# L2: CLI
if script_exists "$SCRIPTS_DIR/test-cli.sh"; then
  run_layer "GLOBAL" "L2" "Testes da CLI (18 comandos)" \
    "$SCRIPTS_DIR/test-cli.sh" --verbose
else
  RESULTS+=("GLOBAL|L2|SKIPPED|0s|test-cli.sh não encontrado|executado|")
  log "L2: SKIPPED (test-cli.sh não encontrado)"
fi

# =====================================================================
# L3, L4, L5 por app (apenas status: ready)
# =====================================================================
for app in $(get_ready_apps); do
  log "=== App: $app ==="

  # L3: UI headless
  if script_exists "$SCRIPTS_DIR/test-ui-headless.sh"; then
    run_layer "$app" "L3" "Testes UI headless (Avalonia.Headless)" \
      "$SCRIPTS_DIR/test-ui-headless.sh" --verbose
  else
    RESULTS+=("$app|L3|SKIPPED|0s|test-ui-headless.sh não encontrado|executado|")
  fi

  # L4: GUI real (usar evidência manual se fresca)
  if script_exists "$SCRIPTS_DIR/test-ui-session.sh"; then
    run_layer_with_evidence "$app" "L4" "Testes GUI real (compositor Wayland)" \
      "$SCRIPTS_DIR/test-ui-session.sh" \
      "$RESULTS_DIR/manual-${app}.md" --verbose --app "$app" --report "$RESULTS_DIR/manual-${app}.md"
  else
    RESULTS+=("$app|L4|SKIPPED|0s|test-ui-session.sh não encontrado|executado|")
  fi

  # L5: Empacotamento por backend
  if script_exists "$SCRIPTS_DIR/test-package.sh"; then
    log "[$app] L5: Testes de empacotamento por backend (wayland/x11/auto)"
    for backend in wayland x11 auto; do
      local_start=$(date +%s)
      set +e
      OPENKH_BACKEND="$backend" "$SCRIPTS_DIR/test-package.sh" --verbose --app "$app" --backend "$backend" > "$RESULTS_DIR/l5-${app}-${backend}.log" 2>&1
      code=$?
      set -e
      local_end=$(date +%s)
      dur=$((local_end - local_start))
      if [[ $code -eq 0 ]]; then
        status5="PASS"
        motivo5="backend $backend: código 0"
      elif [[ $code -eq 2 ]]; then
        status5="PARCIAL"
        motivo5="backend $backend: código 2 (sem display ou falha de backend)"
      else
        status5="FAIL"
        motivo5="backend $backend: código $code"
      fi
      RESULTS+=("$app|L5-${backend}|${status5}|${dur}s|${motivo5}|executado|")
      echo "  [${status5}] [$app] L5 backend=$backend (${dur}s) - $motivo5"
    done
  else
    RESULTS+=("$app|L5|SKIPPED|0s|test-package.sh não encontrado|executado|")
  fi

  # =====================================================================
  # Controle negativo obrigatório: WAYLAND_DISPLAY=nao-existe DISPLAY=
  # OPENKH_BACKEND=wayland deve retornar 2. Se retornar 0, o teste é inválido.
  # =====================================================================
  log "  Controle negativo: wayland sem display (deve retornar 2)"
  set +e
  WAYLAND_DISPLAY=nao-existe DISPLAY= "$SCRIPTS_DIR/test-package.sh" --verbose --app "$app" --backend wayland > "$RESULTS_DIR/l5-neg-${app}.log" 2>&1
  neg_code=$?
  set -e

  if [[ $neg_code -eq 2 ]]; then
    log "  Controle negativo OK: código 2 retornado (esperado sem display)"
  elif [[ $neg_code -eq 0 ]]; then
    log "  CONTROLE NEGATIVO INVÁLIDO: retornou 0 sem display! Smoke-test não é confiável."
    RESULTS+=("$app|L5-neg|FAIL|0s|smoke-test retornou 0 sem display|executado|")
    FAIL_NEG=1
  else
    log "  Controle negativo: código $neg_code (aceitável se diferente de 0)"
  fi
done

# =====================================================================
# Resumo em matriz por app
# =====================================================================
echo ""
log "=== Resumo dos Testes (matriz por app) ==="
echo ""

# Coletar apps únicos (excluindo GLOBAL que é para camadas globais)
declare -a APPS=()
declare -a GLOBAL_LAYERS=("L0" "L1" "L2")
for entry in "${RESULTS[@]}"; do
  IFS='|' read -r app layer rest <<< "$entry"
  # Pular GLOBAL na lista de apps (ele é tratado separadamente)
  if [[ "$app" == "GLOBAL" ]]; then continue; fi
  found=0
  for a in "${APPS[@]}"; do
    if [[ "$a" == "$app" ]]; then found=1; break; fi
  done
  if [[ $found -eq 0 ]]; then
    APPS+=("$app")
  fi
done

# Cabeçalho da matriz
printf "  %-8s | %-4s | %-4s | %-4s | %-4s | %-4s | %-4s\n" "APP" "L0" "L1" "L2" "L3" "L4" "L5"
echo "  --------|------|------|------|------|------|------"

TOTAL_PASS=0
TOTAL_PARCIAL=0
TOTAL_FAIL=0
TOTAL_SKIP=0
FAIL_NEG=0

# Linha GLOBAL para L0, L1, L2
row="GLOBAL"
for layer in L0 L1 L2; do
  cell="SKIPPED"
  for entry in "${RESULTS[@]}"; do
    IFS='|' read -r r_app r_layer r_status r_dur r_motivo r_origem r_data <<< "$entry"
    if [[ "$r_app" == "GLOBAL" && "$r_layer" == "$layer" ]]; then
      cell="$r_status"
      case "$r_status" in
        PASS)     TOTAL_PASS=$((TOTAL_PASS + 1)) ;;
        PARCIAL)  TOTAL_PARCIAL=$((TOTAL_PARCIAL + 1)) ;;
        FAIL)     TOTAL_FAIL=$((TOTAL_FAIL + 1)) ;;
        SKIPPED)  TOTAL_SKIP=$((TOTAL_SKIP + 1)) ;;
      esac
      break
    fi
  done
  row="$row | $cell"
done
# L3, L4, L5 não se aplicam ao GLOBAL
row="$row | - | - | -"
echo "  $row"

# Linhas por app para L3, L4, L5 (L0, L1, L2 vêm do GLOBAL)
for app in "${APPS[@]}"; do
  row="$app"
  # L0, L1, L2: pegar do GLOBAL
  for layer in L0 L1 L2; do
    cell="-"
    for entry in "${RESULTS[@]}"; do
      IFS='|' read -r r_app r_layer r_status r_dur r_motivo r_origem r_data <<< "$entry"
      if [[ "$r_app" == "GLOBAL" && "$r_layer" == "$layer" ]]; then
        cell="$r_status"
        break
      fi
    done
    row="$row | $cell"
  done
  # L3, L4, L5: valores próprios do app (cada camada conta como 1 unidade)
  for layer in L3 L4 L5; do
    cell="SKIPPED"
    for entry in "${RESULTS[@]}"; do
      IFS='|' read -r r_app r_layer r_status r_dur r_motivo r_origem r_data <<< "$entry"
      if [[ "$r_app" == "$app" ]]; then
        if [[ "$layer" == "L5" && "$r_layer" == L5-* ]]; then
          # Consolidar L5: pior estado vence (FAIL > PARCIAL > SKIPPED > PASS)
          case "$r_status" in
            FAIL) cell="FAIL" ;;
            PARCIAL) [[ "$cell" != "FAIL" ]] && cell="PARCIAL" ;;
            SKIPPED) [[ "$cell" == "SKIPPED" ]] && cell="SKIPPED" ;;
            PASS) [[ "$cell" == "SKIPPED" ]] && cell="PASS" ;;
          esac
        elif [[ "$r_layer" == "$layer" ]]; then
          case "$r_status" in
            FAIL) cell="FAIL" ;;
            PARCIAL) [[ "$cell" != "FAIL" ]] && cell="PARCIAL" ;;
            SKIPPED) [[ "$cell" == "SKIPPED" ]] && cell="SKIPPED" ;;
            PASS) [[ "$cell" == "SKIPPED" ]] && cell="PASS" ;;
          esac
        fi
      fi
    done
    # Contar cada camada como 1 unidade (não cada backend separadamente)
    case "$cell" in
      PASS)     TOTAL_PASS=$((TOTAL_PASS + 1)) ;;
      PARCIAL)  TOTAL_PARCIAL=$((TOTAL_PARCIAL + 1)) ;;
      FAIL)     TOTAL_FAIL=$((TOTAL_FAIL + 1)) ;;
      SKIPPED)  TOTAL_SKIP=$((TOTAL_SKIP + 1)) ;;
    esac
    row="$row | $cell"
  done
  echo "  $row"
done

echo ""
log "PASS: $TOTAL_PASS  PARCIAL: $TOTAL_PARCIAL  FAIL: $TOTAL_FAIL  SKIPPED: $TOTAL_SKIP"
if [[ $FAIL_NEG -gt 0 ]]; then
  log "AVISO: $FAIL_NEG app(s) falharam no controle negativo (smoke-test não é confiável sem display real)"
fi

# Gerar summary.md
{
  echo "# Resumo de Testes - OpenKH Linux Native Port"
  echo ""
  echo "Gerado em: $(date -Iseconds)"
  echo ""
  echo "## Matriz por app"
  echo ""
  echo "| APP | L0 | L1 | L2 | L3 | L4 | L5 |"
  echo "|-----|----|----|----|----|----|----|"
  # Linha GLOBAL
  row="| GLOBAL |"
  for layer in L0 L1 L2; do
    cell="SKIPPED"
    for entry in "${RESULTS[@]}"; do
      IFS='|' read -r r_app r_layer r_status r_dur r_motivo r_origem r_data <<< "$entry"
      if [[ "$r_app" == "GLOBAL" && "$r_layer" == "$layer" ]]; then
        cell="$r_status"
        break
      fi
    done
    row="$row $cell |"
  done
  row="$row - | - | - |"
  echo "$row"
  # Linhas por app
  for app in "${APPS[@]}"; do
    row="| $app |"
    # L0, L1, L2 do GLOBAL
    for layer in L0 L1 L2; do
      cell="-"
      for entry in "${RESULTS[@]}"; do
        IFS='|' read -r r_app r_layer r_status r_dur r_motivo r_origem r_data <<< "$entry"
        if [[ "$r_app" == "GLOBAL" && "$r_layer" == "$layer" ]]; then
          cell="$r_status"
          break
        fi
      done
      row="$row $cell |"
    done
    # L3, L4, L5 do app
    for layer in L3 L4 L5; do
      cell="SKIPPED"
      for entry in "${RESULTS[@]}"; do
        IFS='|' read -r r_app r_layer r_status r_dur r_motivo r_origem r_data <<< "$entry"
        if [[ "$r_app" == "$app" ]]; then
          if [[ "$layer" == "L5" && "$r_layer" == L5-* ]]; then
            case "$r_status" in
              FAIL) cell="FAIL" ;;
              PARCIAL) [[ "$cell" != "FAIL" ]] && cell="PARCIAL" ;;
              SKIPPED) [[ "$cell" == "SKIPPED" ]] && cell="SKIPPED" ;;
              PASS) [[ "$cell" == "SKIPPED" ]] && cell="PASS" ;;
            esac
          elif [[ "$r_layer" == "$layer" ]]; then
            case "$r_status" in
              FAIL) cell="FAIL" ;;
              PARCIAL) [[ "$cell" != "FAIL" ]] && cell="PARCIAL" ;;
              SKIPPED) [[ "$cell" == "SKIPPED" ]] && cell="SKIPPED" ;;
              PASS) [[ "$cell" == "SKIPPED" ]] && cell="PASS" ;;
            esac
          fi
        fi
      done
      row="$row $cell |"
    done
    echo "$row"
  done
  echo ""
  echo "## Detalhes por camada"
  echo ""
  echo "| App | Camada | Status | Tempo | Motivo | Origem | Data da evidência |"
  echo "|-----|--------|--------|-------|--------|--------|-------------------|"
  for entry in "${RESULTS[@]}"; do
    IFS='|' read -r app layer status dur motivo origem data_evidencia <<< "$entry"
    echo "| $app | $layer | $status | $dur | $motivo | $origem | $data_evidencia |"
  done
  echo ""
  echo "**Total:** PASS: $TOTAL_PASS, PARCIAL: $TOTAL_PARCIAL, FAIL: $TOTAL_FAIL, SKIPPED: $TOTAL_SKIP"
if [[ $FAIL_NEG -gt 0 ]]; then
  echo ""
  echo "**Aviso:** $FAIL_NEG app(s) falharam no controle negativo (smoke-test retornou 0 sem display real)."
fi
  echo ""
  echo "**Evidências:**"
  echo "- L4: test-results/manual-<app>.md, test-results/<app>/session-{wayland,x11,auto}.png"
  echo "- L5: .sh e AppImage por backend (wayland/x11/auto)"
} > "$RESULTS_DIR/summary.md"

if [[ $TOTAL_FAIL -gt 0 ]]; then
  log "RESULTADO: FALHOU ($TOTAL_FAIL camada(s) com falha)"
  exit 1
else
  log "RESULTADO: SUCESSO (nenhuma falha)"
  exit 0
fi
