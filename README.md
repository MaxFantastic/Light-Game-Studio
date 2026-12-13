# LIGHT GAME STUDIO

**Small games. Sharp feel.**

一个独立游戏开发空间：每个项目独立成篇，能运行、能验证、能持续迭代。<br>
仓库以游戏为单位组织，不把所有原型堆在一个工程里。

[游戏目录](games/) · [制作手册](docs/studio-handbook.md) · [新增游戏](docs/adding-a-game.md)

---

## Games

### 01 · AIMFORGE / 准星计划

[![AIMFORGE 训练场](https://raw.githubusercontent.com/MaxFantastic/Light-Game-Studio/main/games/aimforge/docs/screenshots/06-gameplay-dark.png)](games/aimforge/README.md)

一款 Aim Lab 风格的**第一人称瞄准训练游戏**。在霓虹训练舱里完成六种短局科目，把甩枪、微调和跟枪变成可复盘的分数与段位。

| 项目 | 信息 |
| --- | --- |
| 类型 | FPS / 瞄准训练 |
| 引擎 | Godot 4.7.2 · Forward+ |
| 平台 | Windows 10 / 11 x64 |
| 版本 | `1.0.0` |
| 状态 | 可玩 / 持续打磨 |

- 六种科目：GRIDSHOT、MICROSHOT、FLICKSHOT、MOTIONSHOT、TRACKSHOT、REACTSHOT
- 分层合成音效、核心命中反馈、镜头冲击与连击系统
- 暗色霓虹 / 亮色日光双训练舱
- 三种鼠标加速度曲线、准星自定义、独立 PB 与段位

[项目说明](games/aimforge/README.md) · [源码](games/aimforge/) · [启动脚本](games/aimforge/PlayAimForge.cmd)

| 暗色霓虹 | 亮色日光 |
| --- | --- |
| ![AIMFORGE 暗色](https://raw.githubusercontent.com/MaxFantastic/Light-Game-Studio/main/games/aimforge/docs/screenshots/06-gameplay-dark.png) | ![AIMFORGE 亮色](games/aimforge/docs/screenshots/10-gameplay-light.png) |

---

### 02 · BALANCE / 余额

[![BALANCE 白天界面](https://raw.githubusercontent.com/MaxFantastic/Light-Game-Studio/main/games/balance/docs/screenshots/01-gameplay-day.png)](games/balance/README.md)

一款经济危机背景下的**极简主义文字经济模拟游戏**。从失业后的食物、房租与求职起步，经历生存、过渡到第二阶段上班族生活，在工作绩效、住房保险、物价通胀与证券交易中重建个人财务秩序。

| 项目 | 信息 |
| --- | --- |
| 类型 | 文字模拟 / 经济生存 |
| 技术栈 | HTML / CSS / ES Modules + .NET 10 WPF WebView2 |
| 平台 | Windows 10 / 11 x64 |
| 版本 | `1.4.9` |
| 状态 | 可玩 / 持续迭代 |

- 五阶段成长状态机：生存 → 过渡 → 第二阶段上班族，统筹健康、精力、饱腹与压力
- 城市证券交易所：6 家虚构公司、独立持久化随机行情、按分记账与买卖手续费、市值与生活现金隔离
- 工业风亮色设计搭配四时段昼夜主题、自定义本地壁纸与游戏内分级圆角
- 支持 `.bal` 压缩校验导入/导出、原生音乐盒与可选开发者修改器

[项目说明](games/balance/README.md) · [源码](games/balance/) · [下载安装包 (Release)](https://github.com/MaxFantastic/Light-Game-Studio/releases/tag/balance-v1.4.9)

| 夜晚主题 | 城市证券交易所 |
| --- | --- |
| ![BALANCE 夜晚](https://raw.githubusercontent.com/MaxFantastic/Light-Game-Studio/main/games/balance/docs/screenshots/02-gameplay-night.png) | ![BALANCE 证券交易所](https://raw.githubusercontent.com/MaxFantastic/Light-Game-Studio/main/games/balance/docs/screenshots/03-stock-exchange.png) |

---

### 03 · NEON CITY 2089 / 霓虹之城 2089

[![夜市逃亡](games/neon-city/docs/screenshots/escape-street.png)](games/neon-city/README.md)

**末班天梯**中，七号带着旧城居民名册躲进霓光夜市。搜集材料，制作道具，避开巡逻机，带着两段接驳坐标前往霓虹塔顶。

| 项目 | 信息 |
| --- | --- |
| 类型 | 3D 潜行逃亡与自由漫游 |
| 引擎 | Godot 4.7.2 · Forward+ |
| 平台 | Windows 10 / 11 x64 |
| 版本 | `0.3.0` |
| 状态 | 可玩 |

- 进入七栋剧情建筑，沿两条调查线追查末班车。塔内抉择与三段录音共同决定结局
- 四个城区视角、两处车身特写，自由飞行和自动巡航随时切换
- 雨夜街景、实时路面倒影、环境音和无界面拍照
- 建筑、摊位、招牌、26 辆悬浮车和两列列车参与玩家碰撞

[项目说明](games/neon-city/README.md) · [源码](games/neon-city/) · [启动脚本](games/neon-city/PlayNeonCity.cmd)

| 霓光夜市 | 云端天际 |
| --- | --- |
| ![夜市](games/neon-city/docs/screenshots/market.png) | ![天际线](games/neon-city/docs/screenshots/skyline.png) |

---

### 04 · BLOCKFALL / 方块坠落

[![BLOCKFALL 训练场](https://raw.githubusercontent.com/MaxFantastic/Light-Game-Studio/main/games/blockfall/docs/screenshots/hero.png)](games/blockfall/README.md)

一款**方块像素风第一人称射击**垂直切片。硬边体素几何配 32×32 像素贴图，走跑蹲跳滑铲探头、8 种装备的射击与弹道、栓动狙击开镜、CS:GO 式压枪与急停、近战背刺、手雷与燃烧瓶，全部在运行时由脚本生成，仓库里没有任何素材文件。

| 项目 | 信息 |
| --- | --- |
| 类型 | FPS / 像素风射击 |
| 引擎 | Godot 4.7.2 · Forward+ |
| 平台 | Windows 10 / 11 x64 |
| 版本 | `0.2.0` |
| 状态 | 原型 / 射击循环可玩 |

- 8 种装备 3 个槽位：4 把主武器、1 把副武器、3 个道具，各自独立弹匣与备弹
- 打击感：trauma 震屏、按枪种变化的 FOV 冲击、枪口烟与抛壳
- 三层防卡模的角色控制器，台阶自动抬升，卡进模型 0.2 秒内自己脱困
- 60 × 100 m、10 个功能区的训练场：射击 / 移动 / 低姿 / 近身 / 狙击台 / 远距靶场 / 街区 / 垂直区 / 集装箱场

[项目说明](games/blockfall/README.md) · [源码](games/blockfall/) · [启动脚本](games/blockfall/PlayBlockfall.cmd)

| 轻机枪连发 | 栓动狙击开镜 |
| --- | --- |
| ![轻机枪](https://raw.githubusercontent.com/MaxFantastic/Light-Game-Studio/main/games/blockfall/docs/screenshots/02-lmg-fire.png) | ![狙击开镜](games/blockfall/docs/screenshots/03-sniper-scope.png) |

---

## 一座仓库，多个独立世界

```text
Light-Game-Studio/
├─ games/
│  ├─ README.md              # 游戏目录
│  ├─ aimforge/              # 01 · AIMFORGE (Godot 4.7.2)
│  │  ├─ project.godot
│  │  ├─ scenes/
│  │  ├─ scripts/
│  │  ├─ docs/screenshots/
│  │  └─ tools/
│  ├─ balance/               # 02 · BALANCE (Web + .NET 10 WebView2)
│  │  ├─ index.html
│  │  ├─ js/ & css/
│  │  ├─ desktop/
│  │  ├─ installer/
│  │  ├─ tests/
│  │  └─ docs/screenshots/
│  ├─ neon-city/             # 03 · NEON CITY 2089 (Godot 4.7.2)
│  │  ├─ project.godot
│  │  ├─ assets/ & shaders/
│  │  ├─ tools/
│  │  └─ docs/screenshots/
│  └─ blockfall/             # 04 · BLOCKFALL (Godot 4.7.2)
│     ├─ project.godot
│     ├─ scenes/ & scripts/
│     ├─ docs/ & screenshots/
│     └─ tools/
├─ docs/
│  ├─ README.md              # 文档索引
│  ├─ studio-handbook.md     # 目录、命名、版本与提交规范
│  ├─ adding-a-game.md       # 新增游戏清单
│  ├─ game-readme-template.md
│  └─ release-checklist.md
└─ README.md
```

每个 `games/<name>/` 都是一个**自包含项目**：独立工程清单、独立源码与资源、独立 README、独立验证脚本。根目录只负责工作室入口和跨项目文档，不承载游戏运行逻辑。

## 开发方式

- **先能跑，再变好**：每个项目至少有一条可重复的验证命令。
- **手感与体验优先**：核心循环、输入反馈、音效与视觉层级必须先于内容堆砌。
- **干净依赖与可控构建**：仓库只保留源码、文档与展示图；缓存、构建产物、安装包、存档和未授权外部素材不提交源码树。
- **按游戏独立发布**：每个项目独立维护版本号与 GitHub Release。

新增项目请按 [新增游戏](docs/adding-a-game.md) 的清单执行；目录和发布规范见 [制作手册](docs/studio-handbook.md)。

## 技术栈

- **Godot 4.7.2 / Forward+ · GDScript**（AIMFORGE、NEON CITY 2089、BLOCKFALL）
- **HTML / CSS / ES Modules + .NET 10 / WPF / WebView2 + Inno Setup**（BALANCE）
- **Windows 10 / 11 x64**

## 当前状态

| 项目 | 版本 | 验证 | 下一步 |
| --- | --- | --- | --- |
| AIMFORGE | 1.0.0 | `PASS 78/78` | 继续打磨手感与科目 |
| BALANCE | 1.4.9 | `19/19 逻辑 · 72/72 桌面 · 18/18 安装` | 推进后续经济自由与阶段扩展 |
| NEON CITY 2089 | 0.3.0 | `PASS 225/225` · 混音、巡航与截图 | 继续打磨室内探索与剧情 |
| BLOCKFALL | 0.2.0 | `PASS 59/59` · 54 张自动截图 | 敌人 AI、关卡流程与主菜单 |

更多项目将在完成到可玩、可验证的状态后加入 `games/`。
