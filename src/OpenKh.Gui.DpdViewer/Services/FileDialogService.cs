using Avalonia;
using Avalonia.Controls;
using Avalonia.Platform.Storage;
using OpenKh.Gui.Shared.Services;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace OpenKh.Gui.DpdViewer.Services;

public sealed class FileDialogService : IFileDialogService
{
    public async Task<string?> OpenFileAsync(string[] filters, string? initialDirectory = null)
    {
        var topLevel = GetTopLevel();
        if (topLevel == null)
            return null;

        var fileTypeFilter = new FilePickerFileType("Arquivos")
        {
            Patterns = filters.Length > 0 ? filters : new[] { "*" }
        };

        var result = await topLevel.StorageProvider.OpenFilePickerAsync(new FilePickerOpenOptions
        {
            Title = "Abrir arquivo",
            FileTypeFilter = new[] { fileTypeFilter },
            AllowMultiple = false
        });

        return result.Count > 0 ? result[0].Path.LocalPath : null;
    }

    public async Task<string[]> OpenFilesAsync(string[] filters, string? initialDirectory = null)
    {
        var topLevel = GetTopLevel();
        if (topLevel == null)
            return Array.Empty<string>();

        var fileTypeFilter = new FilePickerFileType("Arquivos")
        {
            Patterns = filters.Length > 0 ? filters : new[] { "*" }
        };

        var result = await topLevel.StorageProvider.OpenFilePickerAsync(new FilePickerOpenOptions
        {
            Title = "Abrir arquivos",
            FileTypeFilter = new[] { fileTypeFilter },
            AllowMultiple = true
        });

        var paths = new List<string>();
        foreach (var file in result)
            paths.Add(file.Path.LocalPath);
        return paths.ToArray();
    }

    public async Task<string?> SaveFileAsync(string[] filters, string? initialDirectory = null, string? fileName = null)
    {
        var topLevel = GetTopLevel();
        if (topLevel == null)
            return null;

        var fileTypeFilter = new FilePickerFileType("Arquivos")
        {
            Patterns = filters.Length > 0 ? filters : new[] { "*" }
        };

        var result = await topLevel.StorageProvider.SaveFilePickerAsync(new FilePickerSaveOptions
        {
            Title = "Salvar arquivo",
            FileTypeChoices = new[] { fileTypeFilter },
            SuggestedFileName = fileName
        });

        return result?.Path.LocalPath;
    }

    public async Task<string?> OpenFolderAsync(string? initialDirectory = null)
    {
        var topLevel = GetTopLevel();
        if (topLevel == null)
            return null;

        var result = await topLevel.StorageProvider.OpenFolderPickerAsync(new FolderPickerOpenOptions
        {
            Title = "Abrir pasta"
        });

        return result.Count > 0 ? result[0].Path.LocalPath : null;
    }

    private static TopLevel? GetTopLevel()
    {
        if (Avalonia.Application.Current?.ApplicationLifetime is Avalonia.Controls.ApplicationLifetimes.IClassicDesktopStyleApplicationLifetime desktop)
            return TopLevel.GetTopLevel(desktop.MainWindow);
        return null;
    }
}
