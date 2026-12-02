##############################################################################
# OpenKH Linux Native Port - Makefile
# -----------------------------------------------------
# Alvos para instalação, build, teste, execução e limpeza.
# Pode ser usado por agentes de automação ou diretamente pelo usuário.
#
# Uso: make <alvo>
#
# Alvos:
#   deps       Instalar dependências nativas (scripts/install-deps.sh)
#   build      Compilar OpenKH para Linux (scripts/build.sh)
#   test       Executar smoke tests headless (scripts/test.sh)
#   run-cli    Executar comando CLI headless (ex: make run-cli CMD=OpenKh.Command.Arc ARGS="--help")
#   run-ui     Abrir ferramenta GUI nativa (ex: make run-ui TOOL=dpdviewer)
#   clean      Remover binários compilados e solução temporária
#   all        deps + build + test
#   help       Mostrar esta ajuda
#
# Variáveis:
#   VERBOSE=1   Saída detalhada
#   DRY_RUN=1   Simulação (não executa comandos destrutivos)
#   JSON=1      Saída JSON legível por máquina
#   CONFIGURATION=Release|Debug
#   CMD         Comando para run-cli
#   ARGS        Argumentos para run-cli
#   TOOL        Ferramenta para run-ui (modsmanager, launcher)
##############################################################################

PORT_DIR := $(shell pwd)
SCRIPTS_DIR := $(PORT_DIR)/scripts

VERBOSE ?= 0
DRY_RUN ?= 0
JSON ?= 0
CONFIGURATION ?= Release
CMD ?=
ARGS ?=
TOOL ?=

BUILD_FLAGS = --configuration $(CONFIGURATION)
ifeq ($(VERBOSE),1)
  BUILD_FLAGS += --verbose
endif
ifeq ($(DRY_RUN),1)
  BUILD_FLAGS += --dry-run
endif
ifeq ($(JSON),1)
  BUILD_FLAGS += --json
endif

TEST_FLAGS =
ifeq ($(VERBOSE),1)
  TEST_FLAGS += --verbose
endif
ifeq ($(JSON),1)
  TEST_FLAGS += --json
endif
ifeq ($(DRY_RUN),1)
  TEST_FLAGS += --dry-run
endif

.PHONY: deps build test run-cli run-ui clean all help publish appimage test-all

help:
	@echo "OpenKH Linux Native Port - Makefile"
	@echo ""
	@echo "Alvos disponíveis:"
	@echo "  deps       Instalar dependências nativas"
	@echo "  build      Compilar OpenKH para Linux"
	@echo "  test       Executar smoke tests headless"
	@echo "  run-cli    Executar comando CLI headless"
	@echo "  run-ui     Abrir ferramenta GUI nativa (sem Wine)"
	@echo "  publish    Publicar app GUI nativo (ex: make publish APP=dpdviewer)"
	@echo "  appimage   Gerar AppImage (ex: make appimage APP=dpdviewer)"
	@echo "  test-all   Executar todos os testes (L0 a L5)"
	@echo "  clean      Remover binários compilados"
	@echo "  all        deps + build + test"
	@echo "  help       Mostrar esta ajuda"
	@echo ""
	@echo "Variáveis:"
	@echo "  VERBOSE=1      Saída detalhada"
	@echo "  DRY_RUN=1      Simulação"
	@echo "  JSON=1         Saída JSON"
	@echo "  CONFIGURATION  Release|Debug (padrão: Release)"
	@echo "  CMD            Comando para run-cli"
	@echo "  ARGS           Argumentos para run-cli"
	@echo "  TOOL           Ferramenta para run-ui (dpdviewer)"
	@echo "  APP            App para publish/appimage (ex: dpdviewer)"

deps:
	@bash $(SCRIPTS_DIR)/install-deps.sh $(BUILD_FLAGS)

build:
	@bash $(SCRIPTS_DIR)/build.sh $(BUILD_FLAGS)

test:
	@bash $(SCRIPTS_DIR)/test.sh $(TEST_FLAGS)

test-all:
	@bash $(SCRIPTS_DIR)/test-all.sh $(TEST_FLAGS)

run-cli:
ifndef CMD
	@echo "ERRO: CMD não especificado. Use: make run-cli CMD=OpenKh.Command.Arc ARGS=\"--help\""
	@exit 1
endif
	@bash $(SCRIPTS_DIR)/run.sh cli $(CMD) $(ARGS)

run-ui:
ifndef TOOL
	@echo "ERRO: TOOL não especificado. Use: make run-ui TOOL=dpdviewer"
	@exit 1
endif
	@bash $(SCRIPTS_DIR)/run.sh ui $(TOOL)

# Mapa APP -> projeto (nome exato do diretório/csproj)
# Ex: APP=dpdviewer -> PROJECT=DpdViewer (diretorio OpenKh.Gui.DpdViewer)
ifeq ($(APP),dpdviewer)
  PROJECT := DpdViewer
else ifeq ($(APP),launcher)
  PROJECT := Launcher
else ifeq ($(APP),modsmanager)
  PROJECT := ModsManager
else
  $(error APP desconhecido: $(APP). Use dpdviewer|launcher|modsmanager)
endif

publish:
ifndef APP
	@echo "ERRO: APP não especificado. Use: make publish APP=dpdviewer"
	@exit 1
endif
	@dotnet publish src/OpenKh.Gui.$(PROJECT)/OpenKh.Gui.$(PROJECT).csproj -c Release -r linux-x64 --self-contained true -p:PublishSingleFile=false -p:DebugType=None -o dist/$(APP)/app/
	@bash $(SCRIPTS_DIR)/generate-launcher.sh $(APP)

appimage:
ifndef APP
	@echo "ERRO: APP não especificado. Use: make appimage APP=dpdviewer"
	@exit 1
endif
	@bash $(SCRIPTS_DIR)/package-appimage.sh $(APP)

clean:
	@rm -rf $(PORT_DIR)/bin
	@rm -rf $(PORT_DIR)/dist
	@rm -f $(PORT_DIR)/openkh-source/OpenKh.Linux.sln
	@echo "Limpeza concluída."

all: deps build test
