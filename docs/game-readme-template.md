# Game README Template

复制到 `games/<game>/README.md`，替换所有【】内容。删除不适用的段落，不要保留空占位符。

---

# 【GAME TITLE】 / 【中文名】

> 【一句话说明：玩家是谁、做什么、为什么好玩。】

**状态：** 【可玩 / 原型 / 开发中】 · **版本：** `0.1.0` · **平台：** 【Windows 10/11 x64】

![【游戏标题】主视觉](docs/screenshots/hero.png)

## 立即开始

### 要求

- 【运行环境 / 引擎版本，如 Godot 4.7.2 或 Node.js / .NET 10 SDK（仅源码运行）】
- 【Windows 10/11 x64（发布包 / 离线安装程序）】

### 运行

```powershell
.\Play.cmd   # 或 npm start / 发布版安装包入口
```

### 验证

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\verify.ps1   # 或 npm test
```

当前自测：`PASS 【N/N】`<br>
截图输出：`artifacts/`

## 操作

| 输入 | 行为 |
| --- | --- |
| 鼠标 | 【视角 / 瞄准】 |
| 左键 | 【主要动作】 |
| 右键 | 【次要动作】 |
| `R` | 【重开】 |
| `Esc` | 【暂停 / 返回】 |

## 核心内容

- 【机制一：一句说明】
- 【机制二：一句说明】
- 【机制三：一句说明】

## 设计备注

【为什么这样设计；目标手感是什么；当前已知限制。】

## 技术

- 【引擎 / 宿主与渲染方案（如 Godot 4.7.2 Forward+ 或 HTML/ES Modules + .NET 10 WPF WebView2）】
- 【主要语言（如 GDScript / JavaScript + C#）】
- 【程序化资源 / 外部依赖与素材授权说明】

## 工程结构

```text
【game-slug】/
├─ project.godot / package.json
├─ scenes/ (或 js/、css/、desktop/)
├─ docs/screenshots/
└─ tools/ (或 scripts/、tests/)
```

## 截图

| 【场景 A】 | 【场景 B】 |
| --- | --- |
| ![A](docs/screenshots/【a】.png) | ![B](docs/screenshots/【b】.png) |

---

[返回游戏目录](../../games/README.md) · [工作室首页](../../README.md)
