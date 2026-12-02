using System.Collections.Generic;
using OpenKh.Gui.ModsManager.ViewModels;

namespace OpenKh.Gui.ModsManager.Services;

public interface IModService
{
    List<ModViewModel> LoadMods();
    void SaveMods(List<ModViewModel> mods);
}
