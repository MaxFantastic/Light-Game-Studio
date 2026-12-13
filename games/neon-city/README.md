# NEON CITY 2089 / 霓虹之城 2089

> 沿着雨后的凌云大道穿过夜市，钻到高架桥下看列车驶过，再飞上屋顶找一处喜欢的取景点。

**可玩** · `0.1.0` · Windows 10 / 11 x64

![凌云大道](docs/screenshots/hero.png)

## 立即开始

安装 Godot 4.7.2，并使用支持 Vulkan 的显卡。从 Godot 导入本目录的 [project.godot](project.godot)，按 F5 运行。所有游戏资源已随项目提供。

也可以把 `godot.exe` 加入 PATH，或将环境变量 `GODOT` 设为 Godot 可执行文件的完整路径，然后在本目录运行以下命令。启动器也会在本目录和上级目录的 `tools/godot-4.7.2/` 查找 Windows 版 Godot。

```powershell
.\PlayNeonCity.cmd
```

### 验证

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\tools\verify.ps1
```

可追加 `-Godot "路径"` 指定引擎。脚本会导入资源，执行 14 项飞行与碰撞测试，再启动 Vulkan 图形窗口进行短程巡航并检查实机截图。日志与截图保存在 `artifacts/`。无图形环境可追加 `-HeadlessOnly`，只检查资源导入和碰撞。

当前测试结果为 **PASS 14/14**，已验证启动、巡航和截图。

## 操作

| 输入 | 行为 |
| --- | --- |
| W A S D / Shift | 水平移动 / 加速 |
| E / Q | 升高 / 降低 |
| 按住左键拖动或使用方向键 | 环顾 |
| 鼠标滚轮 | 沿视线前进或后退 |
| 1–4 | 凌云大道、霓光夜市、空轨枢纽、云端天际 |
| 5 / 6 | 悬浮车的后侧 / 前侧视角 |
| 空格 / R | 切换自动巡航 / 返回当前区域起点 |
| F / H / M | 全屏 / 隐藏界面 / 环境音 |
| P | 将无界面截图存入系统图片文件夹 |
| Esc | 关闭面板、恢复界面、停止巡航、退出全屏或游戏 |

## 核心内容

- 四个观景点之间可以自由飞行。按空格切换到自动巡航，移动或转动视角即可接管。
- 在设置中调整画面精度、雨效、辉光、飞行速度与帧率显示。
- 玩家采用半径 0.46 米的球形碰撞体。斜碰时能贴着墙滑行，来车也会推开玩家。按 R 可脱离狭窄区域。

## 设计备注

这是一款自由探索与拍照的城市漫游游戏。26 辆悬浮车与两列列车按固定路线行驶，交通工具之间不模拟撞击或损毁。部分小装饰没有碰撞。切换观景点会直接重置位置。游戏不写入进度存档。

## 技术

Godot 4.7.2 · GDScript · Forward+ / Vulkan。默认窗口 1920 × 1080，关闭光追和垂直同步，帧率上限 240。自动画质目标为 180 帧以上，负载较高时会调整抗锯齿和渲染比例，实际表现取决于硬件。路面使用镜像相机，车身使用环境贴图。物理更新频率为 240 Hz。

楼体、车辆、标牌和环境音由项目脚本生成。MIRA 巨幕采用为本项目生成的广告插画，界面使用系统字体。游玩与验证不依赖 Node.js、浏览器或 Blender。

## 工程结构

```text
neon-city/
├─ project.godot           Godot 入口
├─ city.tscn, district.tscn 主场景与街区
├─ city.gd, hud.gd         巡航、交通与界面
├─ flight.gd               飞行和碰撞
├─ check_flight.gd         回归测试
├─ assets/                 网格、碰撞体、贴图、音频与路线
├─ shaders/                实时材质与屏幕效果
├─ tools/                  验证、模型生成与离线渲染源码
├─ docs/screenshots/       游戏实机截图
└─ artifacts/              本地输出
```

### 可选的资源重建

仅在修改生成器后使用。先保存对现有资源的手工修改，重建会覆盖同名网格、场景和贴图。需要 Node.js、npm、Chrome 与指向引擎的 `GODOT` 环境变量。请在本目录执行。

```powershell
npm ci --prefix tools
node tools/convert.mjs
& $env:GODOT --headless --path . --script res://bake.gd
& $env:GODOT --headless --path . --script res://bake_collision.gd
& $env:GODOT --headless --path . --import
& $env:GODOT --headless --path . --script res://build_scene.gd
& $env:GODOT --path . --resolution 768x768 -- --probe
& $env:GODOT --headless --path . --import
```

可选脚本 `tools/audio.mjs` 可重新合成环境音。离线渲染先运行 `to_blender.gd` 导出网格，再使用 Blender 4.5 的后台模式运行 `tools/render.py`，输出位于 `artifacts/render/`。

## 截图

| 霓光夜市 | 云端天际 |
| --- | --- |
| ![霓光夜市](docs/screenshots/market.png) | ![云端天际](docs/screenshots/skyline.png) |

[返回游戏目录](../README.md) · [工作室首页](../../README.md)
