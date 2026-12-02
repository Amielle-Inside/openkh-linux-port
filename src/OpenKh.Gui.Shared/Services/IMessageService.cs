namespace OpenKh.Gui.Shared.Services;

public interface IMessageService
{
    Task ShowInfoAsync(string title, string message);
    Task ShowWarningAsync(string title, string message);
    Task ShowErrorAsync(string title, string message);
    Task<bool> AskYesNoAsync(string title, string message);
}
