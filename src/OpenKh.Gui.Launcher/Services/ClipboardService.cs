using System;
using System.Diagnostics;
using System.Threading.Tasks;
using OpenKh.Gui.Shared.Services;

namespace OpenKh.Gui.Launcher.Services;

internal sealed class SharedClipboardService : IClipboardService
{
    public Task SetTextAsync(string text)
    {
        try
        {
            if (CommandExists("wl-copy"))
            {
                var psi = new ProcessStartInfo
                {
                    FileName = "wl-copy",
                    Arguments = text,
                    UseShellExecute = false,
                    RedirectStandardOutput = true,
                    RedirectStandardError = true
                };
                _ = Process.Start(psi);
            }
        }
        catch
        {
            // Falha de clipboard nunca derruba o app
        }
        return Task.CompletedTask;
    }

    public Task<string?> GetTextAsync()
    {
        try
        {
            if (CommandExists("wl-paste"))
            {
                var psi = new ProcessStartInfo
                {
                    FileName = "wl-paste",
                    UseShellExecute = false,
                    RedirectStandardOutput = true,
                    RedirectStandardError = true
                };
                var process = Process.Start(psi);
                if (process is not null)
                {
                    var output = process.StandardOutput.ReadToEnd();
                    process.WaitForExit();
                    return Task.FromResult<string?>(output);
                }
            }
        }
        catch
        {
            // Falha de clipboard nunca derruba o app
        }
        return Task.FromResult<string?>(null);
    }

    private static bool CommandExists(string command)
    {
        try
        {
            var psi = new ProcessStartInfo
            {
                FileName = "sh",
                Arguments = $"-c \"command -v {command} >/dev/null 2>&1\"",
                UseShellExecute = false,
                RedirectStandardOutput = true,
                RedirectStandardError = true
            };
            var process = Process.Start(psi);
            if (process is not null)
            {
                process.WaitForExit();
                return process.ExitCode == 0;
            }
        }
        catch { }
        return false;
    }
}
