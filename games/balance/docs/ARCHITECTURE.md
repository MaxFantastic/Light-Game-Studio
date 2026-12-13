# 开发架构和扩展规范

## 一、当前架构

项目采用原生 JavaScript ES Modules，无构建工具或第三方依赖。`index.html` 加载 `js/main.js`，入口会导入音乐模块和各个游戏功能模块。

- **数据**：`js/data/`，职业/食物/临工/事件/曲库。
- **状态**：`js/core/state.js`，统一持有 `state`（ESM live binding）及保存读取。
- **经济与时间**：`js/core/settings.js`、`time.js`、`utils.js`。
- **机制**：`employment.js`、`inventory.js`、`events.js`、`session.js`。
- **渲染**：`js/ui/view.js`、`theme.js`、`notifications.js`，HTML 尽量只承载结构。
- **音频**：背景音乐 `js/music/player.js`；操作音效 `js/core/sfx.js`。

> 兼容性提示：此版本的各系统存在 ES Modules 循环导入，是对旧单文件代码低风险迁移的折中。Node 冒烟测试可检查初始化阶段的循环依赖错误。未来 v1.4 如果加入技能、证券和公司模拟，建议进一步引入事件总线与显式依赖注入，避免形成更复杂的循环依赖。

## 二、重要业务规则

1. **出勤互斥**：`lastShiftDay` / `lastLeaveDay` 必须互斥；每天最多一次正式班次。
2. **工资实际累计**：只有真正上班的收入增加 `wageAccrued`；到第 7、14、21 ... 天结算。
3. **睡眠与事件独立**：睡眠结算不调用 `maybeEvent()`；普通事件仅在白天活动后抽取，一天至多一次、隔一天冷却。
4. **通胀不扣银行卡现金**：第 8、15、22... 天更新物价指数与实际购买力显示，不直接修改 `cash`。
5. **食物按批次存储**：`inventory[]` 包含 `uid/foodId/qty/boughtDay/expiresDay`；到期当天可食，次日变质。
6. **内推概率 5%**：`data/events.js` 的同事内推事件每次独立抽样，无隐式保底。
7. **房租不能被存档绕过**：到期状态 `rentPending` 和可序列化 `pendingChoice` 在存档中恢复。
8. **事件通过队列呈现**：不能同时覆盖房租、求职通知和生活事件。

## 三、数据规范

### 新职业

```js
{
  id:'junior_editor',
  name:'初级编辑',
  pay:310,           // 未乘难度系数的基础日薪
  hours:8,          // 班次时长
  energy:20,        // 消耗的精力
  health:0,         // 健康变化
  hunger:20,        // 消耗的饱腹
  stress:8,         // 压力变化
  chance:.3,        // 基础录用概率
  category:'文职',
  desc:'工作描述'
}
```

不要复用已存在的 `id`。稀有内推岗位另有 `referralOnly:true`。

### 新事件

```js
{
  id:'broken_umbrella',
  category:'生活意外',
  cooldown:12,
  title:'雨伞坏了',
  text:'雨伞骨架折断了。',
  choices:[
    { label:'购买新伞 · ¥30', can:s=>s.cash>=30,
      effect:s=>{changeCash(-30);log('你买了一把新雨伞。');}},
    { label:'暂时不买 · 压力 +2',
      effect:s=>{s.stress+=2;log('你决定下次再说。');} }
  ]
}
```

当前事件数据是**带函数的 JavaScript**，不是 JSON；这是因为 `when`、`can`、`effect` 含有判断与修改逻辑。新版本可以把纯文本数据和效果处理进一步分离，但不要贸然把函数写进 JSON（JSON 不能保存函数）。

## 四、游戏存档

状态序列化在 `state.js` 中。保留 `state.pendingChoice` / `state.savedQueue` 结构，不能直接序列化事件回调函数。

浏览器 localStorage 按来源隔离：通过 `127.0.0.1:8000`（旧版）、`127.0.0.1:8131`（新版）和 `file://` 访问的存档可能彼此不可见。

## 五、开发验收清单

每次提交至少进行：

```bash
npm test
```

并人工验证：

- 开场、音乐播放与音量调整
- 职业投递与接受工作
- 正式工作出勤/请假互斥、薪资结算
- 商店购买、仓库食物到期与食用
- 房租到期、延期、刷新恢复
- 睡眠后不会强制随机事件
- 第 8 天起通胀与现金名义余额
- 手机宽度下的导航与音乐盒

## 六、后续 v1.4 推荐工作顺序

1. 添加 `core/skills.js`，定义技能经验、阈值和学习耗时。
2. 在 `data/catalog.js` 扩展岗位最低技能要求；简化当前 `chance` 机制，避免对技能加成叠乘出现过强影响。
3. 建立角色经验与升职机制，规范“岗位评级 → 面试 → 转岗/晋升”。
4. 新增技能状态 UI 模块，不继续让 `view.js` 无限变大。
5. 加强回归测试，覆盖新技能对求职概率和工资的影响。


## v1.3.1 新闻与任务增量架构

- `data/news.js` 是纯内容池。`core/news.js` 每个虚拟日最多生成三个新闻 ID，写入 `state.dailyNews`，每条的 `read` 状态可持久化，重复点击无效。事件正文纯展示，不调用经济规则。
- `data/objectives.js` 是纯任务清单。`core/objectives.js` 通过 `isTaskMet` 检查**实时**达成条件，并在 `claimTask` 中先写入已领奖标记再发放现金/食物，以实现幂等领取。
- `state.progressPhase` 使用稳定状态机：`survival → transition → preparation → ready`。`transition` 是真实存档状态，页面刷新后仍保留过渡动画；`ready` 代表已完成第二阶段预备任务，不代表进入尚未开发的正式第二阶段。
- `ui/view.js` 只负责呈现新闻、任务和过渡层；工作与通胀等核心逻辑继续由已有模块控制。
- **v1.4 建议**：创建 `core/skills.js`，通过任务阶段进度按需解锁新玩法，而不是重用 `stageClear` 布尔值。保持新闻系统与经济引擎解耦。

## v1.4.0 分区/商品拓展

- `js/core/stage.js` 统一判定第二阶段。
- `js/core/shopping.js` 管理咖啡和酒购买、入库、每日使用次数。
- `js/data/beverages.js` 描述商品价格和对三项状态的效果。
- `js/ui/view.js` 主导航 `switchMain`，子页面 `switchTab`。
- `css/stage2.css` 实现全宽布局、四个主页面和移动端适配。
- 现版本本地服务端口 8131，与上一版共用同源存档；旧服务器占用端口时明确报错。
