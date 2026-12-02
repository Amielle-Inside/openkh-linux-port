#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - Install Native Dependencies
# -----------------------------------------------------
# Instala todas as dependências nativas necessárias para compilar e rodar
# o OpenKH nativamente no Linux (Bazzite/Fedora Atomic, Debian/Ubuntu).
#
# Modo agente (headless/CLI): sem interação humana. Todos os pacotes são
# instalados automaticamente. Use --json para saída legível por máquina.
#
# Uso: ./scripts/install-deps.sh [--verbose] [--dry-run] [--json]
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

log() {
  if [[ $JSON_OUTPUT -eq 1 ]]; then
    echo "{\"level\":\"info\",\"message\":\"$*\"}"
  else
    echo "[INSTALL-DEPS] $*"
  fi
}

verbose_log() {
  if [[ $VERBOSE -eq 1 ]]; then
    if [[ $JSON_OUTPUT -eq 1 ]]; then
      echo "{\"level\":\"debug\",\"message\":\"$*\"}"
    else
      echo "[INSTALL-DEPS::VERBOSE] $*"
    fi
  fi
}

run_cmd() {
  if [[ $DRY_RUN -eq 1 ]]; then
    log "[DRY-RUN] $*"
  else
    eval "$@"
  fi
}

PORT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPTS_DIR="$PORT_DIR/scripts"
SRC_DIR="$PORT_DIR/openkh-source"

log "Iniciando instalação de dependências nativas para OpenKH Linux Port"
log "PORT_DIR=$PORT_DIR"

# Detectar gerenciador de pacotes e tipo de SO
if command -v rpm-ostree &>/dev/null; then
  PKG_MGR="rpm-ostree"
  OS_TYPE="bazzite-atomic"
  log "Gerenciador de pacotes detectado: rpm-ostree (Bazzite/Fedora Atomic)"
elif command -v dnf &>/dev/null; then
  PKG_MGR="dnf"
  OS_TYPE="fedora"
  log "Gerenciador de pacotes detectado: dnf (Fedora)"
elif command -v apt-get &>/dev/null; then
  PKG_MGR="apt-get"
  OS_TYPE="debian"
  log "Gerenciador de pacotes detectado: apt-get (Debian/Ubuntu)"
else
  log "ERRO: Nenhum gerenciador de pacotes suportado (rpm-ostree/dnf/apt-get) encontrado."
  exit 1
fi

# Dependências nativas para OpenKH (Linux)
# - gtk3 / mesa-libGL / libgl1-mesa-dev: OpenGL + GUI
# - SDL2 / libsdl2-dev: entrada de áudio/janela
# - openal-soft / libopenal-dev: áudio
# - fftw / libfftw3-dev: processamento de sinal
# - zlib: compressão
# - development-tools / build-essential: compilador C/C++
# - mono-complete: necessário para MonoGame.Content.Builder (MGCB.exe)
DEPS_RPM_OSTREE=(
  "mono-complete"
  "gtk3-devel"
  "mesa-libGL-devel"
  "SDL2-devel"
  "openal-soft-devel"
  "fftw-devel"
  "zlib-devel"
)
DEPS_DNF=(
  "mono-complete"
  "gtk3-devel"
  "mesa-libGL-devel"
  "SDL2-devel"
  "openal-soft-devel"
  "fftw-devel"
  "zlib-devel"
  "@development-tools"
)
DEPS_APT=(
  "mono-complete"
  "libgtk-3-dev"
  "libgl1-mesa-dev"
  "libsdl2-dev"
  "libopenal-dev"
  "libfftw3-dev"
  "zlib1g-dev"
  "build-essential"
)

log "Dependências a instalar ($PKG_MGR / $OS_TYPE):"
if [[ "$PKG_MGR" == "rpm-ostree" ]]; then
  for dep in "${DEPS_RPM_OSTREE[@]}"; do log "  - $dep"; done
elif [[ "$PKG_MGR" == "dnf" ]]; then
  for dep in "${DEPS_DNF[@]}"; do log "  - $dep"; done
else
  for dep in "${DEPS_APT[@]}"; do log "  - $dep"; done
fi

# Instalar dependências
log "Instalando pacotes nativos..."
if [[ $DRY_RUN -eq 1 ]]; then
  log "[DRY-RUN] Pulando instalação real de pacotes."
else
  if [[ "$PKG_MGR" == "rpm-ostree" ]]; then
    rpm-ostree install "${DEPS_RPM_OSTREE[@]}"
  elif [[ "$PKG_MGR" == "dnf" ]]; then
    sudo dnf check-update -y || true
    sudo dnf install -y "${DEPS_DNF[@]}"
  else
    sudo apt-get update -y
    sudo apt-get install -y "${DEPS_APT[@]}"
  fi
fi

# Verificar mono
log "Verificando mono..."
if command -v mono &>/dev/null; then
  MONO_VER=$(mono --version 2>/dev/null | head -1 || echo "desconhecido")
  log "mono encontrado: $MONO_VER"
else
  log "AVISO: mono não encontrado. O build do OpenKh.Game (MonoGame) falhará sem ele."
  log "Se estiver no Bazzite, espere o rpm-ostree concluir e reinicie, ou rode:"
  log "  rpm-ostree install mono-complete"
fi

# Verificar .NET SDK (versão exigida pelo global.json: 8.0.416)
log "Verificando .NET SDK..."
DOTNET_SDK_DIRS=("$PORT_DIR/dotnet-sdk-8.0.416" "$PORT_DIR/dotnet-sdk")
DOTNET_FOUND=0
for sdk_dir in "${DOTNET_SDK_DIRS[@]}"; do
  if [[ -x "$sdk_dir/dotnet" ]]; then
    DOTNET_VER=$("$sdk_dir/dotnet" --version 2>/dev/null || echo "desconhecido")
    log ".NET SDK encontrado em $sdk_dir (versão: $DOTNET_VER)"
    DOTNET_FOUND=1
    break
  fi
done
if [[ $DOTNET_FOUND -eq 0 ]]; then
  log "AVISO: .NET SDK 8.0.416 não encontrado."
  log "Baixe manualmente:"
  log "  curl -sL https://dotnetcli.azureedge.net/dotnet/Sdk/8.0.416/dotnet-sdk-8.0.416-linux-x64.tar.gz -o /tmp/dotnet-sdk.tar.gz"
  log "  mkdir -p $PORT_DIR/dotnet-sdk-8.0.416 && tar -xzf /tmp/dotnet-sdk.tar.gz -C $PORT_DIR/dotnet-sdk-8.0.416"
fi

log "=== Instalação concluída ==="
log "Próximo passo: execute ./scripts/build.sh --verbose para compilar o OpenKH."

if [[ $JSON_OUTPUT -eq 1 ]]; then
  echo "{\"status\":\"completed\",\"port_dir\":\"$PORT_DIR\",\"os_type\":\"$OS_TYPE\",\"pkg_mgr\":\"$PKG_MGR\"}"
fi
