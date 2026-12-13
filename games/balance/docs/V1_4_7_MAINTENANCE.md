# BALANCE v1.4.7 维护修复与验收记录

日期：2026-10-16（Asia/Shanghai）。本次为 v1.4.7 基线维护，不增加玩法或改变平衡。

## 修改范围

- `state.js`：保存返回成功/失败；保存结果和订阅只存在内存，不写入存档。队列继续按稳定 ID 序列化。
- `save-feedback.js`、`main.js`：自动/手动保存失败有明确反馈，连续异常不刷屏，恢复后提示。保存失败不关闭窗口；离开页面时请求浏览器显示未保存警告。
- `session.js`：重开先尝试原子写入新局；写入失败时不删除旧档、不替换当前 state、不清空待处理事件。正常重开仍回到难度选择。
- `rule-text.js`、`view.js`、`employment.js`：收入、求职、通胀、内推提示取自当前难度；工资说明区分生存日历结算与第二阶段绩效周期。
- 启动器、Node/Python 服务端：当前启动标记统一 v1.4.7；VBS 文件 URL 编码 #、%、空格。Node 结构测试使用 `pathToFileURL`。
- `setup-dev.ps1`、`npm.cmd`：项目内便携 npm 12.2.0，官方归档 SHA-512 校验；TypeScript 5.8.3、Playwright 1.62.1 由 lockfile 固定。未修改系统 PATH，未添加游戏运行时依赖。
- 浏览器测试不再使用个人 Linux Chromium 路径或已删除的 v1.4.1 文件；旧 Python 入口保留为兼容包装。

## 不变约束

保留 `balance-survival-v1-2-3`、schema 1440、端口 8131、现有五步阶段、全部难度参数、任务奖励、岗位收入和概率、通胀、绩效、保险和住房计算。保留 Lullaby 原始 MP3、食品/饮品/家具、CSS 视觉和本地 IndexedDB 资产方案。旧存档无难度时仍使用 legacy；正常游玩不能切换难度。

## 验证

- `npm test`：原 16 组加维护专项，共 17 组通过。
- `npm run build:offline`：使用安装到工程的 TypeScript，生成 43 模块的独立 HTML。
- `npm run test:browser`：Windows Edge 153.0.4234.32，source/offline 共 32 项通过。
- `npm run test:browser -- --browser=chrome`：Windows Chrome 155.0.8059.40，source/offline 共 32 项通过。
- 两种浏览器均覆盖：三档新开局、legacy 与三种旧阶段迁移、领奖和阶段顺序、队列刷新恢复、存储异常/退出/重开/恢复、住房确认取消和全屏、新闻单次效果、真实 Lullaby 解码与拖动/±15 秒、IndexedDB 音乐/壁纸恢复、四时段与直角/前景对比。
- 真实截图在 `artifacts/browser/{msedge,chrome}/`，逐项结果在各自 `report.json`。固定背景层在 full-page 截图的视口外区域不代表实际滚动后背景；窗口验收另保留实际 viewport 截图。
- 扫光、像素轨迹以及系统减少动画偏好的真实浏览器回归通过。
- Edge、Chrome 原生应用窗口各 1 项通过：1180×780 启动 → 1707×1067 屏幕全屏 → 1180×780 恢复（CSS 像素）。实际路径包含 #、%、空格；另检查夜间滚动视口截图。
- 窗口测试按 VBS 正式参数直接启动浏览器，只增加隔离测试配置与本地调试连接。CDP 附加使用 noDefaults，排除了自动化默认启动方式对全屏的干扰；没有用协议强制全屏、修改游戏全屏代码或操作玩家默认浏览器配置。未通过桌面工具实际双击原 VBS。
- 重新执行便携环境安装使用 lockfile 的 `npm ci` 成功；两次离线构建字节一致，SHA-256：`EFCFEA160CB27454DDA1131AB90ED4B697106457394697B6A8D8B386280A0EB0`。
- 对照修改前完整备份，46 份规则/内容/音乐/样式文件逐字节一致；默认状态与全部迁移代码、实际就业与工资计算主体一致。
- 64 份 JS/MJS/CJS 语法检查、3 份 Python AST 检查、19 份源码/离线 CSS 对照、原 MP3/内嵌音频字节对照、Windows 脚本 ASCII/CRLF 检查通过。
- 最终一键验收：`npm run test:acceptance:windows` 返回 0；完整日志位于 `artifacts/maintenance/acceptance-windows.log`，构建与保留性证据位于同目录 JSON。

浏览器上下文/配置目录均为测试专用，不读写玩家实际浏览器配置、存档或自定义媒体。浏览器自动化验收不能覆盖所有硬件、多显示器和企业策略差异。

## 复现

Windows：先执行 `.\scripts\setup-dev.ps1`，然后使用 `.\npm.cmd` 代替下列命令中的 `npm`。

```text
npm test
npm run build:offline
npm run test:browser
npm run test:browser -- --browser=chrome
npm run test:launcher
npm run test:acceptance:windows
```

工具依据：[Playwright 浏览器支持](https://playwright.dev/docs/browsers)、[CDP 附加与 noDefaults](https://playwright.dev/docs/api/class-browsertype#browser-type-connect-over-cdp)、[npm 安装与 lockfile](https://docs.npmjs.com/cli/v11/commands/npm-install/)。
