using System.Diagnostics;
using System.IO;
using System.Threading.Tasks;

namespace OpenKh.Gui.Launcher.Services;

public sealed class ProcessService : IProcessService
{
    public async Task OpenAppAsync(string launcherPath, string appName)
    {
        if (!File.Exists(launcherPath))
            throw new FileNotFoundException($"Launcher não encontrado: {launcherPath}", launcherPath);

        var startInfo = new ProcessStartInfo
        {
            FileName = launcherPath,
            UseShellExecute = false,
            WorkingDirectory = Path.GetDirectoryName(launcherPath) ?? Directory.GetCurrentDirectory(),
        };

        // Propaga OPENKH_BACKEND se estiver definido
        var backend = Environment.GetEnvironmentVariable("OPENKH_BACKEND");
        if (!string.IsNullOrEmpty(backend))
            startInfo.EnvironmentVariables["OPENKH_BACKEND"] = backend;

        var process = Process.Start(startInfo);
        if (process is null)
            throw new InvalidOperationException($"Não foi possível iniciar {appName}");

        // Não aguarda o processo filho; o Launcher continua rodando
        _ = Task.Run(() =>
        {
            try { process.WaitForExit(); } catch { }
        });

        await Task.CompletedTask;
    }
}
