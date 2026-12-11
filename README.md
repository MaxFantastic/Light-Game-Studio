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

## 一座仓库，多个独立世界

```text
Light-Game-Studio/
├─ games/
│  ├─ README.md              # 游戏目录
│  └─ aimforge/              # 01 · AIMFORGE
│     ├─ project.godot
│     ├─ scenes/
│     ├─ scripts/
│     ├─ docs/screenshots/
│     └─ tools/
├─ docs/
│  ├─ README.md              # 文档索引
│  ├─ studio-handbook.md     # 目录、命名、版本与提交规范
│  ├─ adding-a-game.md       # 新增游戏清单
│  ├─ game-readme-template.md
│  └─ release-checklist.md
└─ README.md
```

每个 `games/<name>/` 都是一个**自包含项目**：独立 `project.godot`、独立场景与脚本、独立 README、独立验证脚本。根目录只负责工作室入口和跨项目文档，不承载游戏运行逻辑。

## 开发方式

- **先能跑，再变好**：每个项目至少有一条可重复的验证命令。
- **手感优先**：输入、反馈、音效和镜头必须先于内容量。
- **零外部素材优先**：能用程序化生成的场景、图标、音效，就不引入额外依赖。
- **干净发布**：仓库只保留源码、文档与展示图；缓存、构建产物、存档和日志不提交。

新增项目请按 [新增游戏](docs/adding-a-game.md) 的清单执行；目录和发布规范见 [制作手册](docs/studio-handbook.md)。

## 技术栈

- Godot 4.7.2 / Forward+
- GDScript
- Windows 10 / 11 x64

## 当前状态

| 项目 | 版本 | 验证 | 下一步 |
| --- | --- | --- | --- |
| AIMFORGE | 1.0.0 | `PASS 78/78` | 继续打磨手感与科目 |

更多项目将在完成到可玩、可验证的状态后加入 `games/`。
