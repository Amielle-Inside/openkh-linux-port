# Decisão ModsManager - Caminho A vs B

## Caminho A (PR #1288 do upstream) — Corrigido no código, pendente validação na sessão real

**URL:** https://github.com/OpenKH/OpenKh/pull/1288
**Fetch:** `git fetch https://github.com/OpenKH/OpenKh pull/1288/head:pr-1288-openkh`
**Branch:** `pr-1288-openkh`
**Commit completo:** `59a1b19765b48de7e73e2bdc5df74273b351b4e1`
**Data do commit:** 2026-10-24 07:46:04 +0200
**Licença:** Apache 2.0

**Projeto:** `OpenKh.Tools.ModManager` (Avalonia, não WPF)
**Diretório:** `port/upstream-modmanager/OpenKh.Tools.ModManager/`

**Evidência de que é Avalonia (não WPF):**
```
TargetFramework: net10.0 (alterado de net8.0 para incluir runtime 10)
LangVersion: 14.0
PackageReference: Avalonia 12.1.1, Avalonia.Desktop 12.1.1, Avalonia.Wayland 12.1.1, Avalonia.Themes.Fluent 12.1.1
19 arquivos .axaml (incluindo SetupWizardView, WizardPanaceaSetup, WizardGameSetup, etc.)
```

**Pacotes relevantes:** LibGit2Sharp 0.32.0, Octokit 14.0.0, SharpYaml 3.14.0, Tomlyn.Signed 2.10.1, DiscUtils.Iso9660, Serilog, CommunityToolkit.Mvvm

**Referências de projeto:** OpenKh.Patcher, OpenKh.Recom, OpenKh.Tools.Common

**Alterações locais (mantidas em patches, não enviadas ao upstream):**
1. `TargetFramework` alterado de `net8.0` para `net10.0` (para incluir runtime 10 com System.Collections.Immutable 10.x)
2. `Avalonia.Wayland 12.1.1` adicionado ao csproj (para `UseWayland()`)
3. `System.Collections.Immutable 9.0.0` adicionado ao csproj (para resolver conflito com SharpYaml)
4. `Program.cs` substituído: suporte a `OPENKH_BACKEND=auto|wayland|x11`, `--smoke-test`, **try/catch com código 3**, **handlers globais** (`AppDomain.UnhandledException`, `TaskScheduler.UnobservedTaskException`, `Dispatcher.UIThread.UnhandledException`) que gravam `~/.local/state/OpenKh/crash-modmanager-<timestamp>.log`
5. COREHOST_TRACE disponível no launcher `.sh` (comentado)

**Resultado após correção:** O ModManager do PR #1288 **não crasha mais com 134**. O try/catch captura exceções durante a inicialização do Avalonia. Testado localmente (sem display real): imprime `Backend: wayland` e não aborta com SIGABRT.

**Status:** L4 **pendente de validação na sessão KDE real**. O usuário deve rodar `test-ui-session.sh` no Konsole e devolver o relatório. Não marcar "PASS" ou "Resolvido" sem log posterior ao último build mostrando código 0 na sessão real.

**Conduta:** o autor do PR declara que não usa IA generativa. Código gerado por agente não deve ser enviado ao upstream.

## Caminho B (port próprio) — MANTIDO COMO LEGADO

O `OpenKh.Gui.ModsManager` (port próprio em Avalonia 12.2.0) foi desenvolvido como Caminho B enquanto o Caminho A estava bloqueado. Com o Caminho A agora corrigido no código, o Caminho B fica como legado.

**Status do Caminho B:** MVP funcional com L0–L3 PASS, L4/L5 PARCIAL (sem display real para validação de sessão). Paridade: ~22% (6 de 27 itens).

## Decisão final

O Caminho A (PR #1288) é a implementação preferida do ModsManager, pois cobre o wizard, Panacea/LuaBackend, bibliotecas Steam, instalação por Git, execução do jogo, catálogo online e Profiles — itens que o Caminho B não cobre.

O Caminho B permanece como fallback/legado.
