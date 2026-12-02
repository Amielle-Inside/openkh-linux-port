using Avalonia;
using Avalonia.Controls;
using OpenKh.Gui.Shared.Services;
using System;
using System.Threading.Tasks;

namespace OpenKh.Gui.DpdViewer.Services;

public sealed class MessageService : IMessageService
{
    public async Task ShowInfoAsync(string title, string message)
    {
        var window = GetActiveWindow();
        if (window == null) return;

        var dialog = new MessageDialog(title, message, MessageDialogType.Info);
        await dialog.ShowDialog(window);
    }

    public async Task ShowWarningAsync(string title, string message)
    {
        var window = GetActiveWindow();
        if (window == null) return;

        var dialog = new MessageDialog(title, message, MessageDialogType.Warning);
        await dialog.ShowDialog(window);
    }

    public async Task ShowErrorAsync(string title, string message)
    {
        var window = GetActiveWindow();
        if (window == null) return;

        var dialog = new MessageDialog(title, message, MessageDialogType.Error);
        await dialog.ShowDialog(window);
    }

    public async Task<bool> AskYesNoAsync(string title, string message)
    {
        var window = GetActiveWindow();
        if (window == null) return false;

        var dialog = new MessageDialog(title, message, MessageDialogType.Question);
        var result = await dialog.ShowDialog<bool>(window);
        return result;
    }

    private static Window? GetActiveWindow()
    {
        if (Avalonia.Application.Current?.ApplicationLifetime is Avalonia.Controls.ApplicationLifetimes.IClassicDesktopStyleApplicationLifetime desktop)
            return desktop.MainWindow;
        return null;
    }
}

public enum MessageDialogType
{
    Info,
    Warning,
    Error,
    Question
}
