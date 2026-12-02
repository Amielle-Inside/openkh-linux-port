# OpenKH Linux Native Port

Port nativo do OpenKH para Linux, com GUI em Avalonia UI (Wayland-first + fallback XWayland),
CLI headless, sem Wine, sem net8.0-windows.

## Status (gerado a partir de docs/status/GUI_PORT_STATUS.md)

| App | Status | L0 | L1 | L2 | L3 | L4 | L5 | Evidência |
|-----|--------|----|----|----|----|----|----|-----------|
| DpdViewer | ✅ L0–L3 PASS | PASS | PASS | PASS | PASS | PENDENTE (nova rodada necessária) | PARCIAL | [docs/status/GUI_PORT_STATUS.md](docs/status/GUI_PORT_STATUS.md) |
| Launcher | ⏳ Em andamento | PASS | PASS | PASS | PASS | PENDENTE | PARCIAL | [docs/status/GUI_PORT_STATUS.md](docs/status/GUI_PORT_STATUS.md) |
| ModsManager (Caminho A) | ⏳ Em andamento | PASS | PASS | PASS | PASS | PENDENTE (crash 134 corrigido no código, aguardando validação) | PARCIAL | [docs/status/GUI_PORT_STATUS.md](docs/status/GUI_PORT_STATUS.md) |

Camadas:
- **L0**: Verificação estática (sem WPF/Wine/net8.0-windows)
- **L1**: Testes de unidade (incluindo Zip Slip)
- **L2**: Smoke test CLI (18 comandos OpenKh.Command.*)
- **L3**: Teste de inicialização headless (Avalonia.Headless)
- **L4**: Teste de sessão gráfica real (requer usuário no Konsole — rodar `test-ui-session.sh`)
- **L5**: Teste de pacote (.sh e AppImage)

**Nenhum status é marcado como "Resolvido" ou "PASS" sem evidência datada e posterior ao último build.** Veja `docs/status/GUI_PORT_STATUS.md` para o estado detalhado e links de evidência.

## Como rodar (num clone do repositório)

```bash
# 1. Clonar com submódulos (obrigatório)
git clone --recurse-submodules https://github.com/Amielle-Inside/openkh-linux-port.git
cd openkh-linux-port

# 2. Baixar o .NET SDK 8.0.416 (sem rpm-ostree)
./scripts/install-deps.sh --verbose

# 3. Compilar todos os projetos
./scripts/build.sh --verbose --configuration Release

# 4. Executar bateria de testes (L0 a L3 headless)
./scripts/test-all.sh --verbose

# 5. Abrir uma GUI nativa (ex.: DpdViewer)
./scripts/run.sh ui dpdviewer --smoke-test

# 6. Ou abrir o Mods Manager (Caminho A)
./scripts/run.sh ui modmanager --smoke-test
```

**Não existe `dist/` num clone limpo.** Os binários são gerados por `scripts/build.sh` e publicados por `make publish APP=<app>`.

## Variáveis de ambiente

| Variável | Padrão | Descrição |
|----------|--------|-----------|
| `OPENKH_PORT_DIR` | diretório do script | Diretório base do port |
| `OPENKH_BACKEND` | `auto` | Backend da GUI: `auto`, `wayland`, `x11` |
| `OPENKH_LOG_DIR` | `$OPENKH_PORT_DIR/logs` | Diretório de logs de sessão e crash |
| `OPENKH_STARTUP_TIMEOUT` | `10` | Segundos para watchdog de inicialização (código 4) |
| `OPENKH_GAME_DIR` | (não definido) | Diretório do jogo KH2 (obrigatório para operações de jogo) |
| `OPENKH_TEST_CRASH` | (não definido) | `1` para forçar exceção e testar logging de crash |

## Logs

Todos os lançadores gravam stdout+stderr em `$OPENKH_LOG_DIR/<app>-<data>.log`.
A primeira linha do console mostra o caminho: `[openkh] log: <caminho completo>`.

Crash logs são gravados em `$OPENKH_LOG_DIR/crash-<app>-<data>.log`.

## Submódulos

- `openkh-source` → https://github.com/OpenKH/OpenKh.git
- `upstream-modmanager` → https://github.com/OpenKH/OpenKh.git (commit do PR #1288)

## Como contribuir

Veja `CONTRIBUTING.md`. Resumo:
1. Abra uma issue para discutir a mudança
2. Crie um branch: `feat/<tema>`, `fix/<tema>`, `docs/<tema>`, `test/<tema>`, `chore/<tema>`
3. Siga Conventional Commits: `feat(modmanager): ...`, `fix(launcher): ...`
4. Envie um PR para `main`. O PR deve passar no check `docs-lint`.

## Aviso legal

Projeto não oficial e não afiliado ao OpenKH, Square Enix ou Disney.
Não contém nem distribui arquivos do jogo Kingdom Hearts.

Licença: Apache-2.0 (veja LICENSE)
