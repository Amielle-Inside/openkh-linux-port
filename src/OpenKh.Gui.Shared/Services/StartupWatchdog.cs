using System;
using System.IO;
using System.Threading;
using System.Threading.Tasks;
using Avalonia.Threading;

namespace OpenKh.Gui.Shared.Services;

/// <summary>
/// Watchdog de inicialização para evitar que o app trave sem retornar código de saída.
/// Se a MainWindow não for exibida dentro de OPENKH_STARTUP_TIMEOUT segundos (padrão: 10),
/// grava um crash log e sai com código 4.
/// O --smoke-test nunca deve terminar por timeout externo: o watchdog é desabilitado quando
/// o timer de fechamento do smoke-test já cobre a janela.
/// </summary>
public static class StartupWatchdog
{
    private static Timer? _watchdogTimer;
    private static bool _mainWindowShown;
    private static bool _disposed;
    private static string? _appName;
    private static string? _backend;

    public static void Start(string appName, string? backend = null, int? timeoutSeconds = null)
    {
        if (_disposed) return;

        _appName = appName;
        _backend = backend;

        var timeout = timeoutSeconds ??
            (int.TryParse(Environment.GetEnvironmentVariable("OPENKH_STARTUP_TIMEOUT"), out var envTimeout)
                ? envTimeout
                : 10);

        if (timeout <= 0) return; // desabilitado

        _watchdogTimer = new Timer(OnWatchdogTimeout, null,
            TimeSpan.FromSeconds(timeout), Timeout.InfiniteTimeSpan);
    }

    public static void MainWindowShown()
    {
        _mainWindowShown = true;
        _watchdogTimer?.Change(Timeout.Infinite, Timeout.Infinite);
    }

    public static void Dispose()
    {
        _disposed = true;
        _watchdogTimer?.Dispose();
        _watchdogTimer = null;
    }

    private static void OnWatchdogTimeout(object? state)
    {
        try
        {
            if (_mainWindowShown) return; // janela foi exibida a tempo

            WriteTimeoutLog();
        }
        catch
        {
            // Se falhar ao gravar, ainda assim tenta sair com código 4
        }
        finally
        {
            Environment.Exit(4);
        }
    }

    private static void WriteTimeoutLog()
    {
        try
        {
            // Preferir OPENKH_LOG_DIR (dentro do port), com fallback para ~/.local/state/OpenKh
            var logDir = Environment.GetEnvironmentVariable("OPENKH_LOG_DIR");
            if (string.IsNullOrEmpty(logDir))
            {
                logDir = Path.Combine(
                    Environment.GetFolderPath(Environment.SpecialFolder.UserProfile),
                    ".local", "state", "OpenKh");
            }
            Directory.CreateDirectory(logDir);

            var logFile = Path.Combine(logDir,
                $"crash-{_appName ?? "unknown"}-startup-timeout-{DateTimeOffset.UtcNow:yyyyMMdd-HHmmss}.log");

            using var sw = new StreamWriter(logFile, append: false);
            sw.WriteLine("=== OpenKH Startup Timeout ===");
            sw.WriteLine($"Data: {DateTimeOffset.UtcNow:yyyy-MM-ddTHH:mm:ssZ}");
            sw.WriteLine($"App: {_appName ?? "desconhecido"}");
            sw.WriteLine($"Backend: {_backend ?? "não informado"}");
            sw.WriteLine($"PID: {Environment.ProcessId}");
            sw.WriteLine($"WAYLAND_DISPLAY: {Environment.GetEnvironmentVariable("WAYLAND_DISPLAY") ?? "<não definida>"}");
            sw.WriteLine($"DISPLAY: {Environment.GetEnvironmentVariable("DISPLAY") ?? "<não definida>"}");
            sw.WriteLine($"XDG_RUNTIME_DIR: {Environment.GetEnvironmentVariable("XDG_RUNTIME_DIR") ?? "<não definida>"}");
            sw.WriteLine();
            sw.WriteLine("Motivo: MainWindow não exibida dentro do tempo limite.");
            sw.WriteLine($"Variável OPENKH_STARTUP_TIMEOUT: {Environment.GetEnvironmentVariable("OPENKH_STARTUP_TIMEOUT") ?? "<não definida (padrão 10s)>"}");
            sw.WriteLine();
            sw.WriteLine("Isso indica que o app travou durante a inicialização do Avalonia.");
            sw.WriteLine("Possíveis causas: recurso App.xaml/x:DataType ausente, serviço injetado nulo,");
            sw.WriteLine("falha na criação da ViewModel, caminho de config inexistente, ou falha nativa (Skia/HarfBuzz/Wayland).");
        }
        catch
        {
            // Se não conseguir gravar, ignora
        }
    }
}
