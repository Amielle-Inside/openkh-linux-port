# Guia de Contribuição

Obrigado por se interessar em contribuir com o OpenKH Linux Native Port!

## Como contribuir

1. **Abra uma issue** para discutir a mudança proposta antes de enviar um PR.
2. **Crie um branch** a partir de `main`: `feat/<tema>`, `fix/<tema>`, `docs/<tema>`, `test/<tema>`, `chore/<tema>`.
3. **Siga o padrão de commits** (Conventional Commits): `feat(modmanager): ...`, `fix(launcher): ...`, `docs(reports): ...`, `test(l3): ...`.
4. **Envie um PR** para `main`. O PR deve passar no check `docs-lint`.
5. **PRs de documentação** podem ser mesclados quando o `docs-lint` estiver verde.
6. **PRs de código** com L4/L5 pendentes recebem o rótulo `needs-user-validation` e ficam abertos até o usuário validar na sessão real.

## Regras do port

- Sem Wine/Proton na GUI. Sem `net8.0-windows`, `UseWPF`, `UseWindowsForms` ou `PresentationFramework`.
- Wayland-first com fallback XWayland (`OPENKH_BACKEND=auto|wayland|x11`).
- Logs em `$OPENKH_LOG_DIR` (padrão: `$OPENKH_PORT_DIR/logs`).
- Nunca commitar binários, SDKs, AppImages, logs, segredos ou arquivos do jogo.

## Estrutura de pastas

- `scripts/` — Scripts de build, teste e utilitários
- `src/` — Projetos Avalonia (DpdViewer, Launcher, Shared)
- `tests/` — Testes xUnit (Zip Slip, etc.)
- `docs/` — Documentação (status, relatórios, planos, consolidado)
- `patches/` — Patches locais para o ModManager (Caminho A)
- `openkh-source/` — Submódulo OpenKH/OpenKh
- `upstream-modmanager/` — Submódulo ModManager (PR #1288)
