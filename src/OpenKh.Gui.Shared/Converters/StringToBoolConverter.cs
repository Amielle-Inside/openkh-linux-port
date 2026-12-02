using System.Globalization;
using Avalonia.Data.Converters;
using Avalonia.Data;

namespace OpenKh.Gui.Shared.Converters;

/// <summary>
/// Converte uma string para bool (true se não estiver vazia/nula).
/// </summary>
public sealed class StringToBoolConverter : IValueConverter
{
    public object? Convert(object? value, Type targetType, object? parameter, CultureInfo culture)
    {
        return !string.IsNullOrEmpty(value as string);
    }

    public object? ConvertBack(object? value, Type targetType, object? parameter, CultureInfo culture)
    {
        return Avalonia.Data.BindingOperations.DoNothing;
    }
}
