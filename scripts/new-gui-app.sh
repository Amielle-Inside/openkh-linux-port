#!/usr/bin/env bash
##############################################################################
# OpenKH Linux Native Port - Template para novo app GUI (Avalonia)
# -----------------------------------------------------
# Gera o esqueleto de um novo projeto Avalonia a partir de um projeto WPF
# original, seguindo o padrão estabelecido pelo OpenKh.Gui.DpdViewer.
#
# Uso: ./scripts/new-gui-app.sh <NomeDoApp> <CaminhoProjetoWpfOriginal>
# Exemplo: ./scripts/new-gui-app.sh BbsEventTableEditor ../openkh-source/OpenKh.Tools.BbsEventTableEditor
#
# O que cria:
#   src/OpenKh.Gui.<Nome>/OpenKh.Gui.<Nome>.csproj
#   src/OpenKh.Gui.<Nome>/Program.cs          (backend Wayland-first + --smoke-test)
#   src/OpenKh.Gui.<Nome>/App.xaml
#   src/OpenKh.Gui.<Nome>/App.xaml.cs
#   src/OpenKh.Gui.<Nome>/MainWindow.xaml
#   src/OpenKh.Gui.<Nome>/MainWindow.xaml.cs
#   src/OpenKh.Gui.<Nome>/ViewModels/
#   src/OpenKh.Gui.<Nome>/Services/
#
# E atualiza:
#   docs/GUI_PORT_STATUS.md  (adiciona linha do app)
#   scripts/run.sh           (adiciona case ui <app>)
##############################################################################

set -euo pipefail

APP_NAME="${1:-}"
WPF_PROJECT="${2:-}"

if [[ -z "$APP_NAME" ]] || [[ -z "$WPF_PROJECT" ]]; then
  echo "Uso: $0 <NomeDoApp> <CaminhoProjetoWpfOriginal>"
  echo "Exemplo: $0 BbsEventTableEditor ../openkh-source/OpenKh.Tools.BbsEventTableEditor"
  exit 1
fi

PORT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SRC_DIR="$PORT_DIR/src"
APP_DIR="$SRC_DIR/OpenKh.Gui.$APP_NAME"
GUI_PROJECT="OpenKh.Gui.$APP_NAME"
GUI_CSProj="$APP_DIR/$GUI_PROJECT.csproj"

if [[ -d "$APP_DIR" ]]; then
  echo "ERRO: $APP_DIR já existe."
  exit 1
fi

# Caminho para o projeto WPF original (relativo ao openkh-source)
WPF_DIR="$PORT_DIR/openkh-source/$WPF_PROJECT"
if [[ ! -d "$WPF_DIR" ]]; then
  # Talvez o caminho já seja absoluto ou relativo ao port/
  if [[ ! -f "$WPF_DIR/*.csproj" ]]; then
    echo "ERRO: Projeto WPF não encontrado em $WPF_DIR"
    exit 1
  fi
fi

echo "=== Criando esqueleto para $APP_NAME ==="
echo "Diretório: $APP_DIR"
echo "Projeto WPF referência: $WPF_DIR"

mkdir -p "$APP_DIR/ViewModels"
mkdir -p "$APP_DIR/Services"
mkdir -p "$APP_DIR/Assets"
mkdir -p "$APP_DIR/Views"

# 1. csproj (Central Package Management, sem versões)
cat > "$GUI_CSProj" <<CSProj
<Project Sdk="Microsoft.NET.Sdk">

  <PropertyGroup>
    <OutputType>WinExe</OutputType>
    <TargetFramework>net8.0</TargetFramework>
    <Nullable>enable</Nullable>
    <ImplicitUsings>enable</ImplicitUsings>
    <RootNamespace>OpenKh.Gui.$APP_NAME</RootNamespace>
    <AssemblyName>OpenKh.Gui.$APP_NAME</AssemblyName>
    <AssemblyTitle>$APP_NAME</AssemblyTitle>
    <Product>$APP_NAME - OpenKH (Linux Native)</Product>
    <AssemblyVersion>25.02.10.0</AssemblyVersion>
    <FileVersion>25.02.10.0</FileVersion>
    <Version>25.02.10.0-local</Version>
    <InformationalVersion>25.02.10.0-local</InformationalVersion>
  </PropertyGroup>

  <ItemGroup>
    <PackageReference Include="Avalonia" />
    <PackageReference Include="Avalonia.Desktop" />
    <PackageReference Include="Avalonia.Wayland" />
    <PackageReference Include="Avalonia.Themes.Fluent" />
    <PackageReference Include="CommunityToolkit.Mvvm" />
  </ItemGroup>

  <ItemGroup>
    <ProjectReference Include="../OpenKh.Gui.Shared/OpenKh.Gui.Shared.csproj" />
  </ItemGroup>

  <ItemGroup>
    <AvaloniaResource Include="Assets\**" />
    <AvaloniaResource Include="Views\**" />
  </ItemGroup>

</Project>
CSProj

# 2. Program.cs (Wayland-first com fallback XWayland, --smoke-test, --backend, watchdog de inicialização)
cat > "$APP_DIR/Program.cs" <<CS
using System;
using System.Threading;
using Avalonia;
using Avalonia.Controls.ApplicationLifetimes;
using Avalonia.Threading;
using OpenKh.Gui.Shared.Services;

namespace OpenKh.Gui.$APP_NAME;

internal static class Program
{
    public static AppBuilder BuildAvaloniaApp(string backend)
    {
        switch (backend)
        {
            case "wayland":
                if (string.IsNullOrEmpty(Environment.GetEnvironmentVariable("WAYLAND_DISPLAY")))
                {
                    Console.Error.WriteLine("OpenKH GUI requer WAYLAND_DISPLAY definido para backend=wayland.");
                    Environment.Exit(2);
                }
                return AppBuilder.Configure<App>()
                    .UseWayland()
                    .LogToTrace();

            case "x11":
                return AppBuilder.Configure<App>()
                    .UseX11()
                    .LogToTrace();

            case "auto":
            default:
                if (!string.IsNullOrEmpty(Environment.GetEnvironmentVariable("WAYLAND_DISPLAY")))
                {
                    Console.WriteLine("Backend: wayland");
                    return AppBuilder.Configure<App>()
                        .UseWayland()
                        .LogToTrace();
                }
                Console.WriteLine("Backend: x11 (XWayland)");
                return AppBuilder.Configure<App>()
                    .UseX11()
                    .LogToTrace();
        }
    }

    public static int Main(string[] args)
    {
        string backend = "auto";
        bool smokeTest = false;

        for (int i = 0; i < args.Length; i++)
        {
            if (args[i] == "--smoke-test")
                smokeTest = true;
            else if (args[i] == "--backend" && i + 1 < args.Length)
                backend = args[++i];
            else if (args[i].StartsWith("--backend="))
                backend = args[i][10..];
        }

        CrashHandler.Register("$APP_NAME", backend);
        StartupWatchdog.Start("$APP_NAME", backend);

        try
        {
            var app = BuildAvaloniaApp(backend).StartWithClassicDesktopLifetime(args, lifetime =>
            {
                if (smokeTest)
                {
                    StartupWatchdog.MainWindowShown();

                    var timer = new Timer(_ =>
                    {
                        Dispatcher.UIThread.Post(() =>
                        {
                            lifetime.MainWindow?.Close();
                            Environment.Exit(0);
                        });
                    }, null, TimeSpan.FromSeconds(3), Timeout.InfiniteTimeSpan);
                }
                else
                {
                    StartupWatchdog.MainWindowShown();
                }
            });

            StartupWatchdog.Dispose();
        }
        catch (Exception ex)
        {
            StartupWatchdog.Dispose();
            Console.Error.WriteLine($"Backend {backend} falhou: {ex.Message}");
            return 2;
        }

        return 0;
    }
}
CS

# 3. App.xaml
cat > "$APP_DIR/App.xaml" <<XAML
<Application xmlns="https://github.com/avaloniaui"
             xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
             x:Class="OpenKh.Gui.$APP_NAME.App">

  <Application.Styles>
    <FluentTheme />
  </Application.Styles>

</Application>
XAML

# 4. App.xaml.cs
cat > "$APP_DIR/App.xaml.cs" <<CS
using Avalonia;
using Avalonia.Controls.ApplicationLifetimes;
using Avalonia.Markup.Xaml;

namespace OpenKh.Gui.$APP_NAME;

public sealed partial class App : Application
{
    public override void Initialize()
    {
        AvaloniaXamlLoader.Load(this);
    }

    public override void OnFrameworkInitializationCompleted()
    {
        if (ApplicationLifetime is IClassicDesktopStyleApplicationLifetime desktop)
        {
            desktop.MainWindow = new MainWindow
            {
                DataContext = new ViewModels.<AppNome>ViewModel()
            };
        }

        base.OnFrameworkInitializationCompleted();
    }
}
CS

# 5. MainWindow.xaml
cat > "$APP_DIR/MainWindow.xaml" <<XAML
<Window xmlns="https://github.com/avaloniaui"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        xmlns:d="http://schemas.microsoft.com/expression/blend/2008"
        xmlns:mc="http://schemas.openxmlformats.org/markup-compatibility/2006"
        mc:Ignorable="d" d:DesignWidth="800" d:DesignHeight="600"
        x:Class="OpenKh.Gui.$APP_NAME.MainWindow"
        Title="$APP_NAME - OpenKH (Linux Native)"
        MinWidth="600" MinHeight="400">

  <Grid>
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto" />
      <RowDefinition Height="*" />
      <RowDefinition Height="Auto" />
    </Grid.RowDefinitions>

    <Menu Grid.Row="0">
      <MenuItem Header="_Arquivo">
        <MenuItem Header="_Sair" Command="{Binding ExitCommand}" />
      </MenuItem>
      <MenuItem Header="_Ajuda">
        <MenuItem Header="_Sobre" Command="{Binding AboutCommand}" />
      </MenuItem>
    </Menu>

    <Border Grid.Row="1" Classes="card" Margin="10">
      <TextBlock Classes="title" Text="$APP_NAME" HorizontalAlignment="Center" VerticalAlignment="Center" />
    </Border>

    <StatusBar Grid.Row="2">
      <StatusBarItem>
        <TextBlock Text="Pronto" />
      </StatusBarItem>
    </StatusBar>
  </Grid>

</Window>
XAML

# 6. MainWindow.xaml.cs
cat > "$APP_DIR/MainWindow.xaml.cs" <<CS
using Avalonia;
using Avalonia.Controls;
using Avalonia.Markup.Xaml;

namespace OpenKh.Gui.$APP_NAME;

public sealed partial class MainWindow : Window
{
    public MainWindow()
    {
        InitializeComponent();
#if DEBUG
        this.AttachDevTools();
#endif
    }

    private void InitializeComponent()
    {
        AvaloniaXamlLoader.Load(this);
    }
}
CS

# 7. ViewModel vazio (placeholder)
cat > "$APP_DIR/ViewModels/MainViewModel.cs" <<CS
using CommunityToolkit.Mvvm.ComponentModel;
using CommunityToolkit.Mvvm.Input;

namespace OpenKh.Gui.$APP_NAME.ViewModels;

public sealed partial class MainViewModel : ObservableObject
{
    [ObservableProperty]
    private string _title = "$APP_NAME";

    public IRelayCommand ExitCommand { get; }
    public IRelayCommand AboutCommand { get; }

    public MainViewModel()
    {
        ExitCommand = new RelayCommand(() =>
        {
            if (Avalonia.Application.Current?.ApplicationLifetime is Avalonia.Controls.ApplicationLifetimes.IClassicDesktopStyleApplicationLifetime desktop)
                desktop.MainWindow?.Close();
        });

        AboutCommand = new RelayCommand(() =>
        {
            // Placeholder - será implementado com IMessageService
        });
    }
}
CS

# 8. Services vazio (placeholder - serviços reais serão implementados por app)
cat > "$APP_DIR/Services/AppServices.cs" <<CS
using OpenKh.Gui.Shared.Services;

namespace OpenKh.Gui.$APP_NAME.Services;

/// <summary>
/// Serviços específicos do app $APP_NAME.
/// Implementar IFileDialogService, IMessageService, etc. conforme necessário.
/// </summary>
public sealed class AppServices
{
    public static IFileDialogService FileDialog { get; } = new SharedFileDialogService();
    public static IMessageService Message { get; } = new SharedMessageService();
    public static IClipboardService Clipboard { get; } = new SharedClipboardService();
    public static IUrlService Url { get; } = new SharedUrlService();
}

// Implementações delegando para o Shared (serão sobrescritas por app quando necessário)
internal class SharedFileDialogService : IFileDialogService
{
    public Task<string?> OpenFileAsync(string[] filters, string? initialDirectory = null) => Task.FromResult<string?>(null);
    public Task<string[]> OpenFilesAsync(string[] filters, string? initialDirectory = null) => Task.FromResult(Array.Empty<string>());
    public Task<string?> SaveFileAsync(string[] filters, string? initialDirectory = null, string? fileName = null) => Task.FromResult<string?>(null);
    public Task<string?> OpenFolderAsync(string? initialDirectory = null) => Task.FromResult<string?>(null);
}
internal class SharedMessageService : IMessageService
{
    public Task ShowInfoAsync(string title, string message) => Task.CompletedTask;
    public Task ShowWarningAsync(string title, string message) => Task.CompletedTask;
    public Task ShowErrorAsync(string title, string message) => Task.CompletedTask;
    public Task<bool> AskYesNoAsync(string title, string message) => Task.FromResult(false);
}
internal class SharedClipboardService : IClipboardService
{
    public Task SetTextAsync(string text) => Task.CompletedTask;
    public Task<string?> GetTextAsync() => Task.FromResult<string?>(null);
}
internal class SharedUrlService : IUrlService
{
    public Task OpenUrlAsync(string url) => Task.CompletedTask;
    public Task OpenFolderAsync(string path) => Task.CompletedTask;
}
CS

# 9. Atualizar GUI_PORT_STATUS.md (adicionar linha do app)
STATUS_FILE="$PORT_DIR/docs/GUI_PORT_STATUS.md"
if [[ -f "$STATUS_FILE" ]]; then
  # Adicionar após a linha do cabeçalho da tabela (encontrar a linha com "----")
  # Inserir antes da linha "## Base compartilhada"
  sed -i "/^## Base compartilhada/i\\
| OpenKh.Tools.$APP_NAME | ~? | ? | ⬜️ pendente | Gerado por new-gui-app.sh, pendente de portagem |" "$STATUS_FILE"
  echo "Atualizado: $STATUS_FILE"
fi

# 10. Atualizar scripts/run.sh (adicionar case ui <app>)
RUN_SH="$PORT_DIR/scripts/run.sh"
if [[ -f "$RUN_SH" ]]; then
  # Adicionar case antes do *) 
  sed -i "/    \*)/i\\
    $APP_NAME)\\
      log \"Abrindo $APP_NAME nativo (Avalonia, sem Wine)...\"\\
      LAUNCHER=\"\$PORT_DIR/dist/$APP_NAME/openkh-$APP_NAME.sh\"\\
      if [[ -x \"\$LAUNCHER\" ]]; then\\
        \"\$LAUNCHER\" \"\${@:2}\"\\
      else\\
        log \"AVISO: Launcher .sh não encontrado. Executando via dotnet run...\"\\
        export DOTNET_ROOT=\"\$PORT_DIR/dotnet-sdk-8.0.416\"\\
        export PATH=\"\$PORT_DIR/dotnet-sdk-8.0.416:\$PATH\"\\
        dotnet run --project \"\$PORT_DIR/src/OpenKh.Gui.$APP_NAME/OpenKh.Gui.$APP_NAME.csproj\" --configuration Release \"\${@:2}\"\\
      fi\\
      ;;" "$RUN_SH"
  # Atualizar a lista de ferramentas disponíveis no *)
  sed -i "s/Ferramentas disponíveis: dpdviewer (GUI nativa)./Ferramentas disponíveis: dpdviewer, $APP_NAME (GUI nativas)./" "$RUN_SH"
  echo "Atualizado: $RUN_SH"
fi

echo ""
echo "=== Esqueleto criado com sucesso ==="
echo "Próximos passos:"
echo "1. Copiar ViewModels/Models de $WPF_DIR para $APP_DIR/ViewModels/"
echo "2. Converter XAML de $WPF_DIR/Views/ para $APP_DIR/Views/"
echo "3. Substituir APIs Windows (grep System.Windows, PresentationFramework, etc.)"
echo "4. Compilar: dotnet build $GUI_CSProj -c Release"
echo "5. Criar testes L3 e rodar make test-all"
echo "6. Atualizar GUI_PORT_STATUS.md com dificuldade e status reais"
echo "7. Commit: feat(gui): $APP_NAME nativo"
