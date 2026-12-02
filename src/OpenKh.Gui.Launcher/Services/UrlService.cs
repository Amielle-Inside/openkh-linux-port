using System;
using System.Diagnostics;
using System.Threading.Tasks;
using OpenKh.Gui.Shared.Services;

namespace OpenKh.Gui.Launcher.Services;

internal sealed class SharedUrlService : IUrlService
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
            // Falha de URL nunca derruba o app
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
            // Falha nunca derruba o app
        }
        return Task.CompletedTask;
    }
}
