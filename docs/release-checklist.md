# Release Checklist

适用于 `games/<game>/` 下的任一游戏。发布的最小单位是**一个游戏的一个版本**，不是整个仓库。

## 1. 冻结范围

- [ ] 确认本次版本要包含的功能，停止无关改动。
- [ ] 更新游戏 README 中的版本、状态、操作和已知限制。
- [ ] 确认没有未提交的调试代码、临时路径或测试开关。

## 2. 干净导入 / 构建检查

- **Godot 项目**：

```powershell
godot --headless --path games\<game> --import
```

- **Web / .NET 桌面项目**：执行干净构建命令（如 `scripts/build-desktop.ps1` 或 `dotnet build`）及静态语法检查。
- [ ] 退出码为 0，没有解析、编译或缺失依赖错误。
- [ ] 清理缓存（如 `.godot/` 或 `bin/`/`obj/`）后重新导入/构建仍能通过。
- [ ] 没有依赖本机绝对路径。

## 3. 自测与截图

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File games\<game>\tools\verify.ps1   # 或在游戏目录执行 npm test / 桌面验收
```

- [ ] 自测结果为 PASS。
- [ ] 所有截图由本次构建真实生成。
- [ ] 展示截图已复制到 `docs/screenshots/`。
- [ ] 至少检查一次完整流程：启动 → 核心玩法 → 结算/存档 → 返回或退出。

## 4. 导出 / 打包

- [ ] 导出预设或安装器脚本（如 Inno Setup `.iss`）指向正确的可执行文件名和图标。
- [ ] 输出目录在仓库外，或位于已忽略的 `build/`、`release/`。
- [ ] 资源全部嵌入或随包正确携带。
- [ ] 包内不含 `.godot/`、`node_modules/`、日志、存档或多余开发脚本。

## 5. 冒烟测试

在**干净目录**解压或通过安装程序实际安装后测试：

- [ ] 双击可执行文件或桌面快捷方式能启动。
- [ ] 窗口标题、图标正确。
- [ ] 键鼠输入、音效、暂停/菜单、全屏与返回/退出正常。
- [ ] 首次启动和已有存档启动都正常。
- [ ] 关闭后无残留进程、无明显报错弹窗。

> 发布包不是“在我机器上能跑”就够了；必须从最终交付目录或安装路径启动一次。

## 6. 文档与校验和

- [ ] 游戏 README 的截图和链接在 GitHub 上可打开。
- [ ] 发布包或 Release 说明附清晰的使用指引（面向玩家，不含开发流程）。
- [ ] 生成 `SHA256.txt`：

```powershell
Get-FileHash .\【release-artifact】 -Algorithm SHA256 |
  ForEach-Object { "$($_.Hash)  $($_.Path | Split-Path -Leaf)" } |
  Set-Content SHA256.txt
```

- [ ] 若为压缩包，仅包含运行所需文件，不嵌套多余父目录；若为安装程序，确认静默/标准安装与卸载行为符合预期。

## 7. 仓库卫生

```powershell
git status --short
git ls-files | Select-String -Pattern '\.(exe|pck|zip)$'
```

- [ ] 没有可执行文件、安装包、压缩包、缓存、存档、日志或未授权商业素材被提交。
- [ ] 截图是真实运行画面，不是编辑器截图或占位图。
- [ ] 根 README 和 `games/README.md` 的条目已更新。
- [ ] 提交信息遵循 `studio:` / `<game>:` / `docs:` 前缀。

## 8. 打标签与发布

```powershell
git tag 【game】-v【x.y.z】
git push origin main --tags
```

- [ ] 标签名使用 `<game>-v<semver>`，例如 `aimforge-v1.0.0`。
- [ ] GitHub Release 标题写清游戏名和版本。
- [ ] 二进制只作为 Release 附件，不进入源码树。
- [ ] Release notes 包含：新增、改动、修复、已知问题。

## 只在文档改动时

如果本次只改 README、截图说明或工作室文档：

- 不需要重新导出游戏。
- 仍要检查链接和图片路径。
- 提交信息使用 `docs:` 前缀。

---

[返回工作室首页](../README.md) · [新增游戏](adding-a-game.md)
