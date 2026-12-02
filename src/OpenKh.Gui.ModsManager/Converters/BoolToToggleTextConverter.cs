using System;
using System.Globalization;
using Avalonia.Data.Converters;

namespace OpenKh.Gui.ModsManager.Converters;

public sealed class BoolToToggleTextConverter : IValueConverter
{
    public static readonly BoolToToggleTextConverter Instance = new();

    public object? Convert(object? value, Type targetType, object? parameter, CultureInfo culture)
    {
        if (value is bool enabled && enabled)
            return "Desativar";
        return "Ativar";
    }

    public object ConvertBack(object? value, Type targetType, object? parameter, CultureInfo culture)
        => throw new NotSupportedException();
}
