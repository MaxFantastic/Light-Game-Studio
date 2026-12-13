using System.ComponentModel;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.Wpf;

namespace Balance.Desktop;

internal static class Program
{
    [STAThread]
    public static int Main(string[] args)
    {
        var profile = GameWindow.ResolveProfile(args);
        var profileId = Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(profile.ToUpperInvariant())));
        using var instance = new Mutex(true, @"Local\MaxFantasticGameStudio.BALANCE.Profile." + profileId, out var first);
        if (!first)
        {
            if (args.Contains("--test-mode"))
            {
                Directory.CreateDirectory(profile);
                File.WriteAllText(Path.Combine(profile, "balance-instance-blocked.json"), "{\"blocked\":true}");
            }
            else
                MessageBox.Show("游戏或存档修改器已在运行。请先保存并关闭已有窗口，再打开另一个入口，以免覆盖进度。",
                    "余额 / BALANCE", MessageBoxButton.OK, MessageBoxImage.Information);
            return 2;
        }
        // Inno Setup checks this marker before updating or uninstalling. It never kills the game.
        using var running = new Mutex(false, @"Local\MaxFantasticGameStudio.BALANCE.Running");
        var app = new Application { ShutdownMode = ShutdownMode.OnMainWindowClose };
        app.Run(new GameWindow(args));
        return 0;
    }
}

internal sealed partial class GameWindow : Window
{
    private const string Origin = "https://balance.test";
    private const string BaseTitle = "余额 / BALANCE · v1.4.9";
    private readonly WebView2 view = new();
    private readonly TextBlock status = new()
    {
        Text = "正在启动 BALANCE…",
        HorizontalAlignment = HorizontalAlignment.Center,
        VerticalAlignment = VerticalAlignment.Center,
        FontSize = 18,
        Foreground = Brushes.DarkSlateGray,
        TextWrapping = TextWrapping.Wrap,
        Margin = new Thickness(32)
    };
    private readonly string profile;
    private readonly bool testMode;
    private bool editorMode;
    private bool ready, allowClose, closing, fullScreen;
    private WindowState previousState;
    private Rect previousBounds;
    private TaskCompletionSource<bool>? pendingSave;
    private string? pendingSaveId;
    private readonly List<string> scriptErrors = [];

    internal static string ResolveProfile(string[] args)
    {
        var testProfile = args.FirstOrDefault(s => s.StartsWith("--user-data-dir="));
        return args.Contains("--test-mode") && testProfile is not null
            ? Path.GetFullPath(testProfile["--user-data-dir=".Length..]).TrimEnd(Path.DirectorySeparatorChar)
            : Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "MaxFantasticGameStudio", "BALANCE", "WebView2");
    }

    public GameWindow(string[] args)
    {
        testMode = args.Contains("--test-mode");
        editorMode = args.Contains("--devtools");
        profile = ResolveProfile(args);
        Title = editorMode ? BaseTitle + " · 存档修改器" : BaseTitle;
        Icon = System.Windows.Media.Imaging.BitmapFrame.Create(new Uri("pack://application:,,,/balance.ico"));
        Width = Math.Min(1180, SystemParameters.WorkArea.Width);
        Height = Math.Min(780, SystemParameters.WorkArea.Height);
        MinWidth = 800;
        MinHeight = 600;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        Background = new SolidColorBrush(Color.FromRgb(232, 238, 245));
        var grid = new Grid();
        grid.Children.Add(status);
        view.Visibility = Visibility.Hidden;
        grid.Children.Add(view);
        Content = grid;
        Loaded += async (_, _) => await InitializeAsync();
        Closing += OnClosing;
        Closed += (_, _) => { WriteTestStatus(true); view.Dispose(); };
    }

    private async Task InitializeAsync()
    {
        try
        {
            var content = Path.Combine(AppContext.BaseDirectory, "wwwroot");
            if (!File.Exists(Path.Combine(content, "index.html")))
                throw new FileNotFoundException("缺少 wwwroot/index.html，请重新安装游戏或保留完整桌面版目录。");
            Directory.CreateDirectory(profile);
            if (editorMode && !File.Exists(Path.Combine(content, "devtools.html")))
            {
                status.Text = "尚未安装开发者存档修改器。\n\n请重新运行 BALANCE 安装程序，勾选“开发者存档修改器”后再启动此入口。";
                WriteTestStatus();
                return;
            }
            var options = new CoreWebView2EnvironmentOptions
            {
                AdditionalBrowserArguments = testMode
                    ? "--remote-debugging-port=0 --remote-debugging-address=127.0.0.1" : ""
            };
            var environment = await CoreWebView2Environment.CreateAsync(null, profile, options);
            await view.EnsureCoreWebView2Async(environment);
            var core = view.CoreWebView2;
            core.SetVirtualHostNameToFolderMapping("balance.test", content, CoreWebView2HostResourceAccessKind.DenyCors);
            core.Settings.IsStatusBarEnabled = false;
            core.Settings.AreDefaultContextMenusEnabled = false;
            core.Settings.IsZoomControlEnabled = false;
            core.NavigationStarting += (_, e) =>
            {
                if (!Uri.TryCreate(e.Uri, UriKind.Absolute, out var uri)
                    || uri.Scheme != "https" || uri.Host != "balance.test" || uri.Port != 443)
                    e.Cancel = true;
            };
            core.NewWindowRequested += (_, e) =>
            {
                e.Handled = true;
                // The developer editor's existing Open Game button uses window.open.
                // Keep this local transition inside the same native window.
                if (editorMode && Uri.TryCreate(e.Uri, UriKind.Absolute, out var target)
                    && target.Scheme == "https" && target.Host == "balance.test" && target.Port == 443
                    && target.AbsolutePath is "/" or "/index.html")
                {
                    editorMode = false;
                    ready = false;
                    Title = BaseTitle;
                    Dispatcher.BeginInvoke(() => core.Navigate(Origin + "/index.html"));
                }
            };
            core.DownloadStarting += (_, e) =>
            {
                var deferral = e.GetDeferral();
                e.Handled = true;
                Dispatcher.BeginInvoke(() =>
                {
                    try
                    {
                        var name = Path.GetFileName(e.ResultFilePath);
                        if (testMode)
                        {
                            var directory = Path.Combine(profile, "downloads");
                            Directory.CreateDirectory(directory);
                            e.ResultFilePath = Path.Combine(directory, name);
                        }
                        else
                        {
                            var dialog = new Microsoft.Win32.SaveFileDialog
                            {
                                FileName = name, DefaultExt = ".json",
                                Filter = "JSON 存档 (*.json)|*.json|所有文件 (*.*)|*.*"
                            };
                            if (dialog.ShowDialog(this) != true) { e.Cancel = true; return; }
                            e.ResultFilePath = dialog.FileName;
                        }
                    }
                    catch (Exception) { e.Cancel = true; }
                    finally { deferral.Complete(); }
                });
            };
            core.PermissionRequested += (_, e) => e.State = CoreWebView2PermissionState.Deny;
            core.WindowCloseRequested += (_, _) => Close();
            core.WebMessageReceived += OnWebMessage;
            if (testMode)
            {
                core.GetDevToolsProtocolEventReceiver("Runtime.exceptionThrown").DevToolsProtocolEventReceived += (_, e) =>
                {
                    scriptErrors.Add(e.ParameterObjectAsJson);
                    WriteTestStatus();
                };
                await core.CallDevToolsProtocolMethodAsync("Runtime.enable", "{}");
            }
            core.ProcessFailed += (_, e) =>
            {
                if (e.ProcessFailedKind is CoreWebView2ProcessFailedKind.BrowserProcessExited
                    or CoreWebView2ProcessFailedKind.RenderProcessExited)
                {
                    ready = false;
                    view.Visibility = Visibility.Hidden;
                    status.Text = "游戏渲染进程已停止。请关闭后重新启动；此前保存的进度会保留。";
                    WriteTestStatus();
                }
            };
            view.PreviewKeyDown += async (_, e) =>
            {
                if (e.Key == Key.F11 && !e.IsRepeat)
                {
                    e.Handled = true;
                    try { await core.ExecuteScriptAsync(
                        "document.fullscreenElement ? document.exitFullscreen() : document.documentElement.requestFullscreen()"); }
                    catch (InvalidOperationException) { }
                }
            };
            // Reuse the game's existing save implementation. No browser data is imported.
            await core.AddScriptToExecuteOnDocumentCreatedAsync("""
                (() => {
                  if (window !== window.top) return;
                  // Delegate the existing game's fullscreen API calls to the WPF window.
                  // Acknowledge actual native state, rather than entering Chromium's
                  // security-controlled document fullscreen (whose reserved Esc wins over dialogs).
                  let nativeFullscreen=false, fullscreenTarget=null, sequence=0;
                  const requests=new Map();
                  const requestFullscreen=enabled=>new Promise((resolve,reject)=>{
                    const id='fullscreen-'+(++sequence);
                    const timer=setTimeout(()=>{requests.delete(id);reject(new Error('Native fullscreen timed out'));},5000);
                    requests.set(id,{resolve,reject,timer});
                    window.chrome.webview.postMessage({type:'balance-set-fullscreen',id,enabled});
                  });
                  Object.defineProperty(document,'fullscreenEnabled',{configurable:true,get:()=>true});
                  Object.defineProperty(document,'fullscreenElement',{configurable:true,get:()=>nativeFullscreen?(fullscreenTarget||document.documentElement):null});
                  Element.prototype.requestFullscreen=function(){fullscreenTarget=this;return requestFullscreen(true);};
                  document.exitFullscreen=()=>requestFullscreen(false);
                  document.addEventListener('keydown', event => {
                    if(event.repeat||!document.documentElement)return;
                    if(event.key==='F11'){
                      event.preventDefault();
                      requestFullscreen(!nativeFullscreen).catch(error=>console.warn(error));
                    }else if(event.key==='Escape'&&nativeFullscreen
                      &&!document.querySelector('#housingConfirmOverlay.open,#restartOverlay.open,#pauseOverlay.open,#wallpaperOverlay.open,#eventOverlay.show,#balImportOverlay.open,#stockTradeOverlay.open,.music-panel.open')){
                      event.preventDefault();requestFullscreen(false).catch(error=>console.warn(error));
                    }
                  },true);
                  window.chrome.webview.addEventListener('message', async event => {
                    const message = event.data;
                    if(message?.type==='balance-fullscreen-changed'){
                      const changed=nativeFullscreen!==message.enabled;
                      nativeFullscreen=message.enabled===true;
                      if(!nativeFullscreen)fullscreenTarget=null;
                      if(changed)document.dispatchEvent(new Event('fullscreenchange'));
                      const pending=requests.get(message.id);
                      if(pending){clearTimeout(pending.timer);requests.delete(message.id);pending.resolve();}
                      return;
                    }
                    if (message?.type !== 'balance-save-before-close') return;
                    let ok = false;
                    try { const game = await import('/js/core/state.js'); ok = window.balanceImportApplying === true || game.save() === true; }
                    catch (error) { console.error('Desktop save failed', error); }
                    window.chrome.webview.postMessage({type:'balance-close-save-result', id:message.id, ok});
                  });
                })();
                """);
            core.NavigationCompleted += (_, e) =>
            {
                ready = e.IsSuccess;
                view.Visibility = e.IsSuccess ? Visibility.Visible : Visibility.Hidden;
                status.Text = e.IsSuccess ? "" : "游戏页面加载失败：" + e.WebErrorStatus;
                if (e.IsSuccess) SendFullScreenState();
                WriteTestStatus();
            };
            core.Navigate(Origin + (editorMode ? "/devtools.html" : "/index.html"));
        }
        catch (Exception error)
        {
            status.Text = "无法启动余额 / BALANCE。\n\n" + error.Message
                + "\n\n本版需要 Microsoft Edge WebView2 Runtime（无需安装 Edge/Chrome 浏览器）。";
            WriteTestStatus();
        }
    }

    private void OnWebMessage(object? sender, CoreWebView2WebMessageReceivedEventArgs e)
    {
        if (!e.Source.StartsWith(Origin + "/", StringComparison.Ordinal)) return;
        try
        {
            using var json = JsonDocument.Parse(e.WebMessageAsJson);
            var message = json.RootElement;
            if (message.ValueKind != JsonValueKind.Object
                || !message.TryGetProperty("type", out var type) || type.ValueKind != JsonValueKind.String) return;
            if (type.GetString() == "balance-file-request") { HandleFileRequest(message); return; }
            if (testMode && type.GetString() == "balance-test-file-choice") { SetTestFileChoice(message); return; }
            if (type.GetString() == "balance-set-fullscreen"
                && message.TryGetProperty("id", out var requestId) && requestId.ValueKind == JsonValueKind.String
                && message.TryGetProperty("enabled", out var enabled) && enabled.ValueKind is JsonValueKind.True or JsonValueKind.False)
            {
                SetFullScreen(enabled.GetBoolean());
                SendFullScreenState(requestId.GetString());
            }
            else if (type.GetString() == "balance-close-save-result"
                && message.TryGetProperty("id", out var id) && id.ValueKind == JsonValueKind.String
                && id.GetString() == pendingSaveId
                && message.TryGetProperty("ok", out var ok) && ok.ValueKind is JsonValueKind.True or JsonValueKind.False)
                pendingSave?.TrySetResult(ok.GetBoolean());
            else if (type.GetString() == "balance-request-close" && !editorMode)
                Close();
            else if (testMode && type.GetString() == "balance-test-close")
                Close();
            else if (testMode && type.GetString() == "balance-test-window"
                && message.TryGetProperty("action", out var action) && action.ValueKind == JsonValueKind.String)
            {
                switch (action.GetString())
                {
                    case "resize": WindowState = WindowState.Normal; Width = 900; Height = 650; break;
                    case "maximize": WindowState = WindowState.Maximized; break;
                    case "minimize": WindowState = WindowState.Minimized; break;
                    case "restore": WindowState = WindowState.Normal; break;
                }
                Dispatcher.BeginInvoke(() => WriteTestStatus());
            }
        }
        catch (JsonException) { }
        catch (KeyNotFoundException) { }
    }

    private async void OnClosing(object? sender, CancelEventArgs e)
    {
        if (fileDialogOpen) { e.Cancel = true; return; }
        if (allowClose || !ready || editorMode) return;
        e.Cancel = true;
        if (closing) return;
        closing = true;
        try
        {
            pendingSaveId = Guid.NewGuid().ToString("N");
            pendingSave = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously);
            view.CoreWebView2.PostWebMessageAsJson(JsonSerializer.Serialize(new
                { type = "balance-save-before-close", id = pendingSaveId }));
            if (!await pendingSave.Task.WaitAsync(TimeSpan.FromSeconds(8)))
                throw new IOException("游戏保存失败");
            allowClose = true;
            Close();
        }
        catch
        {
            Title = BaseTitle + " · 保存失败，窗口已保留，请在游戏菜单中重试";
            WriteTestStatus(saveFailed: true);
            try
            {
                await view.CoreWebView2.ExecuteScriptAsync("""
                    (() => {
                      const overlay=document.getElementById('pauseOverlay');
                      if(overlay&&!overlay.classList.contains('open'))document.getElementById('pauseMenuBtn')?.click();
                      const quit=document.getElementById('pauseQuit');
                      if(quit){
                        quit.disabled=false;
                        quit.innerHTML='<span class="pause-btn-icon" aria-hidden="true">⏻</span><span class="pause-btn-label">保存并退出</span>';
                      }
                      const message=document.getElementById('pauseSaveMessage');
                      if(message)message.textContent='保存失败或保存超时，窗口已保留，请稍后重试。';
                    })();
                    """);
            }
            catch (Exception) { /* The renderer might have stopped responding. Keep the native window. */ }
        }
        finally { closing = false; pendingSave = null; pendingSaveId = null; }
    }

    private void SetFullScreen(bool enabled)
    {
        if (fullScreen == enabled) return;
        fullScreen = enabled;
        if (enabled)
        {
            previousState = WindowState;
            previousBounds = WindowState == WindowState.Normal ? new Rect(Left, Top, Width, Height) : RestoreBounds;
            WindowState = WindowState.Normal;
            WindowStyle = WindowStyle.None;
            ResizeMode = ResizeMode.NoResize;
            WindowState = WindowState.Maximized;
        }
        else
        {
            WindowState = WindowState.Normal;
            WindowStyle = WindowStyle.SingleBorderWindow;
            ResizeMode = ResizeMode.CanResize;
            Left = previousBounds.Left; Top = previousBounds.Top;
            Width = previousBounds.Width; Height = previousBounds.Height;
            WindowState = previousState;
        }
        WriteTestStatus();
    }

    private void SendFullScreenState(string? id = null) => view.CoreWebView2.PostWebMessageAsJson(
        JsonSerializer.Serialize(new { type = "balance-fullscreen-changed", enabled = fullScreen, id }));

    private void WriteTestStatus(bool closed = false, bool saveFailed = false)
    {
        if (!testMode) return;
        try
        {
            File.WriteAllText(Path.Combine(profile, "balance-host.json"), JsonSerializer.Serialize(new
            {
                ready, fullScreen, closed, saveFailed, width = ActualWidth, height = ActualHeight,
                runtime = view.CoreWebView2?.Environment.BrowserVersionString,
                processId = Environment.ProcessId, profile, title = Title, statusText = status.Text,
                windowState = WindowState.ToString(), windowStyle = WindowStyle.ToString(), scriptErrors
            }));
        }
        catch (IOException) { }
    }
}
