/** 无浏览器依赖的逻辑/模块加载回归测试。用虚拟 DOM 检测循环依赖和主要规则。 */
import assert from 'node:assert/strict';

class ClassList {
  constructor(){this.flags=new Set()}
  add(...names){names.forEach(n=>this.flags.add(n))}
  remove(...names){names.forEach(n=>this.flags.delete(n))}
  contains(name){return this.flags.has(name)}
  toggle(name,on){const value=on===undefined?!this.contains(name):on;value?this.add(name):this.remove(name);return value;}
}
class Element {
  constructor(id=''){
    this.id=id;this.children=[];this.style={setProperty(name,value){this[name]=value},removeProperty(name){delete this[name]}};this.dataset={};this.classList=new ClassList();
    this._html='';this.textContent='';this.value='';this.disabled=false;
    this.paused=true;this.duration=100;this.currentTime=0;this.volume=.45;this.src='';
    this.attributes=new Map();this.events={};this.parent=null;
  }
  set innerHTML(value){this._html=String(value);this.children=[]}
  get innerHTML(){return this._html}
  append(...children){children.forEach(e=>{this.children.push(e);if(e&&typeof e==='object')e.parent=this})}
  appendChild(child){this.append(child);return child}
  remove(){if(this.parent)this.parent.children=this.parent.children.filter(c=>c!==this)}
  addEventListener(name,handler){this.events[name]=handler}
  setAttribute(name,value){this.attributes.set(name,String(value))}
  removeAttribute(name){this.attributes.delete(name);if(name==='src')this.src=''}
  getAttribute(name){return this.attributes.get(name)??null}
  querySelector(){return new Element()}
  querySelectorAll(){return []}
  load(){}
  play(){this.paused=false;this.events.play?.();return Promise.resolve()}
  pause(){this.paused=true;this.events.pause?.()}
  click(){this.onclick?.();this.events.click?.()}
  focus(){document.activeElement=this}
}
const elements=new Map();
const lookup=id=>elements.has(id)?elements.get(id):(elements.set(id,new Element(id)),elements.get(id));
globalThis.document={body:new Element('body'),getElementById:lookup,createElement:tag=>new Element(tag),addEventListener(){}};
globalThis.window={events:{},addEventListener(name,handler){this.events[name]=handler}};
const storage=new Map();
globalThis.localStorage={getItem:k=>storage.get(k)??null,setItem:(k,v)=>storage.set(k,v),removeItem:k=>storage.delete(k)};
// 导入入口，验证不存在 ES Modules 环形依赖导致的 TDZ 初始化错误。
await import('../js/main.js');
const {state,save}=await import('../js/core/state.js');
const {getDifficulty}=await import('../js/core/settings.js');
const {FOOD,JOBS}=await import('../js/data/catalog.js');
const {buyFood,workShift,takeLeave}=await import('../js/core/employment.js');
const {eatFood}=await import('../js/core/inventory.js');
const {advance,sleep}=await import('../js/core/time.js');
const {resetGame}=await import('../js/core/session.js');
const {EVENTS}=await import('../js/data/events.js');

assert.equal(state.day,1,'首日');
assert.equal(state.employed,false,'初始失业');
assert.equal(state.cash,4860,'初始现金');
assert.equal(lookup('musicTracklist').children.length,1,'音乐盒仅内置 Lullaby');
assert.equal(lookup('introStart').disabled,false,'可以点击开始');
// Music timeline: input previews without being immediately overwritten; commit seeks precisely.
const musicAudio=lookup('musicAudio'), timeline=lookup('musicProgress');
musicAudio.duration=120;musicAudio.currentTime=10;timeline.value='750';
timeline.events.pointerdown?.();timeline.events.input?.();
assert.equal(musicAudio.currentTime,10,'拖动预览时不应抢先跳转');
timeline.events.change?.();
assert.equal(musicAudio.currentTime,90,'放开时间轴会定位到75%的曲目位置');
lookup('musicBack15').events.click?.();
assert.equal(musicAudio.currentTime,75,'后退15秒按钮有效');
lookup('musicForward15').events.click?.();
assert.equal(musicAudio.currentTime,90,'快进15秒按钮有效');

const food=FOOD.find(f=>f.id==='noodle');
const cashBefore=state.cash;const healthBefore=state.health;
buyFood(food);
assert.equal(state.cash,cashBefore-food.price);
assert.equal(state.health,healthBefore,'购买不能加健康');
const batch=state.inventory.find(b=>b.foodId==='noodle');
const prev=state.hunger;
eatFood(batch.uid);
assert.equal(state.hunger,Math.min(100,prev+food.hunger));
assert.equal(state.health,healthBefore-1);

assert.equal(state.day,1);
assert.equal(sleep instanceof Function,true);
state.employed=true;state.job=JOBS[0];state.energy=100;
const day=state.day;const time=state.hour;
workShift();
assert.equal(state.lastShiftDay,day);
assert.equal(state.wageAccrued,Math.round(JOBS[0].pay*getDifficulty(state.difficulty).incomeFactor));
const afterWork=state.hour;
takeLeave();
assert.equal(state.hour,afterWork,'正式出勤后请假不得额外耗时');
workShift();
assert.equal(state.hour,afterWork,'同一天不能重复上正式班次');

state.lastShiftDay=0;state.lastLeaveDay=0;state.hour=8;state.energy=100;
takeLeave();
const afterLeave=state.hour;
workShift();
assert.equal(state.hour,afterLeave,'请假后不能上正式班次');

state.day=7;state.hour=18;state.rentDueDay=35;state.employed=false;state.job=null;
const beforeInflation=state.priceIndex;
const beforeCash=state.cash;
sleep();
assert.equal(state.day,8,'跨天');
assert(state.priceIndex>beforeInflation,'进入新周发生通胀');
assert.equal(state.cash,beforeCash,'通胀不直接扣现金');

assert.equal(EVENTS.filter(e=>e.id==='colleague').length,1,'前同事事件');
assert.match(String(EVENTS.find(e=>e.id==='colleague').choices[0].label(state)),/6.5%/);
window.balanceMusic.startFromGameGesture();
assert.equal(window.balanceMusic.debug().sourceLoaded,true,'点击开始手势能加载音乐');

save();
assert(storage.has('balance-survival-v1-2-3'));
resetGame();
const {state:resetState}=await import('../js/core/state.js');
assert.equal(resetState.employed,false);
assert.equal(resetState.day,1);
assert.equal(resetState.cash,4860);
console.log('PASS: module initialization, initial state, food, work/leave exclusivity, inflation, event data, music, save/reset');

// v1.3.1: objectives, reward idempotence, stage transition, and news reveal.
const {state:liveState,save:save131,load:load131,setState:setState131}=await import('../js/core/state.js');
const {claimTask,enterPreparation,enterStageTwo,isTaskMet,taskProgress}=await import('../js/core/objectives.js');
const {todaysNews,readNews}=await import('../js/core/news.js');
const {NEWS}=await import('../js/data/news.js');
assert.equal(liveState.progressPhase,'survival','新游戏从第一阶段开始');
assert.equal(liveState.currentTab,'home','新游戏默认房间');
assert.equal(claimTask('s_job'),false,'未就业不能领取任务');
assert.equal(claimTask('s_rent'),false,'未缴租不能领取任务');
assert.equal(isTaskMet('s_buffer'),false,'开局即使现金够多，也不能完成应急储备任务');
assert.equal(claimTask('s_buffer'),false,'没有支付过房租不能领取应急储备');
const onceCash=liveState.cash;
assert.equal(claimTask('s_buffer'),false,'未满足前置条件时不能领取奖励');
assert.equal(liveState.cash,onceCash,'重复领取不能刷钱');
assert.equal(liveState.progressPhase,'survival','未领取全部任务不能进入下一阶段');

const issues=todaysNews();
assert.equal(issues.length,3,'每日三条新闻');
assert(issues.every(x=>!x.read),'新闻默认隐藏');
assert.equal(NEWS.filter(x=>x.tone==='negative').length,24,'负面新闻 24 条');
assert.equal(NEWS.filter(x=>x.tone==='positive').length,8,'正面新闻 8 条，池中 3:1');
const stress=liveState.stress;
assert.equal(readNews(issues[0].id),true,'首次打开新闻');
assert.equal(liveState.stress-stress,issues[0].article.tone==='positive'?-4:5,'新闻仅在点击后影响压力');
assert.equal(readNews(issues[0].id),false,'同一条新闻不能重复刷压力');
assert.equal(todaysNews().filter(x=>x.read).length,1,'已读状态持久保持');
const issueIds=todaysNews().map(x=>x.id).join(',');
assert.equal(todaysNews().map(x=>x.id).join(','),issueIds,'同一天不能重新抽新闻');

liveState.employed=true;liveState.job=JOBS[0];liveState.rentPaidCount=1;
liveState.rentDueDay=100;liveState.rentPending=false;
assert.equal(isTaskMet('s_buffer'),true,'缴过房租后应急资金才可达成');
assert.equal(claimTask('s_buffer'),true,'先缴租再领取应急金');
const afterBufferReward=liveState.cash;
assert.equal(claimTask('s_buffer'),false,'应急金奖励不可重复领取');
assert.equal(liveState.cash,afterBufferReward,'重复申请不能刷取现金');
assert.equal(claimTask('s_job'),true,'工作任务奖励可以领取');
assert.equal(claimTask('s_rent'),true,'房租任务食物奖励可以领取');
assert.equal(liveState.progressPhase,'survival_complete','全部生存任务领取后解锁祝贺动画');
assert.equal(enterPreparation(),true,'点击按钮进入第二阶段预备期');
assert.equal(liveState.progressPhase,'transition');
assert.equal(taskProgress().total,3,'过渡阶段三个任务');
assert.equal(isTaskMet('p_cash'),false,'现金不足 20000 时未完成');
assert.equal(isTaskMet('p_wellbeing'),false,'健康 / 压力必须满足严格阈值');
assert.equal(claimTask('p_job'),true,'稳定职业在新阶段可以领奖');

liveState.health=95;liveState.stress=15;liveState.cash=20000;
assert.equal(isTaskMet('p_wellbeing'),false,'健康 95、压力 15 都不合格');
liveState.health=95.1;liveState.stress=14.9;
assert.equal(isTaskMet('p_wellbeing'),true,'健康 >95、压力 <15 合格');
assert.equal(claimTask('p_cash'),true,'20000 现金任务完成');
assert.equal(claimTask('p_wellbeing'),true,'身心状态任务完成');
assert.equal(liveState.progressPhase,'transition_complete','过渡目标全部完成');
assert.equal(enterPreparation(),false,'阶段不能重复晋级');
save131();
const snapshot=load131();
assert.equal(snapshot.progressPhase,'transition_complete','阶段状态存档正常');
assert.equal(snapshot.claimedTasks.p_cash,true,'领奖标识存档正常');
assert.equal(snapshot.dailyNews.filter(x=>x.read).length,1,'已读新闻存档正常');
const beforeDay=liveState.dailyNews;
liveState.day++;
assert.equal(todaysNews().length,3,'跨天生成新新闻');
assert(todaysNews().every(x=>!x.read),'跨天新新闻均未读');
assert.notEqual(liveState.dailyNews,beforeDay,'跨天替换旧新闻列表');
console.log('PASS: v1.3.1 tasks, strict phase requirements, reward idempotence, news reveal, daily refresh, persistence');
