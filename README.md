# LIGHT GAME STUDIO

**Small games. Sharp feel.**

一个独立游戏开发空间，专注小型、直接、手感优先的游戏项目。每个项目在仓库内拥有独立目录、独立工程配置和独立说明。

---

## 当前项目

### 01 · AIMFORGE / 准星计划

[![AIMFORGE 训练场](aimforge/docs/screenshots/06-gameplay.png)](aimforge/README.md)

一款 Aim Lab 风格的**第一人称瞄准训练游戏**。在霓虹训练舱里完成六种短局科目，把甩枪、微调和跟枪变成可复盘的分数与段位。

- **六种训练**：GRIDSHOT、MICROSHOT、FLICKSHOT、MOTIONSHOT、TRACKSHOT、REACTSHOT
- **手感优先**：分层合成音效、命中碎片/火花/冲击光、核心命中金色反馈与镜头冲击
- **可调设置**：三种鼠标加速度曲线、FOV、目标尺寸、准星自定义
- **两种训练舱**：暗色霓虹 / 亮色日光
- **技术栈**：Godot 4.7.2 / Forward+ / GDScript / 零外部素材

| 暗色霓虹 | 亮色日光 |
| --- | --- |
| ![AIMFORGE 暗色](aimforge/docs/screenshots/06-gameplay.png) | ![AIMFORGE 亮色](aimforge/docs/screenshots/10-gameplay-light.png) |

[项目说明](aimforge/README.md) · [源码目录](aimforge/) · [启动脚本](aimforge/PlayAimForge.cmd)

---

## 仓库结构

```text
Light-Game-Studio/
  README.md                 # 工作室入口
  aimforge/                 # AIMFORGE 独立项目
    project.godot
    scenes/
    scripts/
    docs/screenshots/
    tools/
    README.md
```

每个项目目录都可以单独用 Godot 打开，不依赖仓库中的其他项目。

## 本地运行

需要 **Godot 4.7.2**（Forward+ 渲染器）。

1. 克隆仓库。
2. 用 Godot 打开 `aimforge/project.godot`，按 `F5`。
3. 或在 Windows 下双击 `aimforge/PlayAimForge.cmd`，脚本会在项目附近或 `PATH` 中查找 Godot。

自动验证：

```powershell
cd aimforge
powershell -ExecutionPolicy Bypass -File .\tools\verify.ps1
```

验证脚本会执行无头自测并生成 10 张自动截图；详细说明见 [AIMFORGE README](aimforge/README.md)。

## 说明

- 游戏资产、枪械、训练舱、准星和音效均在运行时程序化生成。
- 当前仓库以源码为主，不包含构建产物、运行存档或本地编辑器缓存。
- AIMFORGE 是单机瞄准训练器，不含联网、敌人 AI 或战术射击玩法。
