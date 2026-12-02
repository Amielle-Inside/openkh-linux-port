using System;
using System.Threading;
using Avalonia;
using Avalonia.Controls.ApplicationLifetimes;
using Avalonia.Threading;
using OpenKh.Gui.Shared.Services;

namespace OpenKh.Gui.ModsManager;

internal static class Program
{
    public static AppBuilder BuildAvaloniaApp(string backend)
    {
        switch (backend)
        {
            case "wayland":
                if (string.IsNullOrEmpty(Environment.GetEnvironmentVariable("WAYLAND_DISPLAY")))
                {
                    Console.Error.WriteLine("Backend wayland falhou: WAYLAND_DISPLAY não definido.");
                    Environment.Exit(2);
                }
                Console.WriteLine("Backend: wayland");
                return AppBuilder.Configure<App>()
                    .UseWayland()
                    .UseSkia()
                    .UseHarfBuzz()
                    .LogToTrace();

            case "x11":
                Console.WriteLine("Backend: x11 (XWayland)");
                return AppBuilder.Configure<App>()
                    .UseX11()
                    .UseSkia()
                    .UseHarfBuzz()
                    .LogToTrace();

            case "auto":
            default:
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

        if (backend == "auto")
        {
            var envBackend = Environment.GetEnvironmentVariable("OPENKH_BACKEND");
            if (!string.IsNullOrEmpty(envBackend))
                backend = envBackend;
        }

        CrashHandler.Register("ModsManager", backend);

        try
        {
            var app = BuildAvaloniaApp(backend).StartWithClassicDesktopLifetime(args, lifetime =>
            {
                if (smokeTest)
                {
                    var timer = new Timer(_ =>
                    {
                        Dispatcher.UIThread.Post(() =>
                        {
                            lifetime.MainWindow?.Close();
                        });
                    }, null, TimeSpan.FromSeconds(5), Timeout.InfiniteTimeSpan);
                }
            });
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine($"Backend {backend} falhou: {ex.Message}");
            return 2;
        }

        return 0;
    }
}
