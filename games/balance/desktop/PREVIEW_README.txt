余额 / BALANCE v1.4.9 · WebView 桌面预览
MaxFantastic Game Studio

双击 BALANCE.exe 启动。请保留本目录中的 DLL、运行库和 wwwroot 文件夹，不要只复制 EXE。

本版使用 .NET 10 + WPF + WebView2，已附带 .NET 运行库；不需要 Edge/Chrome 浏览器、Node 或本地服务器。需要电脑已安装 Microsoft Edge WebView2 Runtime，本次未随包附带该组件。

首次运行是新游戏，不迁移或删除旧浏览器存档。WebView 新进度保存在：
%LOCALAPPDATA%\MaxFantasticGameStudio\BALANCE\WebView2

点击“启动游戏”进入全屏；游戏菜单可退出全屏、保存及退出。
本版保留预览命名；本机 WebView 功能验收范围、修复及结果见工程 docs/WEBVIEW_ACCEPTANCE.md。其他 Windows 设备和不同硬件的发行认证尚未覆盖。

全屏由 WPF 原生窗口管理；F11 和游戏菜单可切换全屏，住房确认框中 Esc 只取消交易。
用户已允许后续版本修正/更新覆盖旧进度，无需迁移；同一版本内仍支持正常保存与继续游戏。

源码与构建说明见工程 docs/WEBVIEW_PREVIEW.md。
