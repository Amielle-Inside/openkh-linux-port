using System.Collections.Generic;
using System.Threading.Tasks;

namespace OpenKh.Gui.Launcher.Services;

public interface IManifestService
{
    Task<IReadOnlyList<AppEntry>> LoadAsync();
}

public sealed class AppEntry
{
    public string Id { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public string Launcher { get; set; } = string.Empty;
    public string Status { get; set; } = "planned";
    public bool Featured { get; set; }
}
