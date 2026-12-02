using Avalonia;
using OpenKh.Gui.Shared.Services;
using System.Diagnostics;
using System.Threading.Tasks;

namespace OpenKh.Gui.DpdViewer.Services;

public sealed class UrlService : IUrlService
{
    public async Task OpenUrlAsync(string url)
    {
        try
        {
            Process.Start(new ProcessStartInfo
            {
                FileName = url,
                UseShellExecute = true
            });
        }
        catch
        {
            // Fallback para xdg-open no Linux
            Process.Start("xdg-open", url);
        }
        await Task.CompletedTask;
    }

    public async Task OpenFolderAsync(string path)
    {
        try
        {
            Process.Start(new ProcessStartInfo
            {
                FileName = path,
                UseShellExecute = true
            });
        }
        catch
        {
            Process.Start("xdg-open", path);
        }
        await Task.CompletedTask;
    }
}
