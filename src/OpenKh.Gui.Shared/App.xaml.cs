using Avalonia;
using Avalonia.Markup.Xaml;

namespace OpenKh.Gui.Shared;

public sealed partial class App : Application
{
    public static new App Current => Application.Current as App ?? throw new InvalidOperationException("Avalonia application not initialized");

    public override void Initialize()
    {
        AvaloniaXamlLoader.Load(this);
    }
}
