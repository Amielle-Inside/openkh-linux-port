using CommunityToolkit.Mvvm.ComponentModel;
using CommunityToolkit.Mvvm.Input;
using OpenKh.Kh2;
using OpenKh.Gui.DpdViewer.Services;
using OpenKh.Gui.Shared.Services;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;

namespace OpenKh.Gui.DpdViewer.ViewModels;

public sealed partial class DpdViewModel : ObservableObject
{
    private readonly IFileDialogService _fileDialog;
    private readonly IMessageService _message;

    public DpdViewModel() : this(new FileDialogService(), new MessageService())
    {
    }

    public DpdViewModel(IFileDialogService fileDialog, IMessageService message)
    {
        _fileDialog = fileDialog;
        _message = message;

        OpenCommand = new RelayCommand(async () => await OnOpenAsync());
        SaveCommand = new RelayCommand(() => OnSave(), () => !string.IsNullOrEmpty(FileName));
        SaveAsCommand = new RelayCommand(async () => await OnSaveAsAsync());
        ExitCommand = new RelayCommand(() =>
        {
            if (Avalonia.Application.Current?.ApplicationLifetime is Avalonia.Controls.ApplicationLifetimes.IClassicDesktopStyleApplicationLifetime desktop)
                desktop.MainWindow?.Close();
        });
        AboutCommand = new RelayCommand(() => _message.ShowInfoAsync("Sobre", "DPD Viewer - OpenKH (Linux Native)\nVersão 25.02.10.0"));

        Textures = new TexturesViewModel();
    }

    private async Task OnOpenAsync()
    {
        var filters = new[] { "DPD effect (*.dpd)|*.dpd" };
        var fileName = await _fileDialog.OpenFileAsync(filters);
        if (string.IsNullOrEmpty(fileName))
            return;

        try
        {
            using var stream = File.OpenRead(fileName);
            FileName = fileName;
            Dpd = new Dpd(stream);

            Textures.Clear();
            if (Dpd?.TexturesList != null)
            {
                int i = 0;
                foreach (var texture in Dpd.TexturesList)
                {
                    Textures.Items.Add(new TextureViewModel { Name = $"Texture {i++}" });
                }
            }
        }
        catch (Exception ex)
        {
            await _message.ShowErrorAsync("Erro ao abrir", ex.Message);
        }
    }

    private void OnSave()
    {
        if (string.IsNullOrEmpty(FileName))
        {
            OnSaveAsAsync().Wait();
            return;
        }

        try
        {
            using var stream = File.Open(FileName, FileMode.Create);
            throw new NotImplementedException("Salvar DPD ainda não implementado.");
        }
        catch (Exception ex)
        {
            _message.ShowErrorAsync("Erro ao salvar", ex.Message).Wait();
        }
    }

    private async Task OnSaveAsAsync()
    {
        var filters = new[] { "DPD effect (*.dpd)|*.dpd" };
        var fileName = await _fileDialog.SaveFileAsync(filters, fileName: FileName);
        if (string.IsNullOrEmpty(fileName))
            return;

        try
        {
            using var stream = File.Open(fileName, FileMode.Create);
            throw new NotImplementedException("Salvar DPD ainda não implementado.");
        }
        catch (Exception ex)
        {
            await _message.ShowErrorAsync("Erro ao salvar", ex.Message);
        }
    }

    [ObservableProperty]
    private string? _fileName;

    [ObservableProperty]
    private Dpd? _dpd;

    [ObservableProperty]
    private TexturesViewModel _textures = null!;

    public IRelayCommand OpenCommand { get; }
    public IRelayCommand SaveCommand { get; }
    public IRelayCommand SaveAsCommand { get; }
    public IRelayCommand ExitCommand { get; }
    public IRelayCommand AboutCommand { get; }
}
