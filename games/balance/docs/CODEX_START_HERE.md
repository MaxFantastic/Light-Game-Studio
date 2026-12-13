# 新开发会话接手说明

当前工程：E:\Game_Dev\Codex_dev\BALANCE_v1.4.8。先阅读本工程 AGENTS.md、README.md、docs/CODEX_HANDOFF.md、docs/CODEX_REGRESSION_GUARD.md 和 docs/V1_4_8_RELEASE.md。

正式产品使用 .NET 10 + WPF + WebView2，只交付离线 EXE 安装程序，安装后通过游戏/可选修改器快捷方式运行。不要推荐归档的 VBS、浏览器 App 模式、源码 BAT 或单文件 HTML。HTML/CSS/JavaScript 是 WebView 内部资源。

先核对当前版本与用户任务；没有明确开发要求时只读审查。修改保持原玩法和平衡，同版本正常保存和继续游戏必须可靠。未来每次版本号更新前，先在 E:\Game_Dev\Codex_dev 下准备新的 BALANCE_v版本号 工程，保留前版。

逻辑回归：npm test。正式构建：npm run build:installer。真实桌面验收：npm run test:acceptance:desktop。安装验收：npm run test:installer。历史浏览器夹具仅供内部兼容检查。
