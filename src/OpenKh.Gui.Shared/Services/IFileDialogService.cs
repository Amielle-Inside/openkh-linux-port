namespace OpenKh.Gui.Shared.Services;

/// <summary>
/// Serviço abstrato para diálogos de arquivo (abrir/salvar).
/// Implementação nativa no Linux via Avalonia StorageProvider.
/// </summary>
public interface IFileDialogService
{
    Task<string?> OpenFileAsync(string[] filters, string? initialDirectory = null);
    Task<string[]> OpenFilesAsync(string[] filters, string? initialDirectory = null);
    Task<string?> SaveFileAsync(string[] filters, string? initialDirectory = null, string? fileName = null);
    Task<string?> OpenFolderAsync(string? initialDirectory = null);
}
