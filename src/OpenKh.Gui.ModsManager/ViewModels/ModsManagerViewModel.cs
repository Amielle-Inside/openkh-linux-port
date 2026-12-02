using CommunityToolkit.Mvvm.ComponentModel;
using CommunityToolkit.Mvvm.Input;
using OpenKh.Gui.ModsManager.Services;
using OpenKh.Gui.Shared.Services;
using System.Collections.ObjectModel;
using System.IO;
using System.Threading.Tasks;

namespace OpenKh.Gui.ModsManager.ViewModels;

public sealed partial class ModsManagerViewModel : ObservableObject
{
    private readonly IModService _modService;
    private readonly IClipboardService _clipboardService;
    private readonly IUrlService _urlService;

    [ObservableProperty]
    private ObservableCollection<ModViewModel> _mods = new();

    [ObservableProperty]
    private ModViewModel? _selectedMod;

    [ObservableProperty]
    private string _statusText = "Pronto";

    public ModsManagerViewModel(
        IModService modService,
        IClipboardService clipboardService,
        IUrlService urlService)
    {
        _modService = modService;
        _clipboardService = clipboardService;
        _urlService = urlService;

        ToggleModCommand = new RelayCommand<ModViewModel>(ToggleMod);
        RemoveModCommand = new RelayCommand<ModViewModel>(RemoveMod);
        InstallModCommand = new RelayCommand(async () => await InstallModAsync());
        ExitCommand = new RelayCommand(() =>
        {
            if (Avalonia.Application.Current?.ApplicationLifetime is Avalonia.Controls.ApplicationLifetimes.IClassicDesktopStyleApplicationLifetime desktop)
                desktop.MainWindow?.Close();
        });

        LoadMods();
    }

    public IRelayCommand<ModViewModel> ToggleModCommand { get; }
    public IRelayCommand<ModViewModel> RemoveModCommand { get; }
    public IRelayCommand InstallModCommand { get; }
    public IRelayCommand ExitCommand { get; }

    private void LoadMods()
    {
        var mods = _modService.LoadMods();
        Mods.Clear();
        foreach (var mod in mods)
            Mods.Add(mod);
        StatusText = $"{Mods.Count} mod(s) carregado(s)";
    }

    private void ToggleMod(ModViewModel? mod)
    {
        if (mod is null) return;
        mod.IsEnabled = !mod.IsEnabled;
        _modService.SaveMods([.. Mods]);
        StatusText = $"{(mod.IsEnabled ? "Ativado" : "Desativado")}: {mod.Name}";
    }

    private void RemoveMod(ModViewModel? mod)
    {
        if (mod is null) return;
        Mods.Remove(mod);
        _modService.SaveMods([.. Mods]);
        StatusText = $"Removido: {mod.Name}";
    }

    private async Task InstallModAsync()
    {
        // MVP: simula instalação de um mod de teste
        var testMod = new ModViewModel("Mod de Teste", "Mod instalado via ZIP de teste", Path.Combine(Path.GetTempPath(), "testmod.zip"), true);
        Mods.Add(testMod);
        _modService.SaveMods([.. Mods]);
        StatusText = "Mod de teste instalado (pasta temporária)";
    }
}
