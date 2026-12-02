# OpenKH Linux Native Port

Port nativo do OpenKH para Linux, com GUI em Avalonia UI (Wayland-first + fallback XWayland),
CLI headless, sem Wine, sem net8.0-windows.

## Status

| App | Status | L0 | L1 | L2 | L3 | L4 | L5 |
|-----|--------|----|----|----|----|----|----|
| DpdViewer | ✅ Pronto | PASS | PASS | PASS | PASS | PASS (evidência de sessão real) | PARCIAL (sem display real no CI) |
| Launcher | ⏳ Em andamento | PASS | PASS | PASS | PASS | PARCIAL (aguardando sessão real) | PARCIAL |
| ModsManager (Caminho A) | ⏳ Em andamento | PASS | PASS | PASS | PASS | PENDENTE (crash 134 corrigido no código, aguardando validação na sessão real) | PARCIAL |

Camadas:
- **L0**: Verificação estática (sem WPF/Wine/net8.0-windows)
- **L1**: Testes de segurança (Zip Slip, etc.)
- **L2**: Smoke test CLI (4/4 comandos passando)
- **L3**: Teste de inicialização headless (Avalonia.Headless)
- **L4**: Teste de sessão gráfica real (requer usuário no Konsole)
- **L5**: Teste de pacote (.sh e AppImage)

## Como rodar

```bash
cd /caminho/do/port

# DPD Viewer
./dist/dpdviewer/openkh-dpdviewer.sh --smoke-test

# Launcher
./dist/launcher/openkh-launcher.sh --smoke-test

# Mods Manager (Caminho A - PR #1288)
./dist/modmanager/openkh-modmanager.sh --smoke-test

# Variáveis de ambiente
export OPENKH_BACKEND=wayland   # auto|wayland|x11
export OPENKH_LOG_DIR=$PWD/logs  # padrão: <port>/logs
export OPENKH_STARTUP_TIMEOUT=10 # segundos para watchdog de inicialização
```

## Logs

Todos os lançadores gravam stdout+stderr em `$OPENKH_LOG_DIR/<app>-<data>.log`
(padrão: `$OPENKH_PORT_DIR/logs`). A primeira linha do console mostra o caminho:
`[openkh] log: <caminho completo>`

Crash logs são gravados em `$OPENKH_LOG_DIR/crash-<app>-<data>.log`.

## Repositório

Este repositório contém apenas o código do port e documentação.
Os binários compilados, SDKs .NET, AppImages e arquivos do jogo NÃO são versionados.

Submódulos:
- `openkh-source` → https://github.com/OpenKH/OpenKh.git
- `upstream-modmanager` → https://github.com/TopazTK/OpenKh.git (commit do PR #1288)

## Aviso legal

Projeto não oficial e não afiliado ao OpenKH, Square Enix ou Disney.
Não contém nem distribui arquivos do jogo Kingdom Hearts.

Licença: Apache-2.0 (veja LICENSE)
