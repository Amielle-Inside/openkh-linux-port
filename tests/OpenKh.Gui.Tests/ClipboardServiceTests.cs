using System.Threading.Tasks;
using OpenKh.Gui.Shared.Services;
using Xunit;

namespace OpenKh.Gui.Tests;

/// <summary>
/// Teste de clipboard com implementação falsa (não depende de wl-copy/wl-paste).
/// Valida que IClipboardService pode ser implementado e usado por ViewModels.
/// </summary>
public sealed class FakeClipboardService : IClipboardService
{
    public string? LastTextSet { get; private set; }
    public string? TextToReturn { get; set; }

    public Task SetTextAsync(string text)
    {
        LastTextSet = text;
        return Task.CompletedTask;
    }

    public Task<string?> GetTextAsync()
    {
        return Task.FromResult(TextToReturn);
    }
}

public class ClipboardServiceTests
{
    [Fact]
    public void SetTextAsync_armazena_texto()
    {
        var clipboard = new FakeClipboardService();

        clipboard.SetTextAsync("texto de teste").Wait();

        Assert.Equal("texto de teste", clipboard.LastTextSet);
    }

    [Fact]
    public void GetTextAsync_retorna_texto_configurado()
    {
        var clipboard = new FakeClipboardService { TextToReturn = "conteúdo da área de transferência" };

        var result = clipboard.GetTextAsync().Result;

        Assert.Equal("conteúdo da área de transferência", result);
    }

    [Fact]
    public void GetTextAsync_retorna_nulo_quando_vazio()
    {
        var clipboard = new FakeClipboardService { TextToReturn = null };

        var result = clipboard.GetTextAsync().Result;

        Assert.Null(result);
    }
}
