using System.Globalization;
using Avalonia.Data.Converters;
using OpenKh.Gui.Shared.Converters;
using Xunit;

namespace OpenKh.Gui.Tests;

public class BoolToIsVisibleConverterTests
{
    private readonly BoolToIsVisibleConverter _converter = new();

    [Fact]
    public void Convert_true_retorna_true()
    {
        var result = _converter.Convert(true, typeof(bool), null, CultureInfo.InvariantCulture);
        Assert.True((bool)result!);
    }

    [Fact]
    public void Convert_false_retorna_false()
    {
        var result = _converter.Convert(false, typeof(bool), null, CultureInfo.InvariantCulture);
        Assert.False((bool)result!);
    }

    [Fact]
    public void Convert_nulo_retorna_false()
    {
        var result = _converter.Convert(null, typeof(bool), null, CultureInfo.InvariantCulture);
        Assert.False((bool)result!);
    }

    [Fact]
    public void ConvertBack_true_retorna_true()
    {
        var result = _converter.ConvertBack(true, typeof(bool), null, CultureInfo.InvariantCulture);
        Assert.True((bool)result!);
    }

    [Fact]
    public void ConvertBack_false_retorna_false()
    {
        var result = _converter.ConvertBack(false, typeof(bool), null, CultureInfo.InvariantCulture);
        Assert.False((bool)result!);
    }
}

public class StringToBoolConverterTests
{
    private readonly StringToBoolConverter _converter = new();

    [Fact]
    public void Convert_string_nao_vazia_retorna_true()
    {
        var result = _converter.Convert("qualquer coisa", typeof(bool), null, CultureInfo.InvariantCulture);
        Assert.True((bool)result!);
    }

    [Fact]
    public void Convert_string_vazia_retorna_false()
    {
        var result = _converter.Convert(string.Empty, typeof(bool), null, CultureInfo.InvariantCulture);
        Assert.False((bool)result!);
    }

    [Fact]
    public void Convert_nulo_retorna_false()
    {
        var result = _converter.Convert(null, typeof(bool), null, CultureInfo.InvariantCulture);
        Assert.False((bool)result!);
    }
}

public class InverseBoolConverterTests
{
    private readonly InverseBoolConverter _converter = new();

    [Fact]
    public void Convert_true_retorna_false()
    {
        var result = _converter.Convert(true, typeof(bool), null, CultureInfo.InvariantCulture);
        Assert.False((bool)result!);
    }

    [Fact]
    public void Convert_false_retorna_true()
    {
        var result = _converter.Convert(false, typeof(bool), null, CultureInfo.InvariantCulture);
        Assert.True((bool)result!);
    }

    [Fact]
    public void Convert_nulo_retorna_true()
    {
        var result = _converter.Convert(null, typeof(bool), null, CultureInfo.InvariantCulture);
        Assert.True((bool)result!);
    }

    [Fact]
    public void ConvertBack_true_retorna_false()
    {
        var result = _converter.ConvertBack(true, typeof(bool), null, CultureInfo.InvariantCulture);
        Assert.False((bool)result!);
    }

    [Fact]
    public void ConvertBack_false_retorna_true()
    {
        var result = _converter.ConvertBack(false, typeof(bool), null, CultureInfo.InvariantCulture);
        Assert.True((bool)result!);
    }
}
