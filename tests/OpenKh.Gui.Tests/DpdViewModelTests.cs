using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;
using CommunityToolkit.Mvvm.Input;
using OpenKh.Gui.DpdViewer.ViewModels;
using OpenKh.Gui.Shared.Services;
using Xunit;

namespace OpenKh.Gui.Tests;

public sealed class FakeFileDialogService : IFileDialogService
{
    public string? FileToReturn { get; set; }
    public string? LastDirectory { get; set; }
    public bool ThrowOnOpen { get; set; }

    public Task<string?> OpenFileAsync(string[] filters, string? initialDirectory = null) =>
        Task.FromResult(FileToReturn);

    public Task<string[]> OpenFilesAsync(string[] filters, string? initialDirectory = null) =>
        Task.FromResult(Array.Empty<string>());

    public Task<string?> SaveFileAsync(string[] filters, string? initialDirectory = null, string? fileName = null) =>
        Task.FromResult(FileToReturn);

    public Task<string?> OpenFolderAsync(string? initialDirectory = null) =>
        Task.FromResult(FileToReturn);
}

public sealed class FakeMessageService : IMessageService
{
    public List<(string Title, string Message)> InfoCalls { get; } = new();
    public List<(string Title, string Message)> WarningCalls { get; } = new();
    public List<(string Title, string Message)> ErrorCalls { get; } = new();
    public List<(string Title, string Message)> QuestionCalls { get; } = new();
    public bool QuestionResult { get; set; }

    public Task ShowInfoAsync(string title, string message)
    {
        InfoCalls.Add((title, message));
        return Task.CompletedTask;
    }

    public Task ShowWarningAsync(string title, string message)
    {
        WarningCalls.Add((title, message));
        return Task.CompletedTask;
    }

    public Task ShowErrorAsync(string title, string message)
    {
        ErrorCalls.Add((title, message));
        return Task.CompletedTask;
    }

    public Task<bool> AskYesNoAsync(string title, string message)
    {
        QuestionCalls.Add((title, message));
        return Task.FromResult(QuestionResult);
    }
}

public class DpdViewModelTests
{
    [Fact]
    public void Construtor_inicializa_textos_e_comandos()
    {
        var fileDialog = new FakeFileDialogService();
        var message = new FakeMessageService();
        var vm = new DpdViewModel(fileDialog, message);

        Assert.NotNull(vm.OpenCommand);
        Assert.NotNull(vm.SaveCommand);
        Assert.NotNull(vm.SaveAsCommand);
        Assert.NotNull(vm.ExitCommand);
        Assert.NotNull(vm.AboutCommand);
        Assert.NotNull(vm.Textures);
        Assert.Null(vm.FileName);
        Assert.Null(vm.Dpd);
    }

    [Fact]
    public void SaveCommand_inicialmente_desabilitado()
    {
        var fileDialog = new FakeFileDialogService();
        var message = new FakeMessageService();
        var vm = new DpdViewModel(fileDialog, message);

        // SaveCommand só habilita quando FileName não está vazio
        Assert.False(vm.SaveCommand.CanExecute(null));
    }

    [Fact]
    public async Task Open_com_arquivo_nulo_nao_preenche_texturas()
    {
        var fileDialog = new FakeFileDialogService { FileToReturn = null };
        var message = new FakeMessageService();
        var vm = new DpdViewModel(fileDialog, message);

        if (vm.OpenCommand is RelayCommand relay)
            relay.Execute(null);

        Assert.Empty(vm.Textures.Items);
        Assert.Null(vm.FileName);
        Assert.Null(vm.Dpd);
        Assert.Empty(message.ErrorCalls);
    }

    [Fact]
    public void AboutCommand_chama_mensagem_de_info()
    {
        var fileDialog = new FakeFileDialogService();
        var message = new FakeMessageService();
        var vm = new DpdViewModel(fileDialog, message);

        if (vm.AboutCommand is RelayCommand relay)
            relay.Execute(null);

        Assert.Single(message.InfoCalls);
        Assert.Contains("DPD Viewer", message.InfoCalls[0].Message);
    }
}

public class TexturesViewModelTests
{
    [Fact]
    public void Items_inicialmente_vazio()
    {
        var vm = new TexturesViewModel();
        Assert.Empty(vm.Items);
    }

    [Fact]
    public void AddRange_adiciona_texturas()
    {
        var vm = new TexturesViewModel();
        vm.AddRange(new[]
        {
            new TextureViewModel { Name = "Texture 0" },
            new TextureViewModel { Name = "Texture 1" },
        });

        Assert.Equal(2, vm.Items.Count);
        Assert.Equal("Texture 0", vm.Items[0].Name);
        Assert.Equal("Texture 1", vm.Items[1].Name);
    }

    [Fact]
    public void Clear_remove_todas_as_texturas()
    {
        var vm = new TexturesViewModel();
        vm.AddRange(new[] { new TextureViewModel { Name = "Texture 0" } });
        Assert.Single(vm.Items);

        vm.Clear();
        Assert.Empty(vm.Items);
    }
}
