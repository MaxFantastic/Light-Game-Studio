using System.IO;
using System.Text.Json;
using Microsoft.Win32;

namespace Balance.Desktop;

internal sealed partial class GameWindow
{
    private const int MaximumFileBytes = 4 * 1024 * 1024;
    private bool fileDialogOpen;
    private string? testFileName;
    private bool testCancelFile;

    private void SetTestFileChoice(JsonElement message)
    {
        if (!testMode) return;
        if (message.TryGetProperty("cancel", out var cancel) && cancel.ValueKind is JsonValueKind.True or JsonValueKind.False)
            testCancelFile = cancel.GetBoolean();
        if (message.TryGetProperty("name", out var name) && name.ValueKind == JsonValueKind.String)
        {
            var value = name.GetString();
            if (!string.IsNullOrWhiteSpace(value) && value == Path.GetFileName(value)
                && value is not "." and not ".." && value.IndexOfAny(Path.GetInvalidFileNameChars()) < 0)
                testFileName = value;
        }
    }

    private void HandleFileRequest(JsonElement message)
    {
        if (!message.TryGetProperty("id", out var idValue) || idValue.ValueKind != JsonValueKind.String
            || !message.TryGetProperty("op", out var operation) || operation.ValueKind != JsonValueKind.String) return;
        var id = idValue.GetString(); var op = operation.GetString();
        if (id is null || id.Length > 80 || op is not "import" and not "export") return;
        string? data = null, name = null;
        if (op == "export")
        {
            if (!message.TryGetProperty("data", out var encoded) || encoded.ValueKind != JsonValueKind.String) return;
            data = encoded.GetString();
            if (data is null || data.Length > MaximumFileBytes * 4 / 3 + 8) { FileResult(id, false, error: "存档超过大小限制。"); return; }
            if (message.TryGetProperty("name", out var suggested) && suggested.ValueKind == JsonValueKind.String)
                name = Path.GetFileName(suggested.GetString());
        }
        if (fileDialogOpen) { FileResult(id, false, error: "另一个文件窗口仍在使用。"); return; }
        fileDialogOpen = true;
        Dispatcher.BeginInvoke(() => PerformFileRequest(id, op, data, name));
    }

    private void PerformFileRequest(string id, string operation, string? data, string? suggestedName)
    {
        try
        {
            string? path;
            if (testMode)
            {
                if (testCancelFile) { testCancelFile = false; testFileName = null; FileResult(id, true, cancelled: true); return; }
                var folder = Path.Combine(profile, "downloads"); Directory.CreateDirectory(folder);
                path = Path.Combine(folder, testFileName ?? (operation == "export" ? suggestedName ?? "BALANCE.bal" : "import.bal"));
                testFileName = null;
            }
            else if (operation == "export")
            {
                var dialog = new SaveFileDialog { Title = "导出 BALANCE 存档", FileName = suggestedName ?? "BALANCE.bal",
                    DefaultExt = ".bal", AddExtension = true, Filter = "BALANCE 存档 (*.bal)|*.bal", OverwritePrompt = true };
                path = dialog.ShowDialog(this) == true ? dialog.FileName : null;
            }
            else
            {
                var dialog = new OpenFileDialog { Title = "导入 BALANCE 存档", CheckFileExists = true,
                    Filter = "BALANCE 存档 (*.bal)|*.bal|所有文件 (*.*)|*.*" };
                path = dialog.ShowDialog(this) == true ? dialog.FileName : null;
            }
            if (path is null) { FileResult(id, true, cancelled: true); return; }
            if (operation == "import")
            {
                var info = new FileInfo(path);
                if (info.Length > MaximumFileBytes) throw new IOException("存档超过大小限制。");
                var bytes = File.ReadAllBytes(path);
                FileResult(id, true, name: info.Name, data: Convert.ToBase64String(bytes));
            }
            else
            {
                var bytes = Convert.FromBase64String(data!);
                if (bytes.Length > MaximumFileBytes) throw new IOException("存档超过大小限制。");
                var temporary = path + "." + Guid.NewGuid().ToString("N") + ".tmp";
                try
                {
                    using (var file = new FileStream(temporary, FileMode.CreateNew, FileAccess.Write, FileShare.None))
                    { file.Write(bytes); file.Flush(true); }
                    File.Move(temporary, path, true);
                }
                finally { if (File.Exists(temporary)) File.Delete(temporary); }
                FileResult(id, true, name: Path.GetFileName(path));
            }
        }
        catch (Exception error) when (error is IOException or UnauthorizedAccessException or FormatException or ArgumentException)
        { FileResult(id, false, error: error.Message); }
        finally { fileDialogOpen = false; }
    }

    private void FileResult(string id, bool ok, bool cancelled = false, string? name = null, string? data = null, string? error = null)
    {
        view.CoreWebView2.PostWebMessageAsJson(JsonSerializer.Serialize(new { type = "balance-file-result", id, ok, cancelled, name, data, error }));
    }
}
