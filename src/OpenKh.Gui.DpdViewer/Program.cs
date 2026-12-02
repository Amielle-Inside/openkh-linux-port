using System;
using System.Threading;
using Avalonia;
using Avalonia.Controls.ApplicationLifetimes;
using Avalonia.Threading;
using OpenKh.Gui.Shared.Services;

namespace OpenKh.Gui.DpdViewer;

internal static class Program
{
    // Initialization code. Don't use any Avalonia, third-party APIs or any
    // SynchronizationContext that relies on App.xaml before this point.
    public static AppBuilder BuildAvaloniaApp(string backend)
    {
        switch (backend)
        {
            case "wayland":
                if (string.IsNullOrEmpty(Environment.GetEnvironmentVariable("WAYLAND_DISPLAY")))
                {
                    Console.Error.WriteLine("OpenKH GUI requer WAYLAND_DISPLAY definido para backend=wayland.");
                    Environment.Exit(2);
                }
                return AppBuilder.Configure<App>()
                    .UseWayland()
                    .UseSkia()
                    .UseHarfBuzz()
                    .LogToTrace();

            case "x11":
                return AppBuilder.Configure<App>()
                    .UseX11()
                    .UseSkia()
                    .UseHarfBuzz()
                    .LogToTrace();

            case "auto":
            default:
                // Tenta Wayland nativo primeiro; se não houver sessão, cai para X11/XWayland.
                if (!string.IsNullOrEmpty(Environment.GetEnvironmentVariable("WAYLAND_DISPLAY")))
                {
                    Console.WriteLine("Backend: wayland");
                    return AppBuilder.Configure<App>()
                        .UseWayland()
                        .UseSkia()
                        .UseHarfBuzz()
                        .LogToTrace();
                }
                Console.WriteLine("Backend: x11 (XWayland)");
                return AppBuilder.Configure<App>()
                    .UseX11()
                    .UseSkia()
                    .UseHarfBuzz()
                    .LogToTrace();
        }
    }

    public static int Main(string[] args)
    {
        string backend = "auto";
        bool smokeTest = false;

        for (int i = 0; i < args.Length; i++)
        {
            if (args[i] == "--smoke-test")
                smokeTest = true;
            else if (args[i] == "--backend" && i + 1 < args.Length)
                backend = args[++i];
            else if (args[i].StartsWith("--backend="))
                backend = args[i][10..];
        }

        // Se --backend não foi passado, ler OPENKH_BACKEND do ambiente (launcher .sh)
        if (backend == "auto")
        {
            var envBackend = Environment.GetEnvironmentVariable("OPENKH_BACKEND");
            if (!string.IsNullOrEmpty(envBackend))
                backend = envBackend;
        }

        CrashHandler.Register("DpdViewer", backend);
        StartupWatchdog.Start("DpdViewer", backend);

        try
        {
            // Teste automático de crash forçado: OPENKH_TEST_CRASH=1
            if (Environment.GetEnvironmentVariable("OPENKH_TEST_CRASH") == "1")
            {
                throw new InvalidOperationException("OPENKH_TEST_CRASH=1: exceção forçada para teste de logging.");
            }

            var app = BuildAvaloniaApp(backend).StartWithClassicDesktopLifetime(args, lifetime =>
            {
                if (smokeTest)
                {
                    // Janela foi exibida: desabilita o watchdog
                    StartupWatchdog.MainWindowShown();

                    var timer = new Timer(_ =>
                    {
                        // Fecha a janela na thread do UI para evitar VerifyAccess
                        Dispatcher.UIThread.Post(() =>
                        {
                            lifetime.MainWindow?.Close();
                        });
                    }, null, TimeSpan.FromSeconds(5), Timeout.InfiniteTimeSpan);
                }
                else
                {
                    // Não-smoke-test: desabilita watchdog após a inicialização do framework
                    StartupWatchdog.MainWindowShown();
                }
            });

            StartupWatchdog.Dispose();
        }
        catch (Exception ex)
        {
            StartupWatchdog.Dispose();
            CrashHandler.WriteCrashLog(ex, "Main");
            Console.Error.WriteLine($"Backend {backend} falhou: {ex.Message}");
            return 2;
        }

        return 0;
    }
}
