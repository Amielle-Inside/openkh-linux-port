using System;
using System.Diagnostics;
using System.Threading.Tasks;
using Avalonia;
using Avalonia.Controls;
using Avalonia.Controls.ApplicationLifetimes;
using Avalonia.Input.Platform;
using OpenKh.Gui.Shared.Services;

namespace OpenKh.Gui.ModsManager.Services;

internal sealed class ClipboardService : IClipboardService
{
    public async Task SetTextAsync(string text)
    {
        try
        {
            var clipboard = GetClipboard();
            if (clipboard is not null)
            {
                await clipboard.SetTextAsync(text);
                return;
            }
        }
        catch
        {
            // Falha na API nativa, tenta fallback
        }

        // Fallback: wl-copy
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
        }
    }

    public async Task<string?> GetTextAsync()
    {
        try
        {
            var clipboard = GetClipboard();
            if (clipboard is not null)
            {
                return await clipboard.TryGetTextAsync();
            }
        }
        catch
        {
            // Falha na API nativa, tenta fallback
        }

        // Fallback: wl-paste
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
                    return output;
                }
            }
        }
        catch
        {
        }

        return null;
    }

    private static IClipboard? GetClipboard()
    {
        try
        {
            var app = Application.Current;
            if (app?.ApplicationLifetime is IClassicDesktopStyleApplicationLifetime desktop)
            {
                var topLevel = TopLevel.GetTopLevel(desktop.MainWindow);
                return topLevel?.Clipboard;
            }
        }
        catch
        {
        }
        return null;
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
