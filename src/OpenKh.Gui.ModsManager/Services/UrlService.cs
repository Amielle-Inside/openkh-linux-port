using System;
using System.Diagnostics;
using System.Threading.Tasks;
using OpenKh.Gui.Shared.Services;

namespace OpenKh.Gui.ModsManager.Services;

internal sealed class UrlService : IUrlService
{
    public Task OpenUrlAsync(string url)
    {
        try
        {
            var psi = new ProcessStartInfo
            {
                FileName = "xdg-open",
                Arguments = url,
                UseShellExecute = false,
                RedirectStandardOutput = true,
                RedirectStandardError = true
            };
            _ = Process.Start(psi);
        }
        catch
        {
        }
        return Task.CompletedTask;
    }

    public Task OpenFolderAsync(string path)
    {
        try
        {
            var psi = new ProcessStartInfo
            {
                FileName = "xdg-open",
                Arguments = path,
                UseShellExecute = false,
                RedirectStandardOutput = true,
                RedirectStandardError = true
            };
            _ = Process.Start(psi);
        }
        catch
        {
        }
        return Task.CompletedTask;
    }
}
