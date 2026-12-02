using Avalonia;
using Avalonia.Controls.ApplicationLifetimes;
using Avalonia.Markup.Xaml;
using OpenKh.Gui.ModsManager.Services;

namespace OpenKh.Gui.ModsManager;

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
            var modService = new Services.ModService();
            var clipboardService = new Services.ClipboardService();
            var urlService = new Services.UrlService();
            desktop.MainWindow = new MainWindow
            {
                DataContext = new ViewModels.ModsManagerViewModel(
                    modService, clipboardService, urlService)
            };
        }

        base.OnFrameworkInitializationCompleted();
    }
}
