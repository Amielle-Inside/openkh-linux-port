using System.Threading.Tasks;

namespace OpenKh.Gui.Launcher.Services;

public interface IProcessService
{
    Task OpenAppAsync(string launcherPath, string appName);
}
