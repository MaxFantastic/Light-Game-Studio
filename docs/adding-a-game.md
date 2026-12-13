# Adding a Game

从空目录到可以合并进 `main` 的游戏，按下面顺序执行。

## 1. 确定名称

先定两个名字：

- **显示标题**：`AIMFORGE / 准星计划`
- **目录名**：小写 kebab-case，`aimforge`

目录名一旦发布，尽量不要改；它会进入 README 链接、截图路径和版本标签。

## 2. 建立独立项目

```powershell
New-Item -ItemType Directory -Path "games\my-game" -Force
```

在 `games/my-game/` 内初始化对应引擎或技术栈的项目（例如 Godot 项目的 `project.godot`，或 Web / .NET 桌面项目的 `package.json`、`desktop/`），确保项目清单位于 `games/my-game/` 下，而不是仓库根目录。

> 不要把新游戏直接放进另一个游戏目录，也不要让两个游戏共享同一个 `.godot/`、`node_modules/` 或构建缓存。

## 3. 补齐项目骨架

```text
games/my-game/
├─ project.godot / package.json
├─ README.md
├─ docs/screenshots/hero.png
├─ tools/verify.ps1 (或 tests/ + scripts/)
└─ artifacts/ (Godot 项目附 .gdignore)
```

最低要求：

- [ ] 项目能干净导入、启动或构建（退出码为 0）
- [ ] 有一条可重复的验证命令（如 `tools\verify.ps1` 或 `npm test`）
- [ ] README 使用 [游戏 README 模板](game-readme-template.md)
- [ ] 至少一张真实运行截图，放在 `docs/screenshots/`
- [ ] 若为 Godot 项目，`artifacts/.gdignore` 存在，验证输出不会进入资源扫描
- [ ] 没有把 `.godot/`、`node_modules/`、`.cache/`、`build/`、`release/`、可执行文件、存档或未授权第三方素材加入仓库

## 4. 检查忽略规则

仓库根 `.gitignore` 已包含通用规则（覆盖 Godot、Node、.NET/WebView2 缓存与常见构建产物）。如果新项目使用新的构建目录或存档文件名，按现有风格补一条，不要使用过于宽泛的 `*`。

```powershell
git status --short
git check-ignore -v games\my-game\.godot
```

## 5. 验证

在游戏目录运行自己的验证脚本或测试套件，至少确认：

- 导入 / 构建退出码为 0
- 自测结果为 PASS
- 截图文件真实生成
- 启动方式或安装入口可正常工作（不依赖某台机器上的绝对路径）

如果项目提供 `tools/verify.ps1` 或 `npm test`，优先使用它们，而不是在 README 里写一长串临时命令。

## 6. 更新目录

同时修改两个入口：

1. 根 `README.md` 的 **Games** 区和状态表。
2. `games/README.md` 的目录表。

新增一行，保持编号、链接和版本一致。如果游戏还没有达到可玩状态，不要提前放进目录；可以留在本地分支继续开发。

## 7. 提交

```powershell
git add games/my-game README.md games/README.md
git commit -m "my-game: initial playable"
git push origin main
```

首次可发布版本再打标签：

```powershell
git tag my-game-v0.1.0
git push origin my-game-v0.1.0
```

## 8. 发布前

按 [发布清单](release-checklist.md) 做导出和冒烟测试。不要为了“仓库看起来完整”而提交构建产物。

---

[返回工作室首页](../README.md) · [工作室手册](studio-handbook.md)
