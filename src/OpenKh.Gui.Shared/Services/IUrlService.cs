namespace OpenKh.Gui.Shared.Services;

public interface IUrlService
{
    Task OpenUrlAsync(string url);
    Task OpenFolderAsync(string path);
}
