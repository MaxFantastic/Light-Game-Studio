# BALANCE / 余额

> 经济危机爆发后失业，从解决食物、房租与工作开始，在稀缺资源与时间成本的博弈中重建个人秩序与资产。

**状态：** 可玩 / 持续迭代 · **版本：** `1.4.9` · **平台：** Windows 10 / 11 x64 · **技术栈：** HTML / CSS / ES Modules + .NET 10 WPF WebView2 + Inno Setup

![BALANCE 白天界面](https://raw.githubusercontent.com/MaxFantastic/Light-Game-Studio/main/games/balance/docs/screenshots/01-gameplay-day.png)

| 夜晚主题 · 四时段昼夜变化 | 城市证券交易所 · v1.4.9 |
| --- | --- |
| ![夜晚主题](docs/screenshots/02-gameplay-night.png) | ![城市证券交易所](docs/screenshots/03-stock-exchange.png) |

## 立即开始（玩家）

正式玩家版本通过 **GitHub Release 离线安装向导**交付（内置自包含 .NET 运行库与完整 WebView2 离线安装包，无需提前安装浏览器、Node.js 或 .NET SDK）：

1. 前往 [BALANCE v1.4.9 Release 页面](https://github.com/MaxFantastic/Light-Game-Studio/releases/tag/balance-v1.4.9) 下载 `BALANCE_Setup_1.4.9_Offline_x64.exe` 与 `BALANCE_Setup_1.4.9_Offline_x64.exe.sha256.txt`。
2. （可选）校验安装包 SHA-256：

   ```text
   AA88E239EF986CF67DB8F91C14014655AA45F646DEF2C583EF55F878DF3ED69B
   ```

3. 运行安装程序（可自定义安装目录、勾选安装开发者修改器及桌面快捷方式），安装完成后通过桌面或开始菜单快捷方式启动游戏。
4. 更新前请先保存并关闭游戏与修改器，沿用原安装路径覆盖安装；卸载与更新会保留个人存档、导入音乐与自定义壁纸。

## 核心玩法与特性

- **多阶段状态机**：`survival（第一阶段·生存）` → `transition（过渡期）` → `stage2（第二阶段·上班族）`，仅进入正式第二阶段后取消饱腹机制。
- **工作与生活系统**：临时工与固定岗位、请假/出勤互斥、每周绩效考核、租房/购房与维护、医疗/失业/住房保险、二手市场与物价通胀。
- **城市证券交易所（v1.4.9）**：6 家虚构公司（消费、物流、医药、能源、技术服务、地产运营），第一阶段只读观察，第二阶段开放现金买卖；独立持久化 `xorshift32` 随机数状态，按分记账、0.2% 双向手续费（最低 ¥1），市值独立于可用现金且不可自动抵扣房租。
- **工业风界面与分级圆角**：亮色未来工业风，支持清晨 / 白天 / 黄昏 / 夜晚四时段昼夜切换、自定义本地壁纸与毛玻璃调节、游戏内分级圆角（支持 `superellipse(1.25)` 连续曲率）。
- **存档与修改器**：支持 `.bal` 二进制压缩校验导出/导入（预览、备份与媒体隔离），支持可选安装开发者存档修改器（`devtools.html`）。

## 源码运行与验证（开发者）

> **音频资源说明**：为遵守公开代码仓库授权规范，原版内置曲目 `assets/music/Lullaby - Enzalla.mp3` 未包含在源码树中，详情见 [assets/music/README.md](assets/music/README.md)。游玩时可在游戏音乐盒内直接导入本地音频（存储在 IndexedDB）；如需从源码打包离线安装程序或运行 `tests/structure.mjs`，请先在本地放入合规授权音频并构建桌面端与兼容夹具。

### 开发预览与逻辑回归

```powershell
# 启动纯前端开发预览服务（默认端口 8131）
npm start

# 运行纯源码逻辑回归（13 项可直接运行，其余 6 项需先构建本地产物与放入授权音频）
# 直接可运行：smoke, stage2, devtools, console142, feature143, feature1431, feature144,
#             feature1451, feature1452, feature1453, maintenance147, feature148, feature149
# 依赖构建产物（BALANCE_v1.4.9_Standalone.html / release/）或本地 MP3：
#             structure, feature145, feature146, visual1463, daynight14631, feature147
node tests/smoke.mjs
node tests/feature149.mjs
```

### 构建桌面宿主与离线安装包（Windows x64）

```powershell
# 构建 .NET 10 + WPF + WebView2 桌面宿主
npm run build:desktop

# 生成 Inno Setup 离线安装包
npm run build:installer

# 真实桌面（WebView2）与安装器验收
npm run test:acceptance:desktop
npm run test:installer
```

## 工程结构

```text
balance/
├─ index.html              # 游戏主页面
├─ devtools.html           # 开发者存档修改器
├─ package.json            # 开发脚本与测试入口
├─ js/
│  ├─ main.js              # 启动与事件队列恢复
│  ├─ core/                # 状态、时间、就业、绩效、证券、.bal 存档等核心逻辑
│  ├─ data/                # 职业、事件、新闻、住房、保险、证券公司数据
│  ├─ ui/                  # 视图渲染、证券界面、主题、壁纸、保存管理
│  └─ music/               # 原生 HTML 音乐盒
├─ css/                    # 分层工业风样式、昼夜主题与分级圆角
├─ desktop/                # .NET 10 + WPF + WebView2 桌面宿主源码
├─ installer/              # Inno Setup 安装向导脚本与位图资源
├─ scripts/                # 开发服务器、桌面构建、安装包构建脚本
├─ tests/                  # Node 逻辑回归、桌面验收与安装器验收脚本
└─ docs/                   # 设计文档、版本发布说明与运行截图
```

---

[返回游戏目录](../../games/README.md) · [工作室首页](../../README.md)
