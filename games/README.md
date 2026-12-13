# Games

这里是 Light Game Studio 的游戏目录。每个子目录都是一个**自包含的独立游戏项目**（不限引擎与技术栈），可以单独打开、运行和验证，不依赖仓库里的其他游戏。

| # | 项目 | 类型 | 引擎 / 技术栈 | 版本 | 状态 | 源码 |
| --- | --- | --- | --- | --- | --- | --- |
| 01 | [AIMFORGE / 准星计划](aimforge/README.md) | FPS 瞄准训练 | Godot 4.7.2 | `1.0.0` | 可玩 | [aimforge/](aimforge/) |
| 02 | [BALANCE / 余额](balance/README.md) | 文字经济模拟 | HTML/JS + .NET 10 WebView2 | `1.4.9` | 可玩 | [balance/](balance/) |
| 03 | [NEON CITY 2089 / 霓虹之城 2089](neon-city/README.md) | 3D 自由漫游 | Godot 4.7.2 | `0.1.0` | 可玩 | [neon-city/](neon-city/) |
| 04 | [BLOCKFALL / 方块坠落](blockfall/README.md) | 像素风 FPS | Godot 4.7.2 | `0.2.0` | 原型 | [blockfall/](blockfall/) |

## 约定

- 一个游戏一个目录，目录名使用小写 kebab-case：`games/<game-name>/`。
- 每个项目拥有自己的入口清单（如 `project.godot` 或 `package.json`）、README、截图、验证脚本和存档策略。
- 不提交 `.godot/`、`node_modules/`、构建产物、可执行文件、运行存档、验证日志或未授权第三方素材。
- 每个项目的展示截图放在自身的 `docs/screenshots/` 下。
- 新项目完成后，同步更新本页目录和仓库根 README。

## 新增游戏

请按 [新增游戏清单](../docs/adding-a-game.md) 执行；目录、命名和发布规范见 [工作室手册](../docs/studio-handbook.md)。

---

[返回工作室首页](../README.md) · [文档索引](../docs/README.md)
