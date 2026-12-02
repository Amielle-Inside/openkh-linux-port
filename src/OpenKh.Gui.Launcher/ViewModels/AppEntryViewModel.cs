using CommunityToolkit.Mvvm.ComponentModel;

namespace OpenKh.Gui.Launcher.ViewModels;

public sealed class AppEntryViewModel : ObservableObject
{
    public string Id { get; }
    public string Name { get; }
    public string Description { get; }
    public string LauncherPath { get; }
    public bool IsReady { get; }
    public bool IsFeatured { get; }

    public string DisplayName => IsFeatured ? $"{Name}  ★" : Name;
    public string StatusBadge => IsReady ? "Pronto" : "Não portado";

    public AppEntryViewModel(string id, string name, string description, string launcherPath, bool isReady, bool isFeatured = false)
    {
        Id = id;
        Name = name;
        Description = description;
        LauncherPath = launcherPath;
        IsReady = isReady;
        IsFeatured = isFeatured;
    }
}
