# Studio Handbook

Light Game Studio 的跨项目约定。目标不是流程本身，而是让每个游戏（无论使用 Godot、Web/JS、.NET 桌面宿主还是其他技术栈）都能被单独打开、验证、发布，并且在项目变多之后仍然找得到。

## 1. 仓库结构

```text
Light-Game-Studio/
├─ games/
│  ├─ README.md               游戏目录
│  └─ <game>/                 一个自包含项目
│     ├─ project.godot / package.json   项目清单（按引擎/技术栈）
│     ├─ README.md
│     ├─ docs/screenshots/
│     ├─ tools/ / tests/ / scripts/
│     └─ artifacts/           本地验证输出（不纳入源码树）
├─ docs/                      工作室级文档
└─ README.md                  工作室入口
```

职责边界：

- 根目录只放工作室入口、跨项目文档和仓库级配置。
- 每个游戏的源码、场景、资源、截图、验证脚本和 README 都放在自己的 `games/<game>/` 内。
- 一个游戏不能依赖另一个游戏的文件；需要共享代码时，先确认它真的会被多个项目长期使用，再建立独立的共享目录。

## 2. 一个游戏，一个项目

每个游戏目录必须拥有：

- 自己的项目清单（如 Godot 项目的 `project.godot`，或 Web/桌面项目的 `package.json` / `.csproj`），可独立打开与运行。
- 自己的 `README.md`，说明怎么启动、怎么操作、怎么验证。
- 自己的 `docs/screenshots/`，用于展示真实运行画面。
- 自己的验证脚本或测试入口（如 `tools/verify.ps1` 或 `npm test`），至少覆盖核心逻辑自测、构建或运行检查。
- 若为 Godot 项目，保留 `artifacts/.gdignore` 让 Godot 忽略验证输出目录。

不要提交：

- `.godot/` 导入缓存、`node_modules/`、`.cache/`、`.tools/`
- `build/`、`release/`、`desktop/**/bin/`、`desktop/**/obj/`、`*.exe`、`*.pck`
- 运行存档、日志、临时截图
- 外部下载的编辑器、SDK 运行库或未确认公开分发授权的第三方音频/字体等商业素材

## 3. 命名

| 对象 | 约定 | 示例 |
| --- | --- | --- |
| 仓库显示名 | 工作室名 | Light Game Studio |
| 游戏目录 | 小写 kebab-case | `games/aimforge/` |
| 游戏标题 | 大写英文 + 中文名 | AIMFORGE / 准星计划 |
| 版本标签 | `<game>-v<semver>` | `aimforge-v1.0.0` |
| 分支 | 默认 `main` | `main` |

版本号按游戏独立维护。根仓库不设统一版本；某个游戏升级，不代表其他游戏升级。

## 4. 提交约定

提交信息使用简短前缀，方便以后按项目过滤：

```text
studio: add multi-game repository layout
aimforge: add light room theme
aimforge: tune hit feedback audio
docs: add release checklist
```

一个提交只做一件事。大规模重排（例如把项目移入 `games/`）单独提交，不和新功能混在一起。

## 5. 质量门槛

一个游戏进入 `main` 前，至少满足：

- 项目能干净导入或启动（例如 Godot 导入无脚本错误，或 Web/桌面项目可正常构建与启动）。
- 项目自带的自测 / 回归测试通过。
- 能通过项目 README 中的说明启动或安装运行。
- 至少有一张真实运行截图。
- README 与实际操作、版本、平台一致。
- 没有把缓存、构建产物、存档、密钥或未授权商业素材提交进仓库。

具体命令由每个项目的 README 定义；不要依赖某台机器上的绝对路径。

## 6. 发布

发布前按 [发布清单](release-checklist.md) 执行。原则是：**先验证，再打包；仓库只保存可复现的源材料，二进制放在 Release 附件或外部发布页。**

## 7. 新增游戏

按 [新增游戏](adding-a-game.md) 执行。完成后，根 README 和 `games/README.md` 中的目录必须同时更新。

---

[返回工作室首页](../README.md) · [文档索引](README.md)
