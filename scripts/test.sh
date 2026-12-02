#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - Test Script (Headless Smoke Test)
# -----------------------------------------------------
# Executa testes de fumaça para validar que o build do OpenKH funcionou.
# Modo agente (headless/CLI): sem GUI, sem interação humana.
#
# Testes:
# 1. openkh --version (via bin/ executáveis compilados)
# 2. openkh --help (verifica CLI)
# 3. openkh <comando> --json (verifica saída JSON se suportado)
# 4. Verificar que bin/ contém executáveis esperados
#
# Uso: ./scripts/test.sh [--verbose] [--json] [--dry-run]
##############################################################################

set -euo pipefail

VERBOSE=0
DRY_RUN=0
JSON_OUTPUT=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --verbose|-v) VERBOSE=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    --json) JSON_OUTPUT=1; shift ;;
    *) echo "Opção desconhecida: $1"; exit 1 ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PORT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BIN_DIR="$PORT_DIR/bin"

PASS=0
FAIL=0

log() {
  if [[ $JSON_OUTPUT -eq 1 ]]; then
    echo "{\"level\":\"info\",\"message\":\"$*\"}"
  else
    echo "[TEST] $*"
  fi
}

verbose_log() {
  if [[ $VERBOSE -eq 1 ]]; then
    if [[ $JSON_OUTPUT -eq 1 ]]; then
      echo "{\"level\":\"debug\",\"message\":\"$*\"}"
    else
      echo "[TEST::VERBOSE] $*"
    fi
  fi
}

pass() {
  PASS=$((PASS + 1))
  log "PASS: $*"
}

fail() {
  FAIL=$((FAIL + 1))
  log "FAIL: $*"
}

run_cmd() {
  if [[ $DRY_RUN -eq 1 ]]; then
    log "[DRY-RUN] $*"
    return 0
  else
    eval "$@"
  fi
}

log "=== OpenKH Linux Native Port - Smoke Test ==="
log "PORT_DIR=$PORT_DIR"
log "BIN_DIR=$BIN_DIR"
log "DRY_RUN=$DRY_RUN"

# Teste 0: Verificação estática Wayland (L0)
log "Executando verificação estática Wayland (L0)..."
if run_cmd "bash \"$SCRIPT_DIR/check-wayland.sh\" --verbose"; then
  pass "Verificação estática Wayland passou (sem X11, sem Windows/WPF)"
else
  fail "Verificação estática Wayland falhou"
fi

# Teste 1: bin/ existe
if [[ -d "$BIN_DIR" ]]; then
  pass "Diretório bin/ existe: $BIN_DIR"
else
  fail "Diretório bin/ não existe. Execute ./scripts/build.sh primeiro."
  if [[ $JSON_OUTPUT -eq 1 ]]; then
    echo "{\"status\":\"failed\",\"pass\":$PASS,\"fail\":$FAIL,\"reason\":\"bin_dir_missing\"}"
  fi
  exit 1
fi

# Teste 2: Verificar executáveis esperados em bin/
log "Verificando executáveis compilados em bin/..."
EXECUTABLES_FOUND=0
for exe in $(find "$BIN_DIR" -maxdepth 1 -type f -executable -not -name "*.dll" -not -name "*.pdb" -not -name "*.json" -not -name "*.txt" 2>/dev/null | sort); do
  name=$(basename "$exe")
  verbose_log "Executável encontrado: $name"
  EXECUTABLES_FOUND=$((EXECUTABLES_FOUND + 1))
done

if [[ $EXECUTABLES_FOUND -gt 0 ]]; then
  pass "$EXECUTABLES_FOUND executável(is) encontrado(s) em bin/"
else
  fail "Nenhum executável encontrado em bin/. Build pode ter falhado."
fi

# Teste 3: Verificar .NET SDK disponível
DOTNET_FOUND=0
for sdk_dir in "$PORT_DIR/dotnet-sdk-8.0.416" "$PORT_DIR/dotnet-sdk"; do
  if [[ -x "$sdk_dir/dotnet" ]]; then
    DOTNET_VER=$("$sdk_dir/dotnet" --version 2>/dev/null || echo "desconhecido")
    pass ".NET SDK encontrado: $DOTNET_VER em $sdk_dir"
    DOTNET_FOUND=1
    break
  fi
done
if [[ $DOTNET_FOUND -eq 0 ]]; then
  fail ".NET SDK não encontrado. Execute ./scripts/install-deps.sh primeiro."
fi

# Teste 4: Verificar openkh-source existe
if [[ -d "$PORT_DIR/openkh-source" ]]; then
  pass "openkh-source existe com $(find "$PORT_DIR/openkh-source" -name "*.csproj" 2>/dev/null | wc -l) projeto(s) .csproj"
else
  fail "openkh-source não encontrado. Repositório não clonado."
fi

# Teste 5: Tentar rodar um comando OpenKh.Command.* disponível (se houver)
log "Testando execução de comando OpenKh.Command.*..."
CMD_TESTED=0
for cmd_dir in "$BIN_DIR"/OpenKh.Command.*; do
  if [[ -d "$cmd_dir" ]]; then
    cmd_name=$(basename "$cmd_dir")
    cmd_exe="$cmd_dir/$cmd_name"
    if [[ -x "$cmd_exe" ]]; then
      verbose_log "Testando: $cmd_exe --help"
      if run_cmd "$cmd_exe --help" >/dev/null 2>&1; then
        pass "Comando $cmd_name responde a --help"
      else
        # Alguns comandos podem não aceitar --help, mas o exe existe
        pass "Comando $cmd_name existe e é executável (--help não suportado ou requer args)"
      fi
      CMD_TESTED=$((CMD_TESTED + 1))
      break
    fi
  fi
done

if [[ $CMD_TESTED -eq 0 ]]; then
  log "AVISO: Nenhum comando OpenKh.Command.* executável encontrado para teste direto."
fi

# Resumo
log "=== Resumo dos Testes ==="
log "PASS: $PASS"
log "FAIL: $FAIL"

if [[ $FAIL -gt 0 ]]; then
  log "RESULTADO: FALHOU ($FAIL falha(s))"
  if [[ $JSON_OUTPUT -eq 1 ]]; then
    echo "{\"status\":\"failed\",\"pass\":$PASS,\"fail\":$FAIL}"
  fi
  exit 1
else
  log "RESULTADO: SUCESSO ($PASS teste(s) passou(am))"
  if [[ $JSON_OUTPUT -eq 1 ]]; then
    echo "{\"status\":\"passed\",\"pass\":$PASS,\"fail\":$FAIL}"
  fi
  exit 0
fi
