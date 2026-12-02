using System.Globalization;
using Avalonia.Data.Converters;
using Avalonia.Data;

namespace OpenKh.Gui.Shared.Converters;

/// <summary>
/// Converte bool para IsVisible (true = Visible, false = Collapsed).
/// </summary>
public sealed class BoolToIsVisibleConverter : IValueConverter
{
    public object? Convert(object? value, Type targetType, object? parameter, CultureInfo culture)
    {
        return value is bool b && b ? true : false;
    }

    public object? ConvertBack(object? value, Type targetType, object? parameter, CultureInfo culture)
    {
        return value is bool b ? b : false;
    }
}

/// <summary>
/// Converte null para bool (true se não for null).
/// Útil para binding de botões que dependem de uma seleção.
/// </summary>
public sealed class NullToBoolConverter : IValueConverter
{
    public object? Convert(object? value, Type targetType, object? parameter, CultureInfo culture)
    {
        return value != null;
    }

    public object? ConvertBack(object? value, Type targetType, object? parameter, CultureInfo culture)
    {
        return Avalonia.Data.BindingOperations.DoNothing;
    }
}

/// <summary>
/// Inverte um valor bool.
/// </summary>
public sealed class InverseBoolConverter : IValueConverter
{
    public object? Convert(object? value, Type targetType, object? parameter, CultureInfo culture)
    {
        return value is bool b ? !b : true;
    }

    public object? ConvertBack(object? value, Type targetType, object? parameter, CultureInfo culture)
    {
        return value is bool b ? !b : true;
    }
}
