# NEON CITY 2089 / 霓虹之城 2089

> 末班天梯即将离开霓虹塔。你手里有旧城 417 人的名册，两段接驳坐标却还留在地面。

**可玩** · `0.2.0` · Windows 10 / 11 x64

![末班天梯 · 夜市来电](docs/screenshots/escape-street.png)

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

可追加 `-Godot "路径"` 指定引擎。脚本会导入资源，执行 14 项飞行与碰撞、57 项剧情与交互、24 项步行撤离检查，再启动 Vulkan 图形窗口进行短程巡航并检查实机截图。日志与截图保存在 `artifacts/`。无图形环境可追加 `-HeadlessOnly`，执行全部逻辑测试并跳过图形巡航。

自动化测试使用独立的临时存档。选择 `--walk` 的完整路线测试从夜市连续步行至外梯，实际经历巡逻、制作、登塔和接驳流程。

## 末班天梯

你是七号，带着 417 人的名册躲进夜市。按 **E** 接听阿岚的通讯。先拿脚边蓝灯箱里的电路板，再找夜市的金色终端。两处坐标的读取顺序由你决定。

| 操作 | 按键 |
| --- | --- |
| 步行、观察 | WASD、鼠标或方向键 |
| 疾跑、潜行 | 按住 Shift、按住 Ctrl |
| 捡起补给、操作终端、接听通讯 | E |
| 随身制作台 | C 打开，数字 1–4 或方向键选择，E 制作 |
| 使用折光披风、部署回声投影 | 关闭制作台后按 1、2 |
| 街区地图 | Tab 打开，点击补给或任务标记追踪，再点一次取消 |
| 暂停、声音、全屏 | Esc、M、F |

**选路**　凌云大道最直接，巡逻也最密。观察右上角雷达，绕到掩体背后等待警戒消退。地图上的青色虚线通往西岸维修道和东轨货巷，这些路可以绕过主街。粉色箱子里散落着三份旧城录音，全部找到会改变撤离结局。

| 道具 | 材料 | 用途 |
| --- | --- | --- |
| 回声译码器 | 电路板 ×2、电芯 ×1 | 夜市接头后解锁，可反复读取任务终端 |
| 折光披风 | 电芯 ×1、光纤 ×1 | 隐身 9 秒 |
| 回声投影 | 电路板 ×1、光纤 ×1 | 在原地吸引附近巡逻机 10 秒 |
| 撤离信标 | 电路板 ×1、电芯 ×2、光纤 ×2 | 合并两段坐标后解锁，用来呼叫接驳艇 |

**登塔**　带着信标前往霓虹塔外梯。在 144 米高的停机坪按 E 启动信标，接驳艇需要 8 秒抵达。可以先离开圆环躲避巡逻，接驳艇抵达后回到光环内登艇。想补齐录音时，在塔顶按 Esc 选择「返回塔下」。

**进度**　普通补给 48 秒后刷新。拾取、制作、消耗道具、完成任务和被捕时自动保存到 Godot 的 `user://last_lift_v1.json`。重进游戏和被捕后从安全点继续，保留背包和任务进度。重开需要二次确认，会覆盖这一个存档。

**自由漫游**　在暂停或结局菜单选择「自由漫游」，按 F2 回到逃亡进度。飞行时不推进剧情。

[街区地图](docs/screenshots/escape-map.png) · [塔顶停机坪](docs/screenshots/escape-roof.png)

## 自由漫游操作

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

## 自由漫游功能

- 四个观景点之间可以自由飞行。按空格切换到自动巡航，移动或转动视角即可接管。
- 在设置中调整画面精度、雨效、辉光、飞行速度与帧率显示。
- 玩家采用半径 0.46 米的球形碰撞体。斜碰时能贴着墙滑行，来车也会推开玩家。按 R 可脱离狭窄区域。

## 设计备注

剧情在现有开放街区进行，包含主街、可通行的支巷和塔顶。26 辆悬浮车与两列列车按固定路线行驶，交通工具之间不模拟撞击或损毁。部分小装饰没有碰撞。切换观景点会直接重置位置。自由漫游不会改动逃亡背包。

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
├─ escape.gd               剧情、巡逻、制作与存档
├─ escape_ui.gd            雷达、任务指引与菜单
├─ ward.gd                 互动模型、外梯与停机坪
├─ check_flight.gd         飞行测试
├─ check_escape.gd         逃亡流程与实机帧时测试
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
