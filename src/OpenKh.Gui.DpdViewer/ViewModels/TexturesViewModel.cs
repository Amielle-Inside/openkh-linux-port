using CommunityToolkit.Mvvm.ComponentModel;
using System.Collections.ObjectModel;

namespace OpenKh.Gui.DpdViewer.ViewModels;

public sealed partial class TextureViewModel : ObservableObject
{
    [ObservableProperty]
    private string _name = string.Empty;
}

public sealed partial class TexturesViewModel : ObservableObject
{
    public ObservableCollection<TextureViewModel> Items { get; } = new();

    public void AddRange(IEnumerable<TextureViewModel> textures)
    {
        foreach (var t in textures)
            Items.Add(t);
    }

    public void Clear()
    {
        Items.Clear();
    }
}
