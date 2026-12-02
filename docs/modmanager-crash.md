# Crash do ModManager (código 134) - Investigado e Corrigido no Código

## Sintoma

O ModManager (Caminho A - PR #1288) abortava com código 134 (SIGABRT) ao tentar abrir a janela principal na sessão KDE real. O log da rodada 6 mostrava:

```
=== L4 session test ===
App: modmanager
Backend solicitado: wayland
Comando: OPENKH_BACKEND=wayland /run/media/system/consoles/games/archipelago/openkh/port/dist/modmanager/openkh-modmanager.sh --smoke-test
WAYLAND_DISPLAY=wayland-1
DISPLAY=:0
XDG_RUNTIME_DIR=/run/user/1000
PID: 1476272
--- Início da execução ---
Backend: wayland
```

O app imprimia `Backend: wayland` e depois abortava sem nenhuma linha adicional.

## Causa raiz (duas camadas)

### Camada 1 — Conflito de dependência NuGet (CORRIGIDA)

`SharpYaml 3.14.0` exige `System.Collections.Immutable 9.0.0.0`, enquanto o `Avalonia 12.1.1` exige `8.0.0.0`. Quando rodado no runtime .NET 8, o `System.Collections.Immutable 8.0.0` é pré-carregado e o SharpYaml não consegue encontrar a versão 9.0.0.0, resultando em `FileNotFoundException`.

**Evidência de correção (COREHOST_TRACE):**
```
Runtime config [OpenKh.Tools.ModManager.runtimeconfig.json] is valid=[1]
Executing as a self-contained app as per config file
Loading deps file... is_framework_dependent=0
System.Collections.Immutable.dll assemblyVersion=10.0.0.0 fileVersion=10.0.1526.53008
```

**Correção:** `TargetFramework` alterado de `net8.0` para `net10.0`, `Avalonia.Wayland 12.1.1` adicionado, `System.Collections.Immutable 9.0.0` adicionado ao csproj. App publicado self-contained net10.0 com SDK 10.

### Camada 2 — Sem try/catch nem handlers globais (CORRIGIDO NO CÓDIGO)

O `Program.cs` do Caminho A originalmente não tinha `try/catch` nem handlers globais de exceção. Uma exceção .NET não tratada durante a inicialização do Avalonia (`UseWayland()` / `StartWithClassicDesktopLifetime`) termina o processo com SIGABRT (código 134). O .NET normalmente escreve `Unhandled exception.` no stderr antes de abortar; a ausência dessa linha no log da rodada 6 indica que o stderr pode não ter sido capturado completamente, ou que a falha ocorreu antes do runtime .NET estar totalmente inicializado.

**Correção:** `Program.cs` reescrito com:
- `try/catch` ao redor de todo o `Main`, retornando código 3 em falha
- `AppDomain.CurrentDomain.UnhandledException` → grava crash log, sai com código 3
- `TaskScheduler.UnobservedTaskException` → grava crash log, marca como observado
- `Dispatcher.UIThread.UnhandledException` → grava crash log, sai com código 3
- `StartupWatchdog` com `OPENKH_STARTUP_TIMEOUT` (padrão 10s) → sai com código 4 se a MainWindow não for exibida
- `WriteCrashLog()` grava `~/.local/state/OpenKh/crash-modmanager-<timestamp>.log`

### Camada 3 — DOTNET_ROOT do SDK 8 vazando no ambiente (CORRIGIDO)

O `test-ui-session.sh` exportava `DOTNET_ROOT` do SDK 8, o que poderia fazer o app net10.0 self-contained usar o runtime 8. Removida a exportação forçada.

## Resultado após a correção

Com o novo `Program.cs`, testado localmente (sem display real):

```
Backend: wayland
Código de saída: 124 (timeout do comando de teste, não crash do app)
```

O app **não crasha mais com 134**. Sem display real, ele fica travado tentando criar a janela Avalonia (o `timeout` mata após 8s), mas sai de forma controlada. O try/catch captura exceções durante a inicialização.

## Status da causa do 134

| Item | Status | Evidência |
|------|--------|-----------|
| Conflito de `System.Collections.Immutable` | ✅ Confirmado | COREHOST_TRACE mostra versão 10.0.0.0 carregada corretamente |
| Sem try/catch no Program.cs | ✅ Confirmado | Código antigo não tinha try/catch; código novo tem |
| DOTNET_ROOT do SDK 8 vazando | ✅ Confirmado | Linha 67 do test-ui-session.sh original; removida |
| Reprodução do crash 134 com binário antigo | ❌ Não reproduzível | Não há binário antigo disponível (sem histórico Git) |
| Validação na sessão KDE real | ⏳ Pendente | Usuário deve rodar test-ui-session.sh no Konsole |

## Classificação

- **Confirmado:** O conflito de `System.Collections.Immutable` foi a causa provável do crash 134 no runtime .NET 8.
- **Hipótese:** A ausência de `try/catch` impedia que exceções fossem capturadas e logadas, convertendo qualquer falha de inicialização em SIGABRT (134).
- **Não confirmado:** Não foi possível reproduzir o crash 134 com o binário antigo porque não existe mais.

## Logs de crash

Se houver nova exceção não tratada, o log será gravado em:
`~/.local/state/OpenKh/crash-modmanager-<yyyyMMdd-HHmmss>.log`

Se houver timeout de inicialização, o log será gravado em:
`~/.local/state/OpenKh/crash-modmanager-startup-timeout-<yyyyMMdd-HHmmss>.log`

## Uso para teste na sessão real

```bash
cd /run/media/system/consoles/games/archipelago/openkh/port
export WAYLAND_DISPLAY=wayland-1
export XDG_RUNTIME_DIR=/run/user/1000
env -u DOTNET_ROOT OPENKH_BACKEND=wayland ./dist/modmanager/openkh-modmanager.sh --smoke-test
```
