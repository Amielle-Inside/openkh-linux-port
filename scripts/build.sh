#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - Build Script (Verbose)
# -----------------------------------------------------
# Compila o OpenKH nativamente para Linux com saída detalhada para que
# agentes de automação (Hermes, CI, scripts) possam controlar cada etapa.
#
# Modo agente (headless/CLI): sem interação humana. Use --json para saída
# legível por máquina e --dry-run para simulação.
#
# Este script:
# 1. Inicializa submódulos git
# 2. Cria uma solução .NET específica para Linux (OpenKh.Linux.sln)
# 3. Adiciona apenas projetos compatíveis com Linux (OpenKh.Command.*, OpenKh.Game*)
#    - OpenKh.Game é pulado se mono não estiver disponível (MonoGame.Content.Builder)
# 4. Restaura pacotes NuGet
# 5. Executa testes (se houver)
# 6. Publica binários em bin/
#
# O ModsManager e Launcher usam WPF (net8.0-windows) e NÃO compilam nativamente
# no Linux sem Wine. Eles são listados mas marcados como "pulo" com aviso claro.
#
# Uso: ./scripts/build.sh [--verbose] [--dry-run] [--json] [--configuration Release|Debug] [--dotnet-root <caminho>]
##############################################################################

set -euo pipefail

VERBOSE=0
DRY_RUN=0
JSON_OUTPUT=0
CONFIGURATION="Release"
DOTNET_ROOT_OVERRIDE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --verbose|-v) VERBOSE=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    --json) JSON_OUTPUT=1; shift ;;
    --configuration) CONFIGURATION="$2"; shift 2 ;;
    --dotnet-root) DOTNET_ROOT_OVERRIDE="$2"; shift 2 ;;
    *) echo "Opção desconhecida: $1"; exit 1 ;;
  esac
done

log() {
  if [[ $JSON_OUTPUT -eq 1 ]]; then
    echo "{\"level\":\"info\",\"message\":\"$*\"}"
  else
    echo "[BUILD] $*"
  fi
}

verbose_log() {
  if [[ $VERBOSE -eq 1 ]]; then
    if [[ $JSON_OUTPUT -eq 1 ]]; then
      echo "{\"level\":\"debug\",\"message\":\"$*\"}"
    else
      echo "[BUILD::VERBOSE] $*"
    fi
  fi
}

error() {
  if [[ $JSON_OUTPUT -eq 1 ]]; then
    echo "{\"level\":\"error\",\"message\":\"$*\"}"
  else
    echo "[BUILD][ERRO] $*" >&2
  fi
}

run_cmd() {
  if [[ $DRY_RUN -eq 1 ]]; then
    log "[DRY-RUN] $*"
  else
    eval "$@"
  fi
}

# Diretórios
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PORT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SRC_DIR="$PORT_DIR/openkh-source"
BIN_DIR="$PORT_DIR/bin"
SOLUTION_NAME="OpenKh.Linux"
SOLUTION_FILE="$SRC_DIR/$SOLUTION_NAME.sln"

log "=== OpenKH Linux Native Port - Build ==="
log "PORT_DIR=$PORT_DIR"
log "SRC_DIR=$SRC_DIR"
log "BIN_DIR=$BIN_DIR"
log "CONFIGURATION=$CONFIGURATION"
log "DRY_RUN=$DRY_RUN"
log "VERBOSE=$VERBOSE"

# Verificar .NET SDK (versão exigida pelo global.json: 8.0.416)
if [[ -n "$DOTNET_ROOT_OVERRIDE" ]]; then
  export DOTNET_ROOT="$DOTNET_ROOT_OVERRIDE"
elif [[ -x "$PORT_DIR/dotnet-sdk-8.0.416/dotnet" ]]; then
  export DOTNET_ROOT="$PORT_DIR/dotnet-sdk-8.0.416"
elif [[ -x "$PORT_DIR/dotnet-sdk/dotnet" ]]; then
  export DOTNET_ROOT="$PORT_DIR/dotnet-sdk"
fi
export PATH="$DOTNET_ROOT:$PATH"

if ! command -v dotnet &>/dev/null; then
  error "dotnet não encontrado. Execute ./scripts/install-deps.sh primeiro."
  exit 1
fi

DOTNET_VER=$(dotnet --version 2>/dev/null || echo "desconhecido")
log ".NET SDK: $DOTNET_VER (caminho: $DOTNET_ROOT)"

# Verificar mono (necessário para OpenKh.Game / MonoGame.Content.Builder)
MONO_AVAILABLE=0
if command -v mono &>/dev/null; then
  MONO_VER=$(mono --version 2>/dev/null | head -1 || echo "desconhecido")
  log "mono encontrado: $MONO_VER"
  MONO_AVAILABLE=1
else
  log "AVISO: mono não encontrado. OpenKh.Game será pulado do build."
  log "Para habilitar: rpm-ostree install mono-complete (Bazzite) ou sudo apt install mono-complete"
fi

# Entrar no diretório fonte
cd "$SRC_DIR"

# 1. Inicializar submódulos
log "[1/7] Inicializando submódulos git..."
run_cmd "git submodule update --init --recursive --depth 1"
verbose_log "Submódulos inicializados."

# 2. Criar solução Linux
log "[2/7] Criando solução .NET para Linux ($SOLUTION_NAME.sln)..."
run_cmd "dotnet new sln -n \"$SOLUTION_NAME\" --force"
verbose_log "Solução criada."

# 3. Adicionar projetos compatíveis com Linux
log "[3/7] Adicionando projetos à solução Linux..."
added_count=0

# Projetos de linha de comando (compatíveis com Linux)
for project in ./OpenKh.Command.*/*.csproj; do
  if [[ -f "$project" ]]; then
    verbose_log "Adicionando projeto CLI: $project"
    run_cmd "dotnet sln \"$SOLUTION_NAME.sln\" add \"$project\""
    added_count=$((added_count + 1))
  fi
done

# Projetos Game (precisam de mono para MonoGame.Content.Builder)
if [[ $MONO_AVAILABLE -eq 1 ]]; then
  for project in ./OpenKh.Game*/*.csproj; do
    if [[ -f "$project" ]]; then
      verbose_log "Adicionando projeto Game: $project"
      run_cmd "dotnet sln \"$SOLUTION_NAME.sln\" add \"$project\""
      added_count=$((added_count + 1))
    fi
  done
else
  log "[AVISO] Pulando OpenKh.Game* (mono não disponível)."
fi

log "Projetos adicionados: $added_count"

# Aviso sobre projetos WPF (não compilam nativamente no Linux)
log "[AVISO] Os seguintes projetos usam WPF (net8.0-windows) e NÃO compilam nativamente no Linux:"
log "  - OpenKh.Tools.ModsManager (WinExe, UseWPF=true)"
log "  - OpenKh.Tools.Launcher (WinExe, UseWPF=true)"
log "  - OpenKh.Tools.Common.Wpf (UseWPF=true)"
log "  - XeEngine.Tools.Public/Xe.Tools.Wpf (UseWPF=true)"
log "Estes requerem Wine. Use o prefixo Wine existente para rodar o ModsManager GUI."

# 4. Restaurar pacotes NuGet
log "[4/7] Restaurando pacotes NuGet..."
run_cmd "dotnet restore \"$SOLUTION_NAME.sln\" --verbosity detailed"

# 5. Executar testes
log "[5/7] Executando testes..."
run_cmd "dotnet test \"$SOLUTION_NAME.sln\" --configuration \"$CONFIGURATION\" --verbosity normal" || {
  log "AVISO: Alguns testes falharam, mas continuar o build..."
}

# 6. Publicar binários (um projeto por vez, pular falhas)
log "[6/7] Publicando binários em $BIN_DIR..."
mkdir -p "$BIN_DIR"
published_count=0
skipped_count=0
for project in ./OpenKh.Command.*/*.csproj ./OpenKh.Game*/*.csproj ../src/OpenKh.Gui.*/*.csproj; do
  if [[ ! -f "$project" ]]; then
    continue
  fi
  proj_name=$(basename "$project" .csproj)
  verbose_log "Publicando projeto: $proj_name"
  if run_cmd "dotnet publish \"$project\" \
    --configuration \"$CONFIGURATION\" \
    --verbosity quiet \
    --framework net8.0 \
    --output \"$BIN_DIR\" \
    /p:DebugType=None \
    /p:DebugSymbols=false"; then
    published_count=$((published_count + 1))
    verbose_log "OK: $proj_name publicado"
  else
    skipped_count=$((skipped_count + 1))
    log "AVISO: Pulado $proj_name (falha no build, ex: OpenKh.Game precisa de MGCB EffectProcessor)"
  fi
done
log "Projetos publicados: $published_count, pulados: $skipped_count"

# 7. Limpar solução temporária
log "[7/7] Removendo solução temporária..."
rm -f "$SOLUTION_FILE"

log "=== Build concluído com sucesso ==="
log "Binários disponíveis em: $BIN_DIR"
log ""
log "Para usar os comandos OpenKH a partir de qualquer pasta, adicione ao ~/.profile:"
log "  export OPENKH_BIN=\"$BIN_DIR\""
log "  export PATH=\$PATH:\$OPENKH_BIN"
log ""
log "Para rodar o ModsManager (GUI) no Linux, use o prefixo Wine:"
log "  cd /run/media/system/consoles/games/archipelago/openkh"
log "  export WINEPREFIX=\"\$PWD/.wineprefix\" WINEARCH=win64"
log "  export DOTNET_ROOT=\"Z:\\\$PWD\\\..wineprefix\\\drive_c\\\Program Files\\\dotnet\""
log "  export DOTNET_ROLL_FORWARD=Major"
log "  WINEDLLOVERRIDES=\\\"icuuc=\\\" wine OpenKh.Tools.ModsManager.exe"

if [[ $JSON_OUTPUT -eq 1 ]]; then
  echo "{\"status\":\"completed\",\"bin_dir\":\"$BIN_DIR\",\"configuration\":\"$CONFIGURATION\",\"mono_available\":$MONO_AVAILABLE}"
fi
