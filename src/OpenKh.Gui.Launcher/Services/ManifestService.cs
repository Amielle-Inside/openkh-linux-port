using System;
using System.Collections.Generic;
using System.IO;
using System.Text.Json;
using System.Threading.Tasks;

namespace OpenKh.Gui.Launcher.Services;

public sealed class ManifestService : IManifestService
{
    private readonly string _manifestPath;

    public ManifestService(string? manifestPath = null)
    {
        _manifestPath = manifestPath ?? Path.Combine(
            AppContext.BaseDirectory,
            "..", "..", "..", "..", "dist", "apps.json");
    }

    public async Task<IReadOnlyList<AppEntry>> LoadAsync()
    {
        if (!File.Exists(_manifestPath))
            return await Task.FromResult(Array.Empty<AppEntry>());

        var json = await File.ReadAllTextAsync(_manifestPath);
        var doc = JsonDocument.Parse(json);
        var apps = new List<AppEntry>();

        if (doc.RootElement.TryGetProperty("apps", out var appsArray))
        {
            foreach (var item in appsArray.EnumerateArray())
            {
                apps.Add(new AppEntry
                {
                    Id = item.GetProperty("id").GetString() ?? string.Empty,
                    Name = item.GetProperty("name").GetString() ?? string.Empty,
                    Description = item.TryGetProperty("description", out var desc) ? desc.GetString() ?? string.Empty : string.Empty,
                    Launcher = item.TryGetProperty("launcher", out var launch) ? launch.GetString() ?? string.Empty : string.Empty,
                    Status = item.TryGetProperty("status", out var st) ? st.GetString() ?? "planned" : "planned",
                    Featured = item.TryGetProperty("featured", out var feat) && feat.GetBoolean()
                });
            }
        }

        return apps;
    }
}
