using Avalonia;
using Avalonia.Controls;
using Avalonia.Markup.Xaml;

namespace OpenKh.Gui.DpdViewer.Services;

public sealed partial class MessageDialog : Window
{
    public MessageDialog(string title, string message, MessageDialogType type)
    {
        InitializeComponent();
        Title = title;

        var iconText = type switch
        {
            MessageDialogType.Error => "❌",
            MessageDialogType.Warning => "⚠️",
            MessageDialogType.Question => "❓",
            _ => "ℹ️"
        };

        this.FindControl<TextBlock>("IconText")!.Text = iconText;
        this.FindControl<TextBlock>("MessageText")!.Text = message;

        if (type == MessageDialogType.Question)
        {
            var yesBtn = new Button { Content = "Sim", IsDefault = true };
            var noBtn = new Button { Content = "Não", IsCancel = true };
            yesBtn.Click += (_, _) => { Close(true); };
            noBtn.Click += (_, _) => { Close(false); };

            var btnPanel = this.FindControl<StackPanel>("ButtonPanel")!;
            btnPanel.Children.Add(yesBtn);
            btnPanel.Children.Add(noBtn);
        }
        else
        {
            var okBtn = new Button { Content = "OK", IsDefault = true, IsCancel = true };
            okBtn.Click += (_, _) => Close();

            var btnPanel = this.FindControl<StackPanel>("ButtonPanel")!;
            btnPanel.Children.Add(okBtn);
        }
    }

    private void InitializeComponent()
    {
        AvaloniaXamlLoader.Load(this);
    }
}
