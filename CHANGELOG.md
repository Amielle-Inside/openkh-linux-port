# Changelog

## [v0.1.0] - 2026-12-02

### Adicionado
- Port nativo do DpdViewer (Avalonia 12.2.0, Wayland-first + XWayland)
- Port nativo do Launcher (Avalonia 12.2.0, Wayland-first + XWayland)
- Caminho A do ModsManager (PR #1288, net10.0 self-contained)
- Try/catch e handlers globais de exceção em todos os Program.cs
- StartupWatchdog (código 4 se MainWindow não exibida no tempo limite)
- Pré-checagem de display (check_display) em todos os launchers .sh
- Logs em `$OPENKH_LOG_DIR` com caminho impresso no console
- Serilog com sink de arquivo para o ModManager
- Teste automático de crash forçado (`OPENKH_TEST_CRASH=1`)
- Teste L1 de Zip Slip (xUnit, automação completa)
- scripts/consolidate-docs.sh, scripts/publish-docs.sh
- Controle de envios com ENVIOS.log e MANIFESTO_*.md

### Corrigido
- Crash 134 do ModManager (conflito de System.Collections.Immutable resolvido com net10.0)
- DOTNET_ROOT do SDK 8 vazando no ambiente do test-ui-session.sh
- Contagem de PASS/PARCIAL no summary.md (cada camada = 1 unidade)
- Regra de frescor de evidência (mtime comparação)

### Alterado
- README atualizado para refletir o estado real dos 3 apps
- GUI_PORT_STATUS.md: ModsManager rebaixado para PENDENTE (aguardando validação real)
- Paridade do ModsManager refeita com duas colunas (presente vs validado)
