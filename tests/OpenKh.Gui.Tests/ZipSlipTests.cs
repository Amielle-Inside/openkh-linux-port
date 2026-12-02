using System.IO;
using System.IO.Compression;
using System.Linq;
using Xunit;
using OpenKh.Gui.ModsManager.Services;

namespace OpenKh.Gui.Tests;

public class ZipSlipTests
{
    [Fact]
    public void InstallModFromZip_RejectsZipSlipDotDot()
    {
        using var tempDir = new TempDir();
        string zipPath = CreateZipWithEntry(tempDir.Root, "../fora.txt", "ATAQUE", "dotdot.zip");
        string destDir = Path.Combine(tempDir.Root, "dest");

        var ex = Assert.Throws<InvalidOperationException>(() =>
        {
            var svc = new ModService();
            svc.InstallModFromZip(zipPath, destDir, "mod-malicioso");
        });

        Assert.Contains("Zip Slip detectado", ex.Message);
        Assert.Contains("../fora.txt", ex.Message);
        Assert.False(File.Exists(Path.Combine(tempDir.Root, "fora.txt")));
    }

    [Fact]
    public void InstallModFromZip_RejectsAbsolutePath()
    {
        using var tempDir = new TempDir();
        string zipPath = CreateZipWithEntry(tempDir.Root, "/tmp/fora.txt", "ATAQUE", "abs.zip");
        string destDir = Path.Combine(tempDir.Root, "dest");

        var ex = Assert.Throws<InvalidOperationException>(() =>
        {
            var svc = new ModService();
            svc.InstallModFromZip(zipPath, destDir, "mod-malicioso");
        });

        Assert.Contains("Zip Slip detectado", ex.Message);
        Assert.False(File.Exists("/tmp/fora.txt"));
    }

    [Fact]
    public void InstallModFromZip_RejectsDoubleDotDot()
    {
        using var tempDir = new TempDir();
        string zipPath = CreateZipWithEntry(tempDir.Root, "a/../../fora.txt", "ATAQUE", "dd.zip");
        string destDir = Path.Combine(tempDir.Root, "dest");

        var ex = Assert.Throws<InvalidOperationException>(() =>
        {
            var svc = new ModService();
            svc.InstallModFromZip(zipPath, destDir, "mod-malicioso");
        });

        Assert.Contains("Zip Slip detectado", ex.Message);
        Assert.False(File.Exists(Path.Combine(tempDir.Root, "fora.txt")));
    }

    [Fact]
    public void InstallModFromZip_AcceptsSafeEntries()
    {
        using var tempDir = new TempDir();
        string zipPath1 = CreateZipWithEntry(tempDir.Root, "mod/content.txt", "seguro", "safe1.zip");
        string zipPath2 = CreateZipWithEntry(tempDir.Root, "mod/subdir/file.txt", "subpasta", "safe2.zip");
        string destDir = Path.Combine(tempDir.Root, "dest");

        var svc = new ModService();
        string result = svc.InstallModFromZip(zipPath1, destDir, "mod-seguro");

        Assert.Equal(Path.GetFullPath(destDir), result);
        Assert.True(File.Exists(Path.Combine(destDir, "mod", "content.txt")));
        Assert.Equal("seguro", File.ReadAllText(Path.Combine(destDir, "mod", "content.txt")));

        svc.InstallModFromZip(zipPath2, destDir, "mod-seguro-2");
        Assert.True(File.Exists(Path.Combine(destDir, "mod", "subdir", "file.txt")));
        Assert.Equal("subpasta", File.ReadAllText(Path.Combine(destDir, "mod", "subdir", "file.txt")));
    }

    [Fact]
    public void InstallModFromZip_RejectsDirectoryEntryWithDotDot()
    {
        using var tempDir = new TempDir();
        string zipPath = CreateZipWithDirectoryEntry(tempDir.Root, "../evil/", "dir.zip");
        string destDir = Path.Combine(tempDir.Root, "dest");

        var ex = Assert.Throws<InvalidOperationException>(() =>
        {
            var svc = new ModService();
            svc.InstallModFromZip(zipPath, destDir, "mod-malicioso");
        });

        Assert.Contains("Zip Slip detectado", ex.Message);
    }

    private static string CreateZipWithEntry(string root, string entryName, string content, string zipFileName)
    {
        string zipPath = Path.Combine(root, zipFileName);
        if (File.Exists(zipPath)) File.Delete(zipPath);
        using var zip = ZipFile.Open(zipPath, ZipArchiveMode.Create);
        var entry = zip.CreateEntry(entryName);
        using var writer = new StreamWriter(entry.Open());
        writer.Write(content);
        return zipPath;
    }

    private static string CreateZipWithDirectoryEntry(string root, string entryName, string zipFileName)
    {
        string zipPath = Path.Combine(root, zipFileName);
        if (File.Exists(zipPath)) File.Delete(zipPath);
        using var zip = ZipFile.Open(zipPath, ZipArchiveMode.Create);
        zip.CreateEntry(entryName);
        return zipPath;
    }

    private sealed class TempDir : IDisposable
    {
        public string Root { get; }

        public TempDir()
        {
            Root = Path.Combine(Path.GetTempPath(), Guid.NewGuid().ToString("N"));
            Directory.CreateDirectory(Root);
        }

        public void Dispose()
        {
            try { Directory.Delete(Root, recursive: true); } catch { }
        }
    }
}
