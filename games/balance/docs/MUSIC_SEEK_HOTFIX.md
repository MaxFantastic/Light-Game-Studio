# BALANCE v1.4.1 — 音乐跳转 Hotfix

本补丁不改变游戏版本、存档键、资产与任务数据，仅修正音乐播放。

## 问题与修复

- 旧进度条在 `audio.currentTime = ...` 后立即调用 UI 同步，播放位置尚未改变时会回跳。
- 跳转现在保持待确认的目标位置，直到收到 `seeked` / `timeupdate` 确认，失败给出提示并重试，而不是假装成功。
- ±15 秒按钮采用同一套已确认跳转逻辑，可以连续点击叠加跳转目标。
- `scripts/serve.py` 原本不支持 MP3 的 HTTP `Range` 请求；已修复为返回 `206 Partial Content` 与 `Content-Range`，包括尾部范围请求，便于 Chrome/Edge 在音频未完整缓存时定位。
- 修复版离线单文件已重新生成，**四首 MP3 均已内嵌**。

## 测试

1. 在真实 Chromium HTMLAudioElement 中，以合成 60 秒 MP3 验证：前进15秒、拖动至75%、后退15秒，音频 currentTime 确实变化且 UI 不回弹。
2. 对原始 `Lullaby - Enzalla.mp3` 重复验证三种跳转操作：约 2秒 → 18秒 → 123秒 → 109秒，播放条跟随实际音频位置。
3. Python 服务器 100 字节区间和尾部 200 字节区间均返回 `HTTP 206`、正确 Content-Range、精确字节数。
4. `npm test` 现有游戏逻辑回归通过。

**验收边界**：测试使用真实 Chromium 媒体元素，但属于隔离的音乐盒页面；当前执行环境禁止 Chromium 直接访问完整本地游戏地址。最终 Windows 整游戏验收仍需玩家确认。

## 使用方式

- 单文件模式：直接打开 `BALANCE_v1.4.1_Music_Seek_Fixed_Standalone.html`（最便于验证，完全不依赖 CMD）。
- 模块化模式：覆盖 `js/music/player.js`、`scripts/serve.py` 后，关闭旧 CMD 并重新启动 BAT，再用 Ctrl+F5 强制刷新页面。
- 如果想最可靠地升级，解压完整修复包至新的空文件夹，再运行对应启动脚本。

