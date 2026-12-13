# 《余额 / BALANCE》v1.4.9 · Codex 项目交接文档

> **当前版本**：**v1.4.9**（安装器修订 `1.4.9.1`，Windows x64；ARM64 明确延后）
> **交接日期**：2026-12-02
> **当前目录**：`E:\Game_Dev\Codex_dev\BALANCE_v1.4.9`（正式安装包位于根目录 [BALANCE_Setup_1.4.9_Offline_x64.exe](file:///E:/Game_Dev/Codex_dev/BALANCE_v1.4.9/BALANCE_Setup_1.4.9_Offline_x64.exe)）

> [!CAUTION]
> **开始新版本开发前必看**：按用户要求，本目录仅用于 **v1.4.9** 及其同版本修复。若开始 **v1.5.0** 或任意新版本号，必须在上一级 `E:\Game_Dev\Codex_dev\` 下新建独立的 `BALANCE_v实际版本号` 兄弟目录，不得在本目录内直接升版开发，也不要把 `BALANCE_Setup_1.4.9_Offline_x64.exe` 复制到新版本目录中。

---

## 1. 本版基线与已实现内容

1. **延续 v1.4.8 核心能力**：
   - `.NET 10 + WPF + WebView2` 桌面宿主 + `Inno Setup` 离线 x64 安装向导（游戏本体必装、开发者修改器可选、快捷方式分别勾选）。
   - `.bal` 二进制压缩导出/导入（带完整性校验、预览与备份，媒体/偏好隔离）。
   - 行动过场动画（不改数值与耗时，遵守“减少动画”设置）。
   - 从修改器进入游戏后的 `balance-request-close` 原生保存并退出握手。
2. **v1.4.9 新增系统**：
   - **城市证券交易所**（`js/data/stocks.js`、`js/core/stock-market.js`、`js/ui/stock-exchange.js`、`css/stocks149.css`）：6 家虚构公司，`stage2` 开放交易；独立持久化 `xorshift32` RNG；按分记账、0.2% 双向手续费最低 ¥1；证券市值不计入可用现金或房租自动支付；存档新增 `stockMarket.version = 1`（保留 120 日行情、12 条快讯、40 笔交易）。
   - **游戏内分级圆角**（`css/rounded149.css`）：大面板 32px（窄屏 26px）、卡片 22px（窄屏 19px）、常规按钮 14px；开场界面与开发者修改器保持原状；保留 3px 像素光点与点击流光。
3. **本机验收结果**（详见 `docs/V1_4_9_RELEASE.md` 与 `artifacts/v1.4.9/summary.json`）：
   - Node 逻辑回归 `19/19`、真实桌面检查 `72/72`、内部 HTTP/离线 `.bal` `2/2`、安装/升级/卸载/重装 `18/18`、JS 语法 0 错误。

---

## 2. 核心入口与必读文档

- **项目规范**：[上一级 AGENTS.md](file:///E:/Game_Dev/Codex_dev/AGENTS.md)、[本目录 AGENTS.md](file:///E:/Game_Dev/Codex_dev/BALANCE_v1.4.9/AGENTS.md)
- **交接与回归保护**：[docs/CODEX_HANDOFF.md](file:///E:/Game_Dev/Codex_dev/BALANCE_v1.4.9/docs/CODEX_HANDOFF.md)、[docs/CODEX_REGRESSION_GUARD.md](file:///E:/Game_Dev/Codex_dev/BALANCE_v1.4.9/docs/CODEX_REGRESSION_GUARD.md)、[docs/V1_4_9_RELEASE.md](file:///E:/Game_Dev/Codex_dev/BALANCE_v1.4.9/docs/V1_4_9_RELEASE.md)、[README.md](file:///E:/Game_Dev/Codex_dev/BALANCE_v1.4.9/README.md)
- **源码与测试**：`index.html`、`devtools.html`、`js/main.js`、`js/core/state.js`、`desktop/`、`installer/`、`tests/`

---

## 3. 常用验证与构建命令

- `npm test`：逻辑回归测试
- `npm run test:acceptance:desktop`：真实桌面（WPF/WebView2）验收
- `npm run build:installer`：生成 Inno Setup 安装包
- `npm run test:installer`：安装/升级/卸载实测
- `npm run test:acceptance:windows`：桌面 + 安装完整验收
- `release/BALANCE_WebView_Preview/BALANCE.exe`：开发调试直接预览

---

## 4. 关键红线提醒

- 阶段顺序：`survival → survival_complete → transition → transition_complete → stage2`（仅 `stage2` 移除饱腹）。
- 存档键 `balance-survival-v1-2-3`；同版本保存失败保护与重试必须有效；跨版本更新已获用户授权可覆盖旧进度。
- 禁止向用户推荐 VBS、浏览器 `--app` 模式、单文件 HTML 或 BAT 作为正式运行方式。
- 未收到具体改动要求前先做只读审查并汇报方案与风险。
