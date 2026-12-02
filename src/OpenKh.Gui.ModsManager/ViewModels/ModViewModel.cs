using CommunityToolkit.Mvvm.ComponentModel;
using CommunityToolkit.Mvvm.Input;
using System.Collections.ObjectModel;

namespace OpenKh.Gui.ModsManager.ViewModels;

public sealed partial class ModViewModel : ObservableObject
{
    public string Name { get; }
    public string Description { get; }
    public string Path { get; }

    [ObservableProperty]
    private bool _isEnabled;

    public ModViewModel(string name, string description, string path, bool isEnabled = false)
    {
        Name = name;
        Description = description;
        Path = path;
        IsEnabled = isEnabled;
    }
}
