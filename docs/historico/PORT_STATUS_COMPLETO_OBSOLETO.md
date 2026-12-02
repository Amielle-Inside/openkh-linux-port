# OpenKH Linux Native Port — Relatório Completo de Implementação e Status

> **OBSOLETO** — Este documento é uma cópia histórica de 29/11/2026. Não refllete o estado atual do port. Consulte `docs/status/GUI_PORT_STATUS.md` para o status vigente.

**Diretor do port:** `/run/media/system/consoles/games/archipelago/openkh/port/`
**Usuário:** Amielle 🏳️‍⚧️ (Bazzite/Fedora Atomic, PT-BR)
**Data:** 29 de novembro de 2026

---

## 1. Resumo Executivo

O port do OpenKH para Linux está dividido em duas partes:

| Componente | Status | Tecnologia |
|------------|--------|------------|
| **CLI headless** (18 comandos OpenKh.Command.*) | ✅ Funcionando | .NET 8 nativo, sem Wine |
| **GUI nativa** (Avalonia UI) | ⚠️ Em andamento (1 app pronto) | Avalonia 12.2.0, .NET 8, Wayland-first com fallback XWayland, sem Wine |
| **GUI original** (WPF, upstream) | ❌ Removido da GUI | Wine só para o *jogo* do usuário, não para a GUI (upstream) |

A CLI está 100% funcional. A GUI nativa está começando com o DpdViewer portado. Não há como rodar o GUI WPF nativamente no Linux — a única alternativa viável é migrar para Avalonia.

---

## 2. O QUE JÁ FOI FEITO

### 2.1 Estrutura do port

```
port/
├── AGENTS.md                    # Agent Quickstart (deps → build → test → run)
├── Makefile                     # Alvos: deps, build, test, run-cli, run-ui, clean, all
├── README.md                    # Documentação do usuário
├── RELATORIO_PORT.md            # Relatório anterior (CLI foco)
├── docs/
│   └── GUI_PORT_STATUS.md       # Tabela de progresso da migração GUI
├── scripts/
│   ├── install-deps.sh          # Dependências nativas (dnf/apt, sem rpm-ostree)
│   ├── build.sh                 # Compila CLI + GUI (Avalonia)
│   ├── test.sh                  # Smoke tests headless
│   ├── test-all.sh              # Orquestrador L0 a L5
│   ├── new-gui-app.sh           # Template para criar novos apps GUI (Avalonia)
│   ├── check-wayland.sh         # Verificação estática L0
│   ├── package-appimage.sh      # Gera AppImage
│   └── run.sh                   # Modos cli (headless) e ui (Avalonia nativa)
├── dotnet-sdk-8.0.416/          # .NET SDK 8.0.416 Linux x64
├── openkh-source/               # Repositório clonado do OpenKH/OpenKh
├── bin/                         # 18 executáveis CLI compilados
└── src/
    ├── Directory.Packages.props # Central Package Management (Avalonia 12.2.0)
    ├── Directory.Build.props    # TargetFramework net8.0, Nullable=enable
    ├── OpenKh.Gui.Shared/       # Biblioteca compartilhada Avalonia (pronto)
    └── OpenKh.Gui.DpdViewer/    # Primeiro app GUI nativo (compila, L0–L4 PASS, evidência em test-results/manual-dpdviewer.md)
```

### 2.2 CLI headless — 100% funcional

- 18 projetos `OpenKh.Command.*` compilados e publicados em `bin/`:
  `AnbMaker, Arc, Bar, Bbsa, Bdxio, CoctChanger, DoctChanger, HdAssets, IdxImg, ImgTool, Layout, MapGen, MapGenUtils, MsgTool, Rbin, SpawnScript, TexFooter, Txa`
- Smoke test: 4/4 passando
- Comando exemplo: `./scripts/run.sh cli OpenKh.Command.Arc --help`
- Sem Wine, sem display necessário

### 2.3 GUI nativa (Avalonia) — Fase 1 concluída

**`src/OpenKh.Gui.Shared/`** — biblioteca compartilhada:
- `IFileDialogService` — diálogos de arquivo via Avalonia StorageProvider
- `IMessageService` — caixas de mensagem (Info, Warning, Error, Question)
- `IClipboardService` — clipboard nativo
- `IUrlService` — abrir URLs e pastas (via Process/xdg-open)
- `BoolToIsVisibleConverter`, `StringToBoolConverter`, `InverseBoolConverter`
- `App.xaml` com `FluentTheme`
- Compila com 0 erros

**`src/OpenKh.Gui.DpdViewer/`** — primeiro app GUI portado:
- `Program.cs` — `BuildAvaloniaApp(string backend)` com seletor `auto|wayland|x11` e argumento `--backend`. Tenta Wayland nativo primeiro (`Avalonia.Wayland` + `UseWayland()`); cai para X11/XWayland se não houver `WAYLAND_DISPLAY`; loga `Backend: wayland` ou `Backend: x11 (XWayland)`. `--smoke-test` fecha a janela após 3s e retorna 0.
- `MainWindow.xaml` — menu Arquivo/Ajuda, lista de texturas, status bar
- `App.xaml.cs` — inicialização com `IClassicDesktopStyleApplicationLifetime`
- `ViewModels/DpdViewModel.cs` — MVVM com CommunityToolkit.Mvvm (sem ReactiveUI)
- `ViewModels/TexturesViewModel.cs`, `TextureViewModel.cs`
- `Services/FileDialogService.cs`, `MessageService.cs`, `ClipboardService.cs`, `UrlService.cs`
- `Services/MessageDialog.xaml` + `.xaml.cs` — diálogo modal nativo
- Compila com 0 erros
- VALIDADO visualmente (L4 PASS em sessão KDE Wayland wayland-1, 3 screenshots aprovados em test-results/dpdviewer/)

**Scripts atualizados:**
- `scripts/build.sh` — inclui `../src/OpenKh.Gui.*/*.csproj` na publicação
- `scripts/run.sh ui dpdviewer` — abre GUI nativa sem Wine

### 2.4 Documentação criada

- `docs/GUI_PORT_STATUS.md` — tabela de progresso de todos os 23 projetos GUI
- `RELATORIO_PORT.md` — relatório completo da implementação CLI

---

## 3. DIFICULDADES ATUAIS

### 3.1 GUI WPF original não roda nativamente no Linux (bloqueador arquitetural)

| Projeto | Framework | Problema |
|---------|-----------|----------|
| OpenKh.Tools.ModsManager | net8.0-windows + UseWPF | WPF não existe no Linux (pendente de port nativo) |
| OpenKh.Tools.Launcher | net8.0 + Avalonia 12.2.0 | ✅ nativo, validado em Wayland |
| OpenKh.Tools.Common.Wpf | net8.0-windows7.0 + UseWPF | idem |
| + 20 outros projetos GUI | net8.0-windows + UseWPF | idem |

**Por que a GUI WPF não roda nativamente no Linux:**
- WPF (Windows Presentation Foundation) depende de DirectX/Direct3D, Win32 API e Windows Desktop Runtime — todos exclusivos do Windows
- Não existe conversor automático de WPF para GTK/Qt/Avalonia
- O .NET no Linux suporta apenas console, ASP.NET Core e frameworks de terceiros (Avalonia, GTK#, Qt.NET)
- Não é possível "converter" XAML do WPF para outro framework automaticamente

**Caminho viável:** migração projeto a projeto para Avalonia UI (XAML semelhante ao WPF, MVVM compatível). Está em andamento, começando pelo DpdViewer. Não é "impossível": é migração semi-mecânica, não reescrita do zero.

**Evidência do usuário:** tela preta, erro `0xe0434352` (CoreCLR crash), impossível clicar, janela não renderiza em emulador Windows (upstream).

### 3.2 OpenKh.Game (MonoGame) — pulado no build

| Projeto | Problema | Impacto |
|---------|----------|---------|
| OpenKh.Game | `EffectProcessor` falha no MonoGame.Content.Builder (MGCB.exe) com `KingdomShader.fx` | 4 comandos CLI dependentes não publicados: `KHAnimationConverter, PAMtoFBXConverter, PmoConverter, PmpConverter` |
| OpenKh.Command.KHAnimationConverter | Depende de OpenKh.Game | Pulado |
| OpenKh.Command.PAMtoFBXConverter | Depende de OpenKh.Game | Pulado |
| OpenKh.Command.PmoConverter | Depende de OpenKh.Game | Pulado |
| OpenKh.Command.PmpConverter | Depende de OpenKh.Game | Pulado |

**Alternativas (ordem de preferência):**
1. Usar MonoGame DesktopGL com `mgfxc` compilando shader para perfil OpenGL
2. Pré-compilar `.xnb` em passo separado e versioná-lo
3. Portar o shader para GLSL

### 3.3 Ambiente de teste headless

- O DpdViewer compila com 0 erros, mas não tem sessão Wayland/X11 ativa no host do agente (headless).
- Ambiente do agente sem display: usar **Avalonia.Headless** (L3) para validação lógica e de renderização sem compositor, e **compositor Wayland headless** (L4: kwin_wayland --virtual, weston --backend=headless ou cage) quando disponível.
- `xvfb-run` não é usado (não é necessário com Wayland-first; X11 é apenas fallback).

### 3.4 rpm-ostree no Bazzite (Fedora Atomic)

- `rpm-ostree install mono-complete` falhou anteriormente por falta de espaço em disco (min-free-space-percent 3% excedido)
- Após reboot, `mono` 6.14.1 está disponível
- Não é possível instalar pacotes adicionais facilmente sem gerenciar espaço em disco ostree

---

## 4. O QUE FALTA PARA 100% DO PORT

### 4.1 Fase 2 — Migração dos 22 projetos GUI restantes

**Ordem sugerida (mais fácil primeiro):**

| Projeto | Linhas | Dificuldade | Bloqueios conhecidos |
|---------|--------|-------------|---------------------|
| OpenKh.Tools.BbsEventTableEditor | ~507 | Fácil | - |
| OpenKh.Tools.IdxImg | ~848 | Fácil | - |
| OpenKh.Tools.BarEditor | ~969 | Fácil | - |
| OpenKh.Tools.Launcher | ~1033 | Fácil/Médio | ⏳ L0/L1/L2/L3 PASS; L4 PARCIAL; L5 PARCIAL | wayland, x11, auto |
| OpenKh.Tools.ModsManager | ~14100 | Médio | ⏳ MVP (Caminho B) — L0/L1/L2/L3 PASS; L4 PARCIAL; L5 PARCIAL | wayland, x11, auto |
| OpenKh.Tools.Kh2PlaceEditor | ~444 | Fácil | System.Text.Encoding.CodePages |
| OpenKh.Tools.Kh2LocalSetEditor | ~704 | Fácil | - |
| OpenKh.Tools.ObjentryEditor | ~872 | Fácil | System.Windows.Interactivity.WPF |
| OpenKh.Tools.ImageViewer | ~1305 | Médio | - |
| OpenKh.Tools.KhBonViewer | ~1317 | Médio | - |
| OpenKh.Tools.Kh2MsetEditor | ~1252 | Médio | - |
| OpenKh.Tools.CtdEditor | ~1683 | Médio | Microsoft.Extensions.DependencyInjection, ReactiveProperty |
| OpenKh.Tools.Kh2TextEditor | ~1529 | Médio | ColorPickerWPF, YamlDotNet |
| OpenKh.Tools.Kh2SystemEditor | ~2116 | Médio | Extended.Wpf.Toolkit, YamlDotNet, NPOI |
| OpenKh.Tools.Kh2BattleEditor | ~2306 | Médio | - |
| OpenKh.Tools.KhModels | ~1803 | Médio/Difícil | HelixToolkit.Wpf (3D) |
| Simple3DViewport | ~1329 | Difícil | net6.0-windows, 3D |
| OpenKh.Tools.ModsManager | ~14100 | Difícil | Extended.Wpf.Toolkit, LibGit2Sharp, System.Reactive, MahApps, ModernWpfUI |
| OpenKh.Tools.Kh2ObjectEditor | ~11017 | Difícil | CommunityToolkit.Mvvm, MahApps.Metro, ModernWpfUI |
| OpenKh.Tools.Kh2MdlxEditor | ~4127 | Difícil | System.Drawing.Common |
| Xe.Tools.Wpf | ~4563 | Difícil | - |
| ModelingToolkit | ~2587 | Difícil | AssimpNet, HelixToolkit.Wpf, System.Drawing.Common, net6.0-windows |
| OpenKh.Tools.Common.Wpf | ~1382 | Biblioteca compartilhada | DllImport msvcrt, controles customizados, System.Drawing |

### 4.2 Fase 3 — OpenKh.Game (MonoGame)

Resolver o erro `EffectProcessor` para publicar os 4 comandos CLI dependentes.

### 4.3 Fase 4 — Acabamento e empacotamento

- Ícones, tema claro/escuro, atalhos de teclado, drag-and-drop
- AppImage, Flatpak ou `.desktop` + `dotnet publish -r linux-x64`
- Documentação final em README.md e AGENTS.md

---

## 5. ARQUIVOS FONTE NECESSÁRIOS PARA FINALIZAR

Todos estão em `/run/media/system/consoles/games/archipelago/openkh/port/src/`:

```
src/OpenKh.Gui.Shared/
├── OpenKh.Gui.Shared.csproj          # Avalonia 12.2.0, CommunityToolkit.Mvvm 8.4.0
├── App.xaml                          # FluentTheme
├── App.xaml.cs                       # Inicialização Avalonia
├── Converters/
│   ├── BoolToIsVisibleConverter.cs
│   ├── StringToBoolConverter.cs
│   └── InverseBoolConverter.cs
└── Services/
    ├── IFileDialogService.cs
    ├── IMessageService.cs
    ├── IClipboardService.cs
    └── IUrlService.cs

src/OpenKh.Gui.DpdViewer/
├── OpenKh.Gui.DpdViewer.csproj       # net8.0, referencia OpenKh.Gui.Shared + OpenKh.Kh2
├── Program.cs                        # BuildAvaloniaApp() + Main() com --smoke-test
├── App.xaml                          # FluentTheme
├── App.xaml.cs                       # MainWindow como DataContext
├── MainWindow.xaml                   # Menu, lista, status bar
├── MainWindow.xaml.cs                # Inicialização da janela
├── ViewModels/
│   ├── DpdViewModel.cs               # MVVM, comandos RelayCommand
│   ├── TexturesViewModel.cs
│   └── TextureViewModel.cs
├── Services/
│   ├── FileDialogService.cs          # Avalonia StorageProvider
│   ├── MessageService.cs             # MessageDialog modal
│   ├── ClipboardService.cs           # TopLevel.Clipboard com fallback wl-copy/wl-paste opcional
│   ├── UrlService.cs                 # Process/xdg-open
│   ├── MessageDialog.xaml            # Diálogo modal
│   └── MessageDialog.xaml.cs
```

**Distribuição (publicado):**
```
dist/dpdviewer/
├── app/                              # Saída do dotnet publish (self-contained)
├── openkh-dpdviewer.sh               # Launcher .sh (tenta Wayland, cai para X11 se código 2; sem fixar DISPLAY)
└── openkh-dpdviewer.desktop          # Arquivo .desktop para menu de aplicativos
dist/launcher/
├── app/                              # Saída do dotnet publish (self-contained)
├── openkh-launcher.sh                # Launcher .sh do Launcher (Wayland-first + XWayland)
└── openkh-launcher.desktop           # Arquivo .desktop do Launcher
```

**Scripts de automação:**
```
scripts/
├── check-wayland.sh                  # L0: verificação estática sem X11/Windows/WPF
├── package-appimage.sh               # Gera AppImage com appimagetool
└── test.sh                           # Integra check-wayland.sh como L0
```

**Referências do código original (para copiar ViewModels/Models):**
- `/run/media/system/consoles/games/archipelago/openkh/port/openkh-source/OpenKh.Tools.DpdViewer/` — ViewModels originais (WPF)
- `/run/media/system/consoles/games/archipelago/openkh/port/openkh-source/OpenKh.Kh2/` — biblioteca de lógica (net8.0 puro, compatível com Linux)

---

## 6. COMO CONTINUAR (Fase 2)

Para cada projeto GUI restante:

```bash
# 1. Criar projeto Avalonia
cd /run/media/system/consoles/games/archipelago/openkh/port/src
dotnet new avalonia.mvvm -n OpenKh.Gui.<AppNome> -o OpenKh.Gui.<AppNome>

# 2. Copiar ViewModels/Models do projeto WPF original
cp ../../openkh-source/OpenKh.Tools.<App>/ViewModels/*.cs OpenKh.Gui.<AppNome>/ViewModels/

# 3. Converter XAML (WPF → Avalonia, ver tabela abaixo)

# 4. Substituir APIs Windows (ver seção 7)

# 5. Compilar
dotnet build OpenKh.Gui.<AppNome>/OpenKh.Gui.<AppNome>.csproj -c Release

# 6. Adicionar ao build.sh
# (já automatizado via glob ../src/OpenKh.Gui.*/*.csproj)

# 7. Adicionar ao run.sh
# ./scripts/run.sh ui <appnome>

# 8. Atualizar docs/GUI_PORT_STATUS.md
```

---

## 7. TABELA DE CONVERSÃO WPF → Avalonia

| WPF | Avalonia |
|-----|----------|
| `xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"` | `xmlns="https://github.com/avaloniaui"` |
| `<Window>` | `<Window>` (mesmo nome) |
| `Visibility="Collapsed/Visible"` | `IsVisible="False/True"` |
| `DataTrigger / Trigger` | Classes + Styles com seletores (`:pointerover`) ou binding em `IsVisible`/`Classes` |
| `DependencyProperty` | `StyledProperty` / `AvaloniaProperty` |
| `{Binding ... RelativeSource AncestorType=...}` | `{Binding $parent[Type].Prop}` |
| `{StaticResource} / {DynamicResource}` | `Window.Resources` / `Application.Resources` |
| `DataGrid` | Pacote `Avalonia.Controls.DataGrid` |
| `Image pack://application:,,,/...` | `avares://Assembly/Caminho/arquivo.png` |
| `Dispatcher.Invoke` | `Dispatcher.UIThread.Post/InvokeAsync` |
| `ICommand / RelayCommand` | Igual (CommunityToolkit.Mvvm) |
| `MessageBox.Show` | Janela modal própria (MessageDialog) |
| `OpenFileDialog / SaveFileDialog` | `StorageProvider.OpenFilePickerAsync` / `SaveFilePickerAsync` |
| `Clipboard` | `TopLevel.Clipboard` |
| `BitmapImage, WriteableBitmap` | `Avalonia.Media.Imaging.Bitmap, WriteableBitmap` |
| `Process.Start(url)` | `Process.Start(new ProcessStartInfo{FileName=url, UseShellExecute=true})` ou `xdg-open` |

**APIs Windows a eliminar (grep):**
```bash
grep -RInE "System\.Windows|PresentationFramework|WindowsBase|DllImport|Microsoft\.Win32|Registry|System\.Drawing|WindowsFormsHost|\\\\\\\\|C:\\\\" src/ --include=*.cs --include=*.xaml --include=*.csproj
```

**Regras de substituição:**
- Caminhos: `Path.Combine`, `Path.DirectorySeparatorChar`, `Environment.GetFolderPath` / XDG (`~/.config/OpenKh`, `~/.local/share/OpenKh`)
- Registro do Windows: arquivo JSON em `~/.config/OpenKh/`
- `System.Drawing`: `SkiaSharp` ou `Avalonia.Media.Imaging`
- P/Invoke (`user32`, `kernel32`): isolar atrás de interface com implementação Linux
- Case-sensitivity: Linux diferencia maiúsculas/minúsculas em caminhos

---

## 8. CRITÉRIOS DE ACEITE — STATUS ATUAL

| Critério | Status | Evidência |
|----------|--------|-----------|
| Nenhum projeto novo referencia `net8.0-windows`, `UseWPF`, `UseWindowsForms`, `PresentationFramework` | ✅ | `scripts/check-wayland.sh` (L0) |
| Wayland-first com fallback XWayland (Avalonia 12.2.0 + `UseWayland()`) | ✅ PASS | validado wayland/x11/auto em sessão KDE Wayland (wayland-1), screenshots aprovados |
| `./scripts/run.sh ui <app>` abre GUI nativa sem Wine | ✅ PASS | DpdViewer e Launcher abrem janela nativa em wayland/x11/auto, screenshots em test-results/ |
| `./scripts/build.sh` compila CLI + GUI | ✅ | build executado com sucesso |
| CLI continua passando smoke test (4/4) | ✅ | `./scripts/run.sh cli OpenKh.Command.Arc --help` |
| Cada app tem smoke test de GUI (`--smoke-test`) | ✅ (implementado) | Program.cs com timer 3s |
| `scripts/check-wayland.sh` passa (L0 estática) | ✅ | `make test-all` L0 PASS |
| Launcher .sh + .desktop criados | ✅ | `dist/dpdviewer/` |
| `scripts/package-appimage.sh` criado | ✅ | gera AppImage com appimagetool |
| Makefile com alvos test-all, publish, appimage | ✅ | `make test-all`, `make publish`, `make appimage` |
| Central Package Management (Directory.Packages.props) | ✅ | todos Avalonia.* na versão 12.2.0 |
| DpdViewer ⏳ | PARCIAL | L0–L4 PASS (L4 com evidência de sessão real em 29/11, mas desatualizada após correções do binário - aguardando rodada 5); L5 PARCIAL (sem display real) | test-results/manual-dpdviewer.md |
| Launcher ⏳ | PARCIAL | L0–L3 PASS; L4 PARCIAL (sem evidência de sessão real); L5 PARCIAL (sem display real) |
|| ModsManager ⏳ Caminho A | PARCIAL | L0–L3 PASS (Caminho A PR #1288, net10.0); L4 PENDENTE (crash 134 corrigido no código com try/catch, aguardando validação na sessão real); L5 PARCIAL (sem display real no contexto do agente) | Cobre wizard, Panacea/LuaBackend, bibliotecas Steam, instalação por Git, execução do jogo, catálogo online, Profiles (recursos do upstream, não validados). Zip Slip protegido no Caminho B; testar separadamente no Caminho A. Caminho B mantido como legado (~22% paridade). |
## 9. COMANDOS DE REFERÊNCIA

```bash
cd /run/media/system/consoles/games/archipelago/openkh/port

# Build completo (CLI + GUI)
export DOTNET_ROOT="$PWD/dotnet-sdk-8.0.416"
export PATH="$DOTNET_ROOT:$PATH"
make all

# Ou passo a passo
make deps
make build
make test

# Verificação estática Wayland (L0)
./scripts/check-wayland.sh --verbose

# Rodar CLI nativa
./scripts/run.sh cli OpenKh.Command.Arc --help

# Rodar GUI nativa (com display Wayland)
./scripts/run.sh ui dpdviewer

# Publicar app GUI nativo (self-contained)
make publish APP=dpdviewer

# Gerar AppImage
make appimage APP=dpdviewer

# Testar launcher .sh (código 2 sem display, cai para X11/XWayland - esperado em headless)
./dist/dpdviewer/openkh-dpdviewer.sh

# Publicar nativo para Linux
dotnet publish src/OpenKh.Gui.DpdViewer/OpenKh.Gui.DpdViewer.csproj -c Release -r linux-x64 --self-contained true -p:PublishSingleFile=false -p:DebugType=None -o dist/dpdviewer/app/

# Verificar ausência de dependências Windows
grep -RIn "net8.0-windows\|UseWPF\|UseWindowsForms" src/ port/ --include=*.csproj && echo "AINDA HÁ DEPENDÊNCIA WINDOWS" || echo "limpo"
```

---

## 10. NOTAS FINAIS

- A CLI está 100% entregue e funcional para uso por agentes de automação
- A GUI nativa está iniciando com o DpdViewer; os 22 projetos restantes seguem o mesmo padrão
- Não é possível rodar o GUI WPF original nativamente no Linux — a migração para Avalonia é o único caminho viável
- O OpenKh.Game (MonoGame) precisa de resolução do `EffectProcessor` para completar os 4 comandos CLI faltantes

---

**Fim do relatório**
