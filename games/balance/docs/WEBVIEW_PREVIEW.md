> 历史文档：当前 v1.4.8 只通过离线安装程序及安装后的游戏/可选修改器快捷方式运行。下列 VBS/BAT/浏览器操作是旧流程记录，已撤下；当前用法见项目 README.md。

# BALANCE v1.4.7 · WebView 桌面预览

本文件记录最初的 .NET + WebView2 预览交付及其基本检查。用户随后要求完成本机完整功能验收，并允许后续版本更新覆盖旧进度、无需迁移；最新范围、修复及结果以 `WEBVIEW_ACCEPTANCE.md` 为准。玩法与经济平衡保持原样。

## 启动

- 项目根目录双击 `START_BALANCE_DESKTOP.vbs`。
- 也可直接双击 `release/BALANCE_WebView_Preview/BALANCE.exe`。
- 请保留整个预览目录，DLL、运行库和 `wwwroot/` 均为程序所需。
- 旧的 `START_BALANCE_FULLSCREEN.vbs` 仍是浏览器版入口。

窗口初始 1180×780，点击游戏“开始”进入 WPF 原生全屏；游戏菜单或 F11 可切换并恢复原窗口。“保存并退出”、窗口关闭与 Alt+F4 进入原生关闭流程，保存失败会保留窗口。住房确认框的 Esc 只关闭确认框。

## 运行方式

宿主：.NET 10 + WPF，NuGet `Microsoft.Web.WebView2` 固定 1.0.4022.49。Windows x64 自包含发布附带 .NET 运行库；玩家无需安装 SDK、Node、Edge 或 Chrome 浏览器。

本次预览使用电脑已安装的 WebView2 Runtime，不捆绑 Fixed Version Runtime，不会静默安装运行时。缺少或损坏时程序显示启动错误；本机已检测到 149.0.4022.69。独立离线运行时打包、安装器及正式支持系统范围后续确定。

游戏原版 `index.html`、`js/`、`css/`、`assets/` 复制到预览包 `wwwroot/`。WebView 将 `https://balance.test/` 映射到本地文件；不访问该域名的互联网服务、不监听 HTTP 8131 端口。宿主阻止外部页面导航和新开窗口。

宿主注入的关闭消息监听器调用原有 `js/core/state.js` 的 `save()`，等待成功后关闭；超时或失败保留窗口。原游戏源码不需要添加桌面分支。宿主不提供任意文件读写桥。

## 数据与兼容性

用户数据固定放在 `%LOCALAPPDATA%\MaxFantasticGameStudio\BALANCE\WebView2`，不带版本号。游戏存档仍用原键 `balance-survival-v1-2-3` 和原 schema / 旧字段迁移代码；媒体仍在 IndexedDB。

WebView 与旧浏览器配置独立。第一次打开预览通常显示新游戏，这是本次明确不迁移旧档的预期；不会删除或覆盖原浏览器存档。WebView 预览中的新进度可以保存、退出并继续。移除工程目录不会自动删除该用户数据，但手动删除此目录会丢失预览进度与本地媒体。

开发者修改器可用 `BALANCE.exe --devtools` 打开同一数据来源；操作前关闭游戏窗口，避免在运行中覆写。其完整导入导出交互未纳入本次基本验收。

## 复现

```powershell
.\scripts\build-desktop.ps1 -Locked
.\npm.cmd test
.\npm.cmd run test:desktop:preview
```

构建需要 .NET 10 SDK，首次恢复从官方 NuGet 下载依赖，依赖锁位于 `desktop/BALANCE.Desktop/packages.lock.json`，缓存留在工程 `.cache/`。构建不会重新编写玩法源码。

基本测试启动实际 WPF EXE，以独立临时 WebView 配置检查启动、普通难度新局、全屏、休息、五主页面、内置音乐、保存、关闭失败保护、退出与重启继续。仅测试参数开启本机调试端口；正常启动不设置调试参数。报告和截图写入 `artifacts/desktop-preview/`。

## 验证记录与边界

本机 .NET SDK 10.0.402，实际 WebView2 Runtime 149.0.4022.69。锁定依赖的 Release / win-x64 / self-contained 构建成功，现有 Node 测试 17/17 通过，实际 WPF EXE 基本检查 10/10 通过，无测试捕获的 JavaScript 页面异常。新启动器为 ASCII / CRLF。

原游戏 65 个发布资源与源码逐文件 SHA-256 一致；重新构建旧离线 HTML 的 SHA-256 仍为 `EFCFEA160CB27454DDA1131AB90ED4B697106457394697B6A8D8B386280A0EB0`，游戏内容未改写。预览目录约 148 MiB（含 .NET 运行库，不含 WebView2 Runtime）。证据见 `artifacts/desktop-preview/report.json`、`verification.json`、`intro.png`、`game-window.png`。

上述 10/10 为最初基本检查的历史记录。后续已补充第二阶段、媒体、修改器、原生窗口、异常恢复及组件缺失等本机测试，以 `WEBVIEW_ACCEPTANCE.md` 中的最终报告为准。跨设备、多显示器、不同 DPI 与不同 Windows 版本仍不在本机实测范围。

不得将基本检查等同于完整功能验收，也不得将本机验收等同于所有设备的发行认证。后续以真实 WebView 桌面程序作为验收目标。
