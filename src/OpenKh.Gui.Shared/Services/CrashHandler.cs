using System;
using System.IO;
using System.Reflection;
using System.Runtime.Versioning;
using System.Threading;
using System.Threading.Tasks;
using Avalonia.Threading;

namespace OpenKh.Gui.Shared.Services;

/// <summary>
/// Handlers globais de exceção para evitar SIGABRT sem log.
/// Registra AppDomain.CurrentDomain.UnhandledException,
/// TaskScheduler.UnobservedTaskException e Dispatcher.UIThread.UnhandledException.
/// Cada exceção grava um log em ~/.local/state/OpenKh/crash-<app>-<data>.log
/// com exceção, versões, backend e variáveis de display, e sai com código 3.
/// </summary>
public static class CrashHandler
{
    private static string? _appName;
    private static string? _backend;

    public static void Register(string appName, string? backend = null)
    {
        _appName = appName;
        _backend = backend;

        AppDomain.CurrentDomain.UnhandledException += OnUnhandledException;
        TaskScheduler.UnobservedTaskException += OnUnobservedTaskException;

        // Dispatcher.UIThread.UnhandledException pode não existir em todas as versões do Avalonia
        try
        {
            var dispatcherType = typeof(Dispatcher);
            var eventInfo = dispatcherType.GetEvent("UnhandledException");
            if (eventInfo != null)
            {
                var handler = new EventHandler<Avalonia.Threading.DispatcherUnhandledExceptionEventArgs>(OnDispatcherUnhandledException);
                eventInfo.AddEventHandler(null, handler);
            }
        }
        catch
        {
            // Se não conseguir registrar, segue sem o handler do dispatcher
        }
    }

    private static void OnUnhandledException(object sender, UnhandledExceptionEventArgs e)
    {
        var ex = e.ExceptionObject as Exception ?? new Exception("Exceção desconhecida");
        WriteCrashLog(ex, "AppDomain.UnhandledException");
        Environment.Exit(3);
    }

    private static void OnUnobservedTaskException(object? sender, UnobservedTaskExceptionEventArgs e)
    {
        WriteCrashLog(e.Exception, "TaskScheduler.UnobservedTaskException");
        e.SetObserved();
        Environment.Exit(3);
    }

    private static void OnDispatcherUnhandledException(object? sender, Avalonia.Threading.DispatcherUnhandledExceptionEventArgs e)
    {
        WriteCrashLog(e.Exception, "Dispatcher.UIThread.UnhandledException");
        e.Handled = true;
        Environment.Exit(3);
    }

    private static void WriteCrashLog(Exception ex, string source)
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
                $"crash-{_appName ?? "unknown"}-{DateTimeOffset.UtcNow:yyyyMMdd-HHmmss}.log");

            using var sw = new StreamWriter(logFile, append: false);
            sw.WriteLine($"=== OpenKH Crash Report ===");
            sw.WriteLine($"Data: {DateTimeOffset.UtcNow:yyyy-MM-ddTHH:mm:ssZ}");
            sw.WriteLine($"App: {_appName ?? "desconhecido"}");
            sw.WriteLine($"Backend: {_backend ?? "não informado"}");
            sw.WriteLine($"Fonte: {source}");
            sw.WriteLine($"WAYLAND_DISPLAY: {Environment.GetEnvironmentVariable("WAYLAND_DISPLAY") ?? "<não definida>"}");
            sw.WriteLine($"DISPLAY: {Environment.GetEnvironmentVariable("DISPLAY") ?? "<não definida>"}");
            sw.WriteLine($"XDG_RUNTIME_DIR: {Environment.GetEnvironmentVariable("XDG_RUNTIME_DIR") ?? "<não definida>"}");
            sw.WriteLine($"PID: {Environment.ProcessId}");
            sw.WriteLine();
            sw.WriteLine($"Exceção: {ex.GetType().FullName}");
            sw.WriteLine($"Mensagem: {ex.Message}");
            sw.WriteLine();
            sw.WriteLine("Stack trace:");
            sw.WriteLine(ex.StackTrace ?? "<sem stack trace>");
            sw.WriteLine();

            if (ex.InnerException is not null)
            {
                sw.WriteLine("--- Exceção interna ---");
                sw.WriteLine($"Tipo: {ex.InnerException.GetType().FullName}");
                sw.WriteLine($"Mensagem: {ex.InnerException.Message}");
                sw.WriteLine($"Stack: {ex.InnerException.StackTrace}");
            }

            sw.WriteLine();
            sw.WriteLine("Versões do .NET:");
            try
            {
                var attr = Assembly.GetEntryAssembly()?
                    .GetCustomAttribute<TargetFrameworkAttribute>();
                if (attr is not null)
                    sw.WriteLine($"TargetFramework: {attr.FrameworkName}");
            }
            catch { }
            sw.WriteLine($"Versão do runtime: {Environment.Version}");
            sw.WriteLine($"SO: {Environment.OSVersion}");
        }
        catch (Exception logEx)
        {
            // Se não conseguir gravar o log, imprime o motivo no stderr para diagnóstico
            Console.Error.WriteLine($"[openkh] falha ao gravar crash log: {logEx.Message}");
        }
    }
}
