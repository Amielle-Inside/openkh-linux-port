using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Text.Json;
using System.Text.Json.Serialization;
using OpenKh.Gui.ModsManager.ViewModels;

namespace OpenKh.Gui.ModsManager.Services;

public sealed class ModService : IModService
{
    private readonly string _modsFilePath;

    public ModService()
    {
        var configDir = Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.UserProfile),
            ".config", "OpenKh");
        Directory.CreateDirectory(configDir);
        _modsFilePath = Path.Combine(configDir, "mods.json");
    }

    public List<ModViewModel> LoadMods()
    {
        if (!File.Exists(_modsFilePath))
            return new List<ModViewModel>();

        try
        {
            var json = File.ReadAllText(_modsFilePath);
            var mods = JsonSerializer.Deserialize<List<ModData>>(json, _options) ?? new List<ModData>();
            var result = new List<ModViewModel>();
            foreach (var m in mods)
                result.Add(new ModViewModel(m.Name, m.Description, m.Path, m.IsEnabled));
            return result;
        }
        catch
        {
            return new List<ModViewModel>();
        }
    }

    public void SaveMods(List<ModViewModel> mods)
    {
        var data = new List<ModData>();
        foreach (var m in mods)
            data.Add(new ModData(m.Name, m.Description, m.Path, m.IsEnabled));

        var json = JsonSerializer.Serialize(data, _options);
        File.WriteAllText(_modsFilePath, json);
    }

    /// <summary>
    /// Instala um mod a partir de um arquivo ZIP com proteção contra Zip Slip.
    /// Cada entrada é validada para garantir que não escreva fora da pasta de destino.
    /// </summary>
    /// <param name="zipPath">Caminho para o arquivo ZIP do mod.</param>
    /// <param name="destDir">Pasta de destino para extração.</param>
    /// <param name="modName">Nome do mod para registro.</param>
    /// <returns>Caminho da pasta onde o mod foi instalado.</returns>
    /// <exception cref="InvalidOperationException">Se uma entrada do ZIP tentar escrever fora da pasta de destino (Zip Slip).</exception>
    public string InstallModFromZip(string zipPath, string destDir, string modName)
    {
        if (!File.Exists(zipPath))
            throw new FileNotFoundException($"Arquivo ZIP não encontrado: {zipPath}");

        Directory.CreateDirectory(destDir);

        var destDirFull = Path.GetFullPath(destDir);

        using var archive = ZipFile.OpenRead(zipPath);
        foreach (var entry in archive.Entries)
        {
            // Normalizar o caminho completo de destino
            var destPath = Path.GetFullPath(Path.Combine(destDirFull, entry.FullName));

            // Proteção contra Zip Slip: o caminho deve estar dentro da pasta de destino
            if (!destPath.StartsWith(destDirFull + Path.DirectorySeparatorChar) &&
                destPath != destDirFull)
            {
                throw new InvalidOperationException(
                    $"Zip Slip detectado: entrada '{entry.FullName}' tentativa escrever fora da pasta de destino ('{destPath}').");
            }

            // Rejeitar links simbólicos (não suportados com segurança nesta camada)
            if (entry.FullName.EndsWith(".lnk") || entry.FullName.EndsWith(".symlink"))
            {
                throw new InvalidOperationException(
                    $"Entrada de link simbólico não permitida: '{entry.FullName}'.");
            }

            // Pular diretórios (não extrair, apenas já validamos o caminho acima)
            if (string.IsNullOrEmpty(entry.Name) && entry.FullName.EndsWith("/"))
                continue;

            // Extrair o arquivo (criar diretórios pai se necessário)
            var dir = Path.GetDirectoryName(destPath);
            if (!string.IsNullOrEmpty(dir))
                Directory.CreateDirectory(dir);
            entry.ExtractToFile(destPath, overwrite: true);
        }

        return destDirFull;
    }

    private static readonly JsonSerializerOptions _options = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        WriteIndented = true,
        DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull
    };

    private sealed class ModData
    {
        public string Name { get; set; } = string.Empty;
        public string Description { get; set; } = string.Empty;
        public string Path { get; set; } = string.Empty;
        public bool IsEnabled { get; set; }

        public ModData() { }

        public ModData(string name, string description, string path, bool isEnabled)
        {
            Name = name;
            Description = description;
            Path = path;
            IsEnabled = isEnabled;
        }
    }
}
