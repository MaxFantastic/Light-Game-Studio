> 当前版本为 v1.4.9，安装修订 1.4.9.1；当前安装流程与结果见 V1_4_9_RELEASE.md 和 artifacts/v1.4.9/summary.json。下文保留早期安装包历史记录。

> 当前安装包位置：各版本目录最外层。本版 `BALANCE_Setup_1.4.8_Offline_x64.exe`；升级基线从 `../BALANCE_v1.4.7/BALANCE_Setup_1.4.7_Offline_x64.exe` 读取，不复制旧版安装包到本版工程。后续历史日志中的旧路径保留原执行时的含义。

> 当前产品入口：离线 EXE 安装程序及安装后的游戏/可选修改器快捷方式。下文较早版本、预览目录和浏览器构建命令为历史验收记录；当前流程以 README.md 和 V1_4_8_RELEASE.md 为准。浏览器单文件只用于内部测试，不是交付物。

# BALANCE v1.4.7 · Windows 离线安装包

本页保留首个 v1.4.7 安装包的历史验收。当前 v1.4.8 的安装包、真实覆盖升级与全量回归结果见 `V1_4_8_RELEASE.md` 及 `artifacts/v1.4.8/summary.json`。

日期：2026-10-17。游戏版本仍为 **1.4.7**，安装器修订号为 **1.4.7.1**。

## 交付与运行方式

主交付文件：`release/installer/BALANCE_Setup_1.4.7_Offline_x64.exe`。同目录的 `.sha256.txt` 是校验文件，`build-info.json` 记录版本、大小、编译器、桌面 DLL 哈希及离线前置组件信息。玩家只需安装 EXE，无需整个开发工程。

- 使用电脑上已有的 Inno Setup 6 编译，不另外安装构建器。
- 中文标准向导和项目自制几何图标/安装插图；安装位置可选，默认仅当前用户，目标目录须有写入权限。
- 游戏本体必选，开发者存档修改器默认不选。游戏和修改器的桌面快捷方式分别选择；开始菜单提供对应入口及卸载。
- 修改器使用同一个 `BALANCE.exe --devtools`，共用 .NET/WebView2 和游戏数据；不选组件时不安装 `devtools.html`。误用参数会显示组件未安装提示。
- 安装器内含 self-contained win-x64 .NET 10 程序和微软 **Evergreen Standalone Installer**，不是在线 Bootstrapper。玩家无需 Edge/Chrome、Node、HTTP 服务或 .NET SDK。
- 已安装 WebView2 Runtime 达到 `149.0.4022.0` 时直接复用。缺少或版本不足时，安装器先提取并校验包内完整离线安装程序，再执行 `/silent /install`；复查成功后才开始复制游戏文件。失败显示错误，不覆盖游戏文件。
- WebView2 是共享运行组件，不等于依赖系统浏览器；卸载本游戏不会移除其他软件可能使用的 Runtime。
- 安装完成页只提供启动正常游戏；修改器有独立入口。

## 更新、并发与数据

稳定 AppId：`{A6279A2A-0578-4A61-92C5-20F34B8D8471}`，按当前用户登记到 Windows 卸载列表。

覆盖更新沿用之前位置、组件和快捷方式选择，可重新勾选。取消修改器会删除旧页面和入口；取消桌面快捷方式也会清理旧入口。拒绝旧安装修订覆盖新修订。改变安装位置时提示先卸载，避免留下两份安装。

宿主持有原生运行标记，安装器与卸载器在游戏运行时要求先保存并关闭，不强杀进程；既有保存失败/超时保护保持有效。同一数据目录的游戏与修改器只允许一个实例，避免互相写档；隔离验收配置仍可独立运行。

此安装修订不迁移、不重置个人数据。安装、覆盖更新、卸载都保留 `%LOCALAPPDATA%\MaxFantasticGameStudio\BALANCE\WebView2` 的进度、音乐、壁纸；卸载仅移除安装程序拥有的文件和入口。用户之前允许未来版本重置游戏进度，该授权仍有效，未来是否重置以对应版本说明为准。

## 构建与固定依赖

```powershell
.\npm.cmd run build:installer
```

入口为 `scripts/build-installer.ps1`，先使用锁定 NuGet 包重新发布桌面程序，生成独立暂存目录，再调用 ISCC。暂存目录在构建结束后校验路径并清理，不逐次积累副本。已有对应桌面构建时可以加 `-- -SkipDesktopBuild`。

项目中的 Windows PowerShell 构建入口仅对子进程使用 `-ExecutionPolicy Bypass`，不修改机器全局策略；对子进程模块路径做兼容处理，避免 PowerShell 7 的模块路径污染 Windows PowerShell 5.1。

微软运行时缓存：`.cache/installer/MicrosoftEdgeWebView2RuntimeInstallerX64.exe`。来源为微软官方完整 x64 离线链接，发布前验证：

- 文件大小：214,156,024 bytes。
- SHA-256：`0625fb5c1e75be58a164e14f95aa58a3e5badb859b3d17c952385f3e4a9ff3e8`。
- Authenticode 状态：`Valid`；签名者 `Microsoft Corporation`。
- 文件自身安装器 ProductVersion 为 `1.3.287.9`，这是安装引擎版本，不能当成 WebView2 浏览器运行时版本。

锁文件为 `installer/runtime.lock.json`。官方 Evergreen 链接会随时间变化；若重新下载的文件与锁不一致，构建会停止，须审核新版本并同步哈希后再构建。已有缓存和交付安装包可供离线使用。本轮游戏安装器自身未购买/配置 Authenticode 签名，不能把微软前置组件的签名当成游戏安装器已签名。

## 实际验收方法

```powershell
.\npm.cmd test
.\npm.cmd run test:desktop
.\npm.cmd run build:offline
.\npm.cmd run test:installer
```

安装测试先准备 **1.4.7.0 安装修订测试夹具**：

```powershell
.\npm.cmd run build:installer -- -SkipDesktopBuild -PackageVersion 1.4.7.0 -OutputDirectory .\artifacts\installer-acceptance\baseline
```

`tests/installer.mjs` 使用真实交付 EXE 的 `/VERYSILENT`、`/COMPONENTS`、`/TASKS`、`/DIR` 接口执行安装/修复/卸载，并检查实际文件、卸载注册信息和 Windows `.lnk` 目标。不是仅检查 `.iss` 文本，也不是模拟一个安装器。所有游戏交互通过实际安装后的 WPF/WebView2 程序执行。

升级对象是同样 v1.4.7 玩法的旧安装修订夹具，不冒充已发行的旧版游戏安装包。测试还故意改写安装目录的一份资源，再确认新版恢复为源码的哈希。

每次验收在 `artifacts/installer-acceptance/run-*` 中创建自己拥有的安装和数据目录。发现电脑已有该 AppId 的用户安装或同名桌面快捷方式会立即停止；不会卸载或覆盖用户实际使用的版本。最终保留日志、报告和截图，测试安装会卸载。

## 结果与证据

本机最终验收通过，结果对应最终交付安装包：

| 检查 | 结果 |
|---|---:|
| 原有 Node 逻辑回归套件 | 17/17 |
| 实际 WPF/WebView2 桌面回归 | 47/47（16 交互 + 14 系统 + 7 生命周期 + 10 基础） |
| 实际安装/覆盖更新/卸载流程 | 18/18 |
| JavaScript 脚本语法 | 69 文件，0 错误 |
| 原版/发布目录/已安装游戏的网页资源哈希 | 65/65 一致 |

安装包大小 **277,723,194 bytes（约 265 MiB）**。SHA-256：

`6F74C558A74053E861EB5C254442673C0AE6316E346C82D35BE641687149D001`

桌面 DLL SHA-256：`8C917C03FE920638EE30F9D210886A024B032D6D4AD36E8AC6AC2142B474FC96`。正式 npm 入口的最终完整重建保持该 DLL 哈希不变；安装流程复验使用了上述最终安装包。兼容离线 HTML 已重建且哈希保持原样。

真实玩家的 6 份本地存储文件、7 份 IndexedDB 文件在安装测试前后哈希一致。测试安装与卸载登记已清理；归档 45 份原生宿主记录后，删除 53 个隔离配置/复制包/构建暂存目录，剩余本轮测试进程为 0。报告中的临时配置路径因此可能已不存在，日志与截图保留。

最终结果以 `artifacts/installer-acceptance/summary.json` 和 `report.json` 为准；安装流程逐次日志、`installed-game.png`、`installed-editor.png` 位于同目录。原游戏回归证据为 `node-tests.log`、`desktop-tests.log`、`artifacts/desktop-acceptance/*/report.json` 和 `artifacts/desktop-preview/report.json`。

测试覆盖：首次安装、特殊字符目录、无修改器的提示、包内 .NET 与离线本地资源、进度保存、同配置互斥、运行中更新/卸载阻止、原路径覆盖更新、快捷方式的不同目标、拒绝降级、全部玩法资源哈希、实际修改器修改后切入游戏、组件/快捷方式增减、拒绝更新时换目录、卸载清理、保留无关文件、重装继续游戏、真实玩家存储与媒体未变化。

本轮还修复了首次安装发现的目录检查常量问题，以及构建/验收子进程在 PowerShell 5.1/7 混合环境下的模块加载和编码问题。

## 覆盖边界

- 验收机器为当前 Windows x64，WebView2 `149.0.4022.69`。其他 Windows 机器、ARM64、不同 DPI/硬件未在本轮验证。
- 已实际执行安装、覆盖更新、组件增减与卸载；原生安装向导未做人工逐页鼠标点击和整窗截图验收。当前工具未提供 Computer Use 所需的 `node_repl` 入口；没有将静默自动化描述为人工操作。
- 本机已有 WebView2，实际覆盖了检测与复用。包内完整离线前置组件经过签名、大小、哈希核验并被嵌入安装包，但没有通过卸载本机共享组件来模拟缺失；完全无 Runtime 的干净 Windows 首装仍需另一台电脑/虚拟机复核。
- WebView 网络离线仿真验证游戏本地资源和音乐；没有断开用户电脑的网络或修改 Windows 安全设置。
- 本版不含联网自动更新服务、MSI/MSIX、证书购买或商店发布；日常更新方式为运行新版安装包。
