using Avalonia;
using Avalonia.Controls.ApplicationLifetimes;
using Avalonia.Markup.Xaml;
using OpenKh.Gui.Launcher.Services;

namespace OpenKh.Gui.Launcher;

public sealed partial class App : Application
{
    public override void Initialize()
    {
        AvaloniaXamlLoader.Load(this);
    }

    public override void OnFrameworkInitializationCompleted()
    {
        if (ApplicationLifetime is IClassicDesktopStyleApplicationLifetime desktop)
        {
            var manifestService = new Services.ManifestService();
            var processService = new Services.ProcessService();
            var clipboardService = new SharedClipboardService();
            var urlService = new SharedUrlService();
            desktop.MainWindow = new MainWindow
            {
                DataContext = new ViewModels.LauncherViewModel(
                    manifestService, processService, clipboardService, urlService)
            };
        }

        base.OnFrameworkInitializationCompleted();
    }
}
