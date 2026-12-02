using CommunityToolkit.Mvvm.ComponentModel;
using CommunityToolkit.Mvvm.Input;
using OpenKh.Gui.Launcher.Services;
using OpenKh.Gui.Shared.Services;
using System.Collections.ObjectModel;
using System.IO;
using System.Linq;
using System.Threading.Tasks;

namespace OpenKh.Gui.Launcher.ViewModels;

public sealed partial class LauncherViewModel : ObservableObject
{
    private readonly IManifestService _manifestService;
    private readonly IProcessService _processService;
    private readonly IClipboardService _clipboardService;
    private readonly IUrlService _urlService;

    [ObservableProperty]
    private ObservableCollection<AppEntryViewModel> _apps = new();

    [ObservableProperty]
    private string _statusText = "Carregando apps...";

    [ObservableProperty]
    private string _searchText = string.Empty;

    [ObservableProperty]
    private AppEntryViewModel? _selectedApp;

    [ObservableProperty]
    private AppEntryViewModel? _featuredApp;

    [ObservableProperty]
    private string _toolCount = "0 ferramenta(s)";

    [ObservableProperty]
    private string _selectedCliCommand = string.Empty;

    [ObservableProperty]
    private bool _updatesAvailable;

    public LauncherViewModel(
        IManifestService manifestService,
        IProcessService processService,
        IClipboardService clipboardService,
        IUrlService urlService)
    {
        _manifestService = manifestService;
        _processService = processService;
        _clipboardService = clipboardService;
        _urlService = urlService;

        OpenAppCommand = new RelayCommand<AppEntryViewModel>(OpenApp);
        CopyCliCommandCommand = new RelayCommand<string>(CopyCliCommand);
        OpenDocumentationCommand = new RelayCommand(async () => await _urlService.OpenUrlAsync("https://openkh.dev/"));
        RefreshCommand = new RelayCommand(LoadApps);
        ShowToolsCommand = new RelayCommand(LoadApps); // mesmo painel por enquanto
        ShowHomeCommand = new RelayCommand(LoadApps);
        OpenAppsFolderCommand = new RelayCommand(() => _urlService.OpenUrlAsync(Path.Combine(Directory.GetCurrentDirectory(), "dist")));
        ExitCommand = new RelayCommand(() =>
        {
            if (Avalonia.Application.Current?.ApplicationLifetime is Avalonia.Controls.ApplicationLifetimes.IClassicDesktopStyleApplicationLifetime desktop)
                desktop.MainWindow?.Close();
        });

        LoadApps();
    }

    public IRelayCommand<AppEntryViewModel> OpenAppCommand { get; }
    public IRelayCommand<string> CopyCliCommandCommand { get; }
    public IRelayCommand OpenDocumentationCommand { get; }
    public IRelayCommand RefreshCommand { get; }
    public IRelayCommand ShowToolsCommand { get; }
    public IRelayCommand ShowHomeCommand { get; }
    public IRelayCommand OpenAppsFolderCommand { get; }
    public IRelayCommand ExitCommand { get; }

    private async void LoadApps()
    {
        try
        {
            var apps = await _manifestService.LoadAsync();
            Apps.Clear();
            foreach (var app in apps)
                Apps.Add(new AppEntryViewModel(
                    app.Id, app.Name, app.Description, app.Launcher,
                    app.Status.Equals("ready", StringComparison.OrdinalIgnoreCase),
                    app.Featured));

            // Destaca o ModsManager se existir
            var modManager = Apps.FirstOrDefault(a => a.Id.Equals("modmanager", StringComparison.OrdinalIgnoreCase)
                                                   || a.Name.Contains("Mod", StringComparison.OrdinalIgnoreCase));
            FeaturedApp = modManager ?? Apps.FirstOrDefault(a => a.IsReady);

            ToolCount = $"{Apps.Count} ferramenta(s)";
            StatusText = $"{Apps.Count} app(s) disponível(is)";
        }
        catch
        {
            StatusText = "Não foi possível carregar a lista de apps";
        }
    }

    private void OpenApp(AppEntryViewModel? app)
    {
        if (app is null || !app.IsReady)
            return;

        StatusText = $"Abrindo {app.Name}...";
        _ = _processService.OpenAppAsync(app.LauncherPath, app.DisplayName);
    }

    private void CopyCliCommand(string? command)
    {
        if (string.IsNullOrWhiteSpace(command))
            return;
        _clipboardService.SetTextAsync(command);
        StatusText = "Comando copiado para a área de transferência";
    }
}
