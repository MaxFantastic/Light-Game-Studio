# v1.4.8 保存并退出修复（安装修订 1.4.8.2）

日期：2026-10-17。玩法版本保持 v1.4.8，同版本维护继续位于 E:\Game_Dev\Codex_dev\BALANCE_v1.4.8。

## 原因与复现

开发者修改器通过“打开游戏”在同一个 WPF/WebView2 窗口内导航到游戏，页面历史长度变成 2。旧菜单退出调用 window.close()，Chromium 拒绝关闭，未进入宿主的保存关闭流程，随后触发浏览器兼容提示。旧回退还直接修改菜单 DOM 而未同步菜单内部状态，并永久禁用退出按钮，造成再次开菜单仍异常。

本轮先在修复前增加真实菜单退出断言，复现进程 20 秒内没有退出；截图中的提示、historyLength=2 和 quitDisabled=true 均一致。证据为 artifacts/quit-fix/reproduction.log、reproduction-report.json、reproduction-state.json 和 reproduction.png。此前修改器验收只覆盖打开游戏，未覆盖打开后的真实菜单退出，这是之前的测试缺口。

## 修复范围

- js/main.js：桌面环境发送 balance-request-close，请求 WPF 宿主关闭，菜单显示保存中并阻止重复点击；发送异常则恢复可操作状态。浏览器兼容回退仅用于内部夹具，同步菜单状态并允许重试。
- desktop/BALANCE.Desktop/Program.cs：校验本地来源并接收游戏关闭请求，调用现有 Close → OnClosing 保存握手。保存失败或超时继续保留窗口，并恢复退出按钮供重试。
- tests/desktop-systems.mjs：修改器保存、进入游戏、真实菜单退出、原生进程正常退出、重新打开读取进度。
- tests/desktop-lifecycle.mjs：增加前端首次保存失败、宿主二次保存失败、返回后重新打开菜单、恢复写入后退出及重开验档。原有关闭超时与恢复检查继续运行。
- tests/installer.mjs：安装后的修改器 → 游戏 → 菜单退出；修订号从实际构建信息读取。
- 安装器默认修订号由 1.4.8.1 升为 1.4.8.2，保证同一游戏版本内可以明确识别覆盖更新。

运行资源对照已验收 v1.4.8 共 74 份，只修改上述 JS 退出逻辑和 C# 宿主。核心玩法与内容数据 27 份哈希不变；存档键 balance-survival-v1-2-3、schema 1440、自动存档和 .bal 格式不变，未清空玩家数据。

## 本机验证

| 检查 | 结果 |
|---|---:|
| 原有逻辑与 .bal 套件 | 18/18 |
| 真实桌面玩法 | 16/16 |
| 真实桌面系统 | 14/14 |
| 原生生命周期与故障恢复 | 8/8 |
| 桌面启动与退出 | 10/10 |
| 动画与原生 .bal 文件管理 | 12/12 |
| 桌面检查合计 | 60/60 |
| 内部 HTTP/离线 .bal 兼容 | 2/2 |
| 真实安装、覆盖更新、修复、卸载和重装 | 18/18 |
| JavaScript 语法 | 76 文件，0 错误 |
| 安装后网页资源对照源码 | 70/70 |

安装检查包括：v1.4.7 正式包作为只读基线安装到含中文、#、% 的隔离目录；升级到 1.4.8.2；安装后修改器进入游戏并菜单退出；选择/取消修改器及桌面快捷方式；阻止运行中更新/卸载和降级；卸载保留个人文件；重装读取相同进度。玩家真实 Local Storage 6 份、IndexedDB 7 份文件哈希未变。

测试使用独立配置；清理 57 个测试配置/安装目录并归档 57 份宿主记录，遗留本轮测试进程为 0。日志、截图和报告保留在 artifacts/quit-fix。安装验收通过实际安装程序静默参数执行，未逐页手点安装向导；当前电脑已安装 WebView2，未覆盖缺少 Runtime 的全新系统。

## 交付

安装包：E:\Game_Dev\Codex_dev\BALANCE_v1.4.8\BALANCE_Setup_1.4.8_Offline_x64.exe

安装修订：1.4.8.2。大小：277,733,651 bytes。

SHA-256：F97897592EACF6CF77ECB0AD0A92AD5699E5A35265E277E143DF1B63BBE26F35

桌面 DLL SHA-256：A6C4CDC9681E3EADA794005F580C5DB6CEC2CFA88AC641A3AE4175FB42357BB4

先关闭旧游戏和修改器，再运行上述安装包，沿用原安装位置覆盖更新。已有安装不会因源码或工程里的安装包更新而自动替换；完成覆盖安装后使用原快捷方式启动即可。保留 .NET 10 + WPF + WebView2、可选修改器、离线运行环境和当前版本目录布局，无需重新解压整个工程。

最新机器报告：artifacts/quit-fix/summary.json；原始输出：full-desktop-tests.log、installer-tests.log、compatibility-tests.log；源码审查：source-check.json、balance-unchanged.json。首次安装修订 1.4.8.1 的报告快照保留为 full-acceptance-before.json 和 installer-report-before.json；旧失败复现保留为单独证据，不代表最终修复结果。
