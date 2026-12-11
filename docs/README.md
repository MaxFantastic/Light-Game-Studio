# Docs

工作室级文档。这里只放跨项目规范；某个游戏的具体说明放在 `games/<game>/README.md`。

| 文档 | 内容 |
| --- | --- |
| [工作室手册](studio-handbook.md) | 仓库结构、命名、版本、提交与质量门槛 |
| [新增游戏](adding-a-game.md) | 从建目录到发布的可执行清单 |
| [游戏 README 模板](game-readme-template.md) | 新项目 README 的统一起点 |
| [发布清单](release-checklist.md) | 导出、冒烟测试、截图和 Release 检查 |

## 页面关系

```text
README.md                 工作室入口 / 游戏陈列
└─ games/
   ├─ README.md           游戏目录
   └─ <game>/
      ├─ README.md        项目说明
      └─ docs/screenshots 展示截图
└─ docs/
   ├─ README.md           文档索引
   ├─ studio-handbook.md  跨项目规则
   ├─ adding-a-game.md    新增项目流程
   ├─ game-readme-template.md
   └─ release-checklist.md
```

---

[返回工作室首页](../README.md)
