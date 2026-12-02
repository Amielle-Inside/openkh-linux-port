using OpenKh.Gui.Shared.Services;
using System.Diagnostics;
using System.Threading.Tasks;

namespace OpenKh.Gui.DpdViewer.Services;

public sealed class ClipboardService : IClipboardService
{
    public async Task SetTextAsync(string text)
    {
        if (CommandExists("wl-copy"))
        {
            await Task.Run(() =>
            {
                var psi = new ProcessStartInfo
                {
                    FileName = "wl-copy",
                    ArgumentList = { text },
                    RedirectStandardOutput = true,
                    RedirectStandardError = true,
                    UseShellExecute = false
                };
                using var process = Process.Start(psi);
                process?.WaitForExit(5000);
            });
        }
    }

    public async Task<string?> GetTextAsync()
    {
        if (CommandExists("wl-paste"))
        {
            return await Task.Run(() =>
            {
                var psi = new ProcessStartInfo
                {
                    FileName = "wl-paste",
                    RedirectStandardOutput = true,
                    RedirectStandardError = true,
                    UseShellExecute = false
                };
                using var process = Process.Start(psi);
                if (process == null)
                    return null;
                var output = process.StandardOutput.ReadToEnd();
                process.WaitForExit(5000);
                return string.IsNullOrEmpty(output) ? null : output;
            });
        }

        return null;
    }

    private static bool CommandExists(string cmd)
    {
        try
        {
            var psi = new ProcessStartInfo
            {
                FileName = "command",
                ArgumentList = { "-v", cmd },
                RedirectStandardOutput = true,
                RedirectStandardError = true,
                UseShellExecute = false
            };
            using var process = Process.Start(psi);
            if (process == null)
                return false;
            process.WaitForExit(5000);
            return process.ExitCode == 0;
        }
        catch
        {
            return false;
        }
    }
}
