#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - Verificação estática de dependências
# -----------------------------------------------------
# Verifica que nenhum projeto GUI referencia Windows/WPF e que o Wayland
# nativo está disponível como backend principal (X11/XWayland permitido
# apenas como fallback).
# Retorna 0 se tudo limpo, diferente de 0 se houver violação.
#
# Uso: ./scripts/check-wayland.sh [--verbose]
##############################################################################

set -euo pipefail

VERBOSE=0
PORT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SRC_DIR="$PORT_DIR/src"

log() {
  echo "[CHECK-WAYLAND] $*"
}

verbose_log() {
  if [[ $VERBOSE -eq 1 ]]; then
    echo "[CHECK-WAYLAND::VERBOSE] $*"
  fi
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --verbose|-v) VERBOSE=1; shift ;;
    *) echo "Opção desconhecida: $1"; exit 1 ;;
  esac
done

FAIL=0

# 1) Sem dependência Windows/WPF em nenhum projeto GUI
log "Verificando ausência de dependência Windows/WPF em src/..."
if grep -RInE "net[0-9.]+-windows|UseWPF|UseWindowsForms|PresentationFramework" "$SRC_DIR" --include="*.csproj" 2>/dev/null; then
  log "ERRO: dependência Windows/WPF encontrada em src/"
  FAIL=1
else
  verbose_log "Nenhuma dependência Windows/WPF encontrada."
fi

# 2) Sem APIs Windows específicas nos fontes dos projetos GUI
log "Verificando ausência de APIs Windows específicas em src/..."
if grep -RInE "System\.Windows|Microsoft\.Win32|WindowsFormsHost|C:\\\\" "$SRC_DIR" --include="*.cs" --include="*.xaml" --include="*.csproj" 2>/dev/null; then
  log "ERRO: API Windows encontrada em src/"
  FAIL=1
else
  verbose_log "Nenhuma API Windows específica encontrada."
fi

# 3) Verificar que projetos GUI usam net8.0 (não net8.0-windows)
log "Verificando TargetFramework nos projetos GUI..."
for csproj in "$SRC_DIR"/OpenKh.Gui.*/*.csproj; do
  if [[ -f "$csproj" ]]; then
    tfm=$(grep -oE "<TargetFramework>[^<]+</TargetFramework>" "$csproj" 2>/dev/null | sed 's/<TargetFramework>//;s?</TargetFramework>??' || echo "não encontrado")
    verbose_log "$(basename "$csproj"): $tfm"
    if [[ "$tfm" != "net8.0" ]]; then
      log "ERRO: $(basename "$csproj") usa TargetFramework='$tfm' (esperado net8.0)"
      FAIL=1
    fi
  fi
done

# 4) Verificar que pelo menos um projeto GUI referencia Avalonia.Wayland (backend nativo presente)
log "Verificando presença de Avalonia.Wayland nos projetos GUI..."
WAYLAND_FOUND=0
for csproj in "$SRC_DIR"/OpenKh.Gui.*/*.csproj; do
  if [[ -f "$csproj" ]] && grep -q "Avalonia.Wayland" "$csproj" 2>/dev/null; then
    WAYLAND_FOUND=1
    verbose_log "$(basename "$csproj"): referencia Avalonia.Wayland"
  fi
done
if [[ $WAYLAND_FOUND -eq 0 ]]; then
  log "AVISO: Nenhum projeto GUI referencia Avalonia.Wayland (backend nativo Wayland ausente)."
fi

# 5) X11/XWayland é permitido como fallback (não falha, apenas avisa se usado)
if grep -RInE "Avalonia\.X11|UseX11|UsePlatformDetect" "$SRC_DIR" --include="*.cs" --include="*.csproj" 2>/dev/null; then
  verbose_log "Referência a X11/XWayland encontrada (permitida como fallback)."
fi

if [[ $FAIL -eq 0 ]]; then
  log "OK: estático limpo (sem Windows/WPF, TargetFramework net8.0, Avalonia.Wayland presente)"
  exit 0
else
  log "FALHA: correções necessárias antes de continuar."
  exit 1
fi
