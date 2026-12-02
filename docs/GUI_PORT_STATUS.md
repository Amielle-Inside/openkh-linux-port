# GUI Port Status - OpenKH Linux Native

Tabela de progresso da migração das GUis do WPF para Avalonia UI (Linux nativo, sem Wine, sem net8.0-windows).

## Critérios de classificação

| Dificuldade | Critério |
|-------------|----------|
| Fácil | Poucas Views (<5), sem pacotes WPF de terceiros, MVVM limpo, sem P/Invoke, sem System.Drawing |
| Médio | 5-15 Views, pacotes WPF de terceiros (Extended.Wpf.Toolkit, YamlDotNet, etc.), algum System.Drawing limitado |
| Difícil | 15+ Views, controles customizados, 3D (HelixToolkit, Assimp), P/Invoke, System.Drawing.Common pesado, MahApps/ModernWpfUI |

## Status dos projetos

| Projeto | Linhas | Dificuldade | Status | Backend validado | Testes (L0..L5) | Bloqueios |
|---------|--------|-------------|--------|------------------|-----------------|-----------|
| OpenKh.Tools.DpdViewer | ~408 | Fácil | ✅ L0/L1/L2/L3/L4 PASS; L5 PARCIAL | wayland, x11, auto | L0 PASS, L1 PASS (24 testes), L2 PASS (18 comandos), L3 PASS (7 testes + screenshot), L4 PASS (wayland, x11, auto - screenshots aprovados em sessão KDE real 29/11; evidência desatualizada após correções do binário - aguardando rodada 5), L5 PARCIAL (sem display real no contexto do agente; controle negativo OK: código 2 sem display) | - |
| OpenKh.Tools.BbsEventTableEditor | ~507 | Fácil | ⬜️ pendente | não validado | SKIPPED | - |
| OpenKh.Tools.IdxImg | ~848 | Fácil | ⬜️ pendente | não validado | SKIPPED | - |
| OpenKh.Tools.ObjentryEditor | ~872 | Fácil | ⬜️ pendente | não validado | SKIPPED | System.Windows.Interactivity.WPF |
| OpenKh.Tools.BarEditor | ~969 | Fácil | ⬜️ pendente | não validado | SKIPPED | - |
| OpenKh.Tools.Launcher | ~1033 | Fácil/Médio | ⏳ L0/L1/L2/L3 PASS; L4 PARCIAL (sem evidência de sessão real); L5 PARCIAL | wayland, x11, auto | L0 PASS, L1 PASS, L2 PASS, L3 PASS (headless), L4 PARCIAL (sem display real), L5 PARCIAL (sem display real) | - |
| OpenKh.Tools.Kh2PlaceEditor | ~444 | Fácil | ⬜️ pendente | não validado | SKIPPED | System.Text.Encoding.CodePages |
| OpenKh.Tools.Kh2LocalSetEditor | ~704 | Fácil | ⬜️ pendente | não validado | SKIPPED | - |
| OpenKh.Tools.ImageViewer | ~1305 | Médio | ⬜️ pendente | não validado | SKIPPED | - |
| OpenKh.Tools.KhBonViewer | ~1317 | Médio | ⬜️ pendente | não validado | SKIPPED | - |
| OpenKh.Tools.Kh2MsetEditor | ~1252 | Médio | ⬜️ pendente | não validado | SKIPPED | - |
| OpenKh.Tools.CtdEditor | ~1683 | Médio | ⬜️ pendente | não validado | SKIPPED | Microsoft.Extensions.DependencyInjection, ReactiveProperty |
| OpenKh.Tools.Kh2TextEditor | ~1529 | Médio | ⬜️ pendente | não validado | SKIPPED | ColorPickerWPF, YamlDotNet |
| OpenKh.Tools.Kh2SystemEditor | ~2116 | Médio | ⬜️ pendente | não validado | SKIPPED | Extended.Wpf.Toolkit, YamlDotNet, NPOI |
| OpenKh.Tools.Kh2BattleEditor | ~2306 | Médio | ⬜️ pendente | não validado | SKIPPED | - |
| OpenKh.Tools.KhModels | ~1803 | Médio/Difícil | ⬜️ pendente | não validado | SKIPPED | HelixToolkit.Wpf (3D) |
| Simple3DViewport | ~1329 | Difícil | ⬜️ pendente | não validado | SKIPPED | net6.0-windows, 3D |
| OpenKh.Tools.ModsManager | ~14100 | Médio | ⏳ Caminho A (PR #1288, net10.0) — L0/L1/L2/L3 PASS; L4 PENDENTE (crash 134 corrigido no código, aguardando validação na sessão real); L5 PARCIAL | wayland, x11, auto | Caminho A compila e roda com try/catch (código 3 em falha, não 134). L4 não validado na sessão KDE real (usuário deve rodar test-ui-session.sh no Konsole). Recursos listados (wizard, Panacea/LuaBackend, bibliotecas Steam, instalação por Git, execução do jogo, catálogo online, Profiles) são do upstream, não validados. Zip Slip protegido no Caminho B; testar separadamente no Caminho A. Caminho B mantido como legado (~22% paridade). | - |
| OpenKh.Tools.Kh2ObjectEditor | ~11017 | Difícil | ⬜️ pendente | não validado | SKIPPED | CommunityToolkit.Mvvm, MahApps.Metro, ModernWpfUI |
| OpenKh.Tools.Kh2MdlxEditor | ~4127 | Difícil | ⬜️ pendente | não validado | SKIPPED | System.Drawing.Common |
| Xe.Tools.Wpf | ~4563 | Difícil | ⬜️ pendente | não validado | SKIPPED | - |
| ModelingToolkit | ~2587 | Difícil | ⬜️ pendente | não validado | SKIPPED | AssimpNet, HelixToolkit.Wpf, System.Drawing.Common, net6.0-windows |
| OpenKh.Tools.Common.Wpf | ~1382 | - | ⬜️ pendente | não validado | SKIPPED | Biblioteca compartilhada WPF (controles customizados, DllImport msvcrt) |

## Base compartilhada

| Componente | Status | Notas |
|------------|--------|-------|
| OpenKh.Gui.Shared (tema Fluent, estilos, serviços abstratos) | ✅ pronto | - |
| Avalonia templates instalados | ✅ pronto | - |
| scripts/check-wayland.sh | ✅ pronto | Verificação estática: proíbe Windows/WPF/Wine; permite X11 como fallback; exige `Avalonia.Wayland` |
| scripts/test.sh (L0 integrado) | ✅ pronto | check-wayland.sh executado como primeiro teste |
| Launcher .sh (dpdviewer) | ✅ pronto | dist/dpdviewer/openkh-dpdviewer.sh (tenta Wayland, cai para X11/XWayland, código 2 só sem display) |
| Arquivo .desktop (dpdviewer) | ✅ pronto | dist/dpdviewer/openkh-dpdviewer.desktop |
| scripts/package-appimage.sh | ✅ pronto | Gera AppImage com appimagetool |
| Makefile (alvos publish/appimage) | ✅ pronto | make publish APP=dpdviewer, make appimage APP=dpdviewer |

## Regras

- Nenhum projeto novo referencia `net8.0-windows`, `UseWPF`, `UseWindowsForms` ou `PresentationFramework`. Target framework: `net8.0`.
- **Wayland-first com fallback XWayland:** todos os projetos GUI usam `Avalonia.Wayland` + `UseWayland()` como backend nativo preferido. X11/XWayland é permitido somente como fallback controlado por `OPENKH_BACKEND=auto|wayland|x11` e `--backend`. Nenhuma referência a `XOpenDisplay`, `xvfb` ou `xdg`-só-X.
- `./scripts/run.sh ui <app>` abre a GUI nativa, sem Wine. Tenta Wayland primeiro; cai para X11/XWayland se o nativo falhar; sai com código 2 só se não houver nenhum display.
- `./scripts/build.sh` compila CLI e GUI em um Linux limpo.
- A CLI atual continua passando no smoke test (4/4).
- Cada app tem smoke test de GUI (abre janela principal, espera 3s, retorna 0).
- Não modificar nem apagar projetos WPF originais nem a CLI.
- Bazzite é Fedora Atomic (imutável): não use `rpm-ostree install`. Use `$HOME`, `distrobox`/`toolbox` ou binários self-contained.

## Histórico

- 2026-11-29: Início da migração GUI → Avalonia. Inventário criado.
- 2026-11-29: OpenKh.Gui.Shared e OpenKh.Gui.DpdViewer criados (Avalonia 11.2.0, X11 via UsePlatformDetect).
- 2026-11-29: Migração para Avalonia 12.2.0 + UseWayland() (Wayland nativo, sem XWayland). DpdViewer compila com 0 erros.
- 2026-11-29: scripts/check-wayland.sh criado (L0 estática) e integrado ao test.sh.
- 2026-11-29: Backend Wayland-first com fallback XWayland (OPENKH_BACKEND=auto|wayland|x11, --backend).
- 2026-11-29: Remoção do ReactiveUI, Clipboard via wl-copy/wl-paste fallback, Wine removido da GUI.
- 2026-11-29: Central Package Management (Directory.Packages.props + Directory.Build.props).
- 2026-11-29: Launcher .sh, .desktop e package-appimage.sh criados para DpdViewer.
- 2026-11-29: scripts/new-gui-app.sh criado (template para os 22 apps restantes).
- 2026-11-29: scripts/test-all.sh criado (orquestrador L0 a L5).
- 2026-11-29: Makefile atualizado com alvos test-all, publish, appimage.
- 2026-11-29: DpdViewer validado em sessão KDE Wayland real (L4 PASS, 3 screenshots aprovados em test-results/dpdviewer/).
- 2026-11-29: L5 reavaliado (PARCIAL em headless, código 2 sem display — esperado).
- 2026-11-30: L5 do DpdViewer reavaliado em sessão Wayland real (PASS: .sh e AppImage código 0 com WAYLAND_DISPLAY=wayland-1).
- 2026-11-30: Launcher nativo (OpenKh.Gui.Launcher) criado, compilado, publicado e validado em Wayland (código 0).
- 2026-11-30: test-all.sh reescrito com matriz por app, regra de frescor de evidência e L5 por backend.
- 2026-11-30: x11-diagnostico.md criado (X11 não testável fora da sessão gráfica real).
- 2026-11-30: ModsManager nativo (OpenKh.Gui.ModsManager) criado via Caminho B (port próprio, Avalonia 12.2.0). MVP: lista de mods, ativar/desativar, remover, instalar mod de teste. Validado em Wayland (código 0), 3 backends L5 PASS.
- 2026-11-30: dist/apps.json atualizado: ModsManager e Launcher de planned → ready.
- 2026-11-30: CORREÇÃO — test-package.sh reescrito com prova no log (comando, variáveis de display, linha "Backend:", código, PID), controle negativo (wayland sem display deve retornar 2) e --smoke-test honesto.
- 2026-11-30: CORREÇÃO — test-ui-session.sh reescrito com prova no log, validação de screenshot por check-screenshot.py, e código de saída 2 quando nenhum backend passa.
- 2026-11-30: CORREÇÃO — test-all.sh reescrito com matriz por app, controle negativo obrigatório, L3/L4/L5 por app, regra de frescor de evidência.
- 2026-11-30: CORREÇÃO — launchers .sh corrigidos para respeitar OPENKH_BACKEND explícito (sem fallback automático para X11 quando wayland é solicitado).
- 2026-11-30: DOCS — ModsManager rebaixado para ⏳ MVP; L4 de Launcher/ModsManager = PARCIAL (sem evidência de sessão real).
- 2026-11-30: CORREÇÃO — Program.cs de DpdViewer, Launcher e ModsManager com try/catch (backend falha com código 2 + mensagem clara, não exceção não tratada).
- 2026-11-30: CORREÇÃO — test-all.sh com agregação "pior estado vence" na matriz, código de saída ≠ 0 com FAIL, auto-verificação de contagem de linhas.
- 2026-11-30: CORREÇÃO — ClipboardService do ModsManager usa TopLevel.Clipboard + SetTextAsync/TryGetTextAsync (Avalonia 12 breaking changes) com fallback wl-*.
- 2026-11-30: CORREÇÃO — Zip Slip protegido em ModService.InstallModFromZip (Path.GetFullPath + validação de caminho; teste L1 em test-results/l1-zipslip.md).
- 2026-11-30: Caminho A bloqueado após 3 tentativas (SDK 10, Avalonia.Wayland 12.1.1, System.Collections.Immutable 9.0.0). Conflito de System.Collections.Immutable não resolvido.
- 2026-11-30: Usuário rodou rodada 5 na sessão KDE real (manual-rodada5.md); ModsManager falhou com código 134 em wayland/x11 (binário pré-try/catch); aguardando re-teste com binário corrigido.
- 2026-12-01: Caminho A reaberto e corrigido (net10.0, System.Collections.Immutable 10.0.0.0, try/catch com código 3, CrashHandler). Crash 134 corrigido no código; aguardando validação na sessão real.
- 2026-12-02: Adicionado StartupWatchdog (código 4 se MainWindow não exibida em OPENKH_STARTUP_TIMEOUT) a todos os Program.cs. Pré-checagem de display (check_display) adicionada a todos os launchers .sh. test-ui-session.sh não exporta mais DOTNET_ROOT do SDK 8. Paridade refeita com duas colunas (presente vs validado). publish-docs.sh e ENVIOS.log criados para controle de envios sem duplicar.
