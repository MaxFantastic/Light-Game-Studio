/** 无浏览器依赖的逻辑/模块加载回归测试。用虚拟 DOM 检测循环依赖和主要规则。 */
import assert from 'node:assert/strict';
// Deterministic ambient-event rolls: navigation tests must not be blocked by a random event popup.
Math.random=()=>0.99;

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
}
const elements=new Map();
const lookup=id=>elements.has(id)?elements.get(id):(elements.set(id,new Element(id)),elements.get(id));
globalThis.document={body:new Element('body'),getElementById:lookup,createElement:tag=>new Element(tag),addEventListener(){}};
globalThis.window={addEventListener(){}};
const storage=new Map();
globalThis.localStorage={getItem:k=>storage.get(k)??null,setItem:(k,v)=>storage.set(k,v),removeItem:k=>storage.delete(k)};
// 导入入口，验证不存在 ES Modules 环形依赖导致的 TDZ 初始化错误。
await import('../js/main.js');

const {state,save}=await import('../js/core/state.js');
const {JOBS,FOOD}=await import('../js/data/catalog.js');
const {isSecondStage}=await import('../js/core/stage.js');
const {tasksForPhase,claimTask,enterPreparation,enterStageTwo,isTaskMet,isTaskClaimed}=await import('../js/core/objectives.js');
const {buyFood,workShift}=await import('../js/core/employment.js');
const {buyBeverage,useBeverage,supplyCount,beveragesUsed,canUseBeverage}=await import('../js/core/shopping.js');
const {BEVERAGES}=await import('../js/data/beverages.js');
const {advance,sleep}=await import('../js/core/time.js');
const {switchMain,switchTab,render}=await import('../js/ui/view.js');
const {resetGame}=await import('../js/core/session.js');

assert.equal(isSecondStage(),false,'新游戏必须仍然从生存阶段开始');
assert.equal(state.mainTab,'home');
assert.equal(tasksForPhase().length,3);
let oldBalance=state.cash;
assert.equal(buyBeverage('coffee'),false,'第一阶段不允许买第二阶段商品');
assert.equal(state.cash,oldBalance);

// Simulate legitimate mission completion, using the actual claim and transition functions.
state.employed=true;state.job=JOBS[0];state.rentPaidCount=1;state.rentPending=false;state.rentDueDay=state.day+20;
assert.equal(claimTask('s_job'),true);
assert.equal(claimTask('s_rent'),true);
assert.equal(claimTask('s_buffer'),true);
assert.equal(state.progressPhase,'survival_complete');
assert.equal(isSecondStage(),false,'第一阶段祝贺页仍属生存阶段');
assert.equal(enterPreparation(),true);
assert.equal(state.progressPhase,'transition');
assert.equal(isSecondStage(),false,'过渡阶段应保留饱腹与食物');
// In transition, rewards can be claimed once but eligibility must be live.
assert.equal(claimTask('p_job'),true);
const jobReward=state.cash;
state.employed=false;state.job=null;
render();
assert.equal(isTaskMet('p_job'),false,'失业应立即取消当前工作达标状态');
assert.equal(isTaskClaimed('p_job'),true,'失业不能撤销奖励领取记录');
state.employed=true;state.job=JOBS[0];render();
assert.equal(isTaskMet('p_job'),true,'重新就业恢复当前达标状态');
assert.equal(claimTask('p_job'),false,'重新就业后无法重复领取奖励');
assert.equal(state.cash,jobReward,'重新就业不能刷取现金奖励');
state.cash=25000;state.health=97;state.stress=10;
assert.equal(claimTask('p_cash'),true);
assert.equal(claimTask('p_wellbeing'),true);
assert.equal(state.progressPhase,'transition_complete');
state.employed=false;state.job=null;render();
assert.equal(state.progressPhase,'transition','达标后失业应撤回进入第二阶段的资格');
state.employed=true;state.job=JOBS[0];render();
assert.equal(state.progressPhase,'transition_complete','再就业且其他条件仍满足，晋级资格恢复');
assert.equal(enterStageTwo(),true);
assert.equal(state.progressPhase,'stage2');
assert.equal(isSecondStage(),true);
assert.equal(state.currentTab,'home');
assert.equal(state.mainTab,'home');
render();
assert.equal(document.body.classList.contains('phase-two'),true,'正式第二阶段应该应用三属性主题');
assert.equal(lookup('gameSubtitle').textContent.includes('第二阶段'),true);
assert.equal(lookup('nav').children.length,2,'家板块应有房间和仓库两个子页');

const legacyCount=state.inventory.length;
buyFood(FOOD[0]);
assert.equal(state.inventory.length,legacyCount,'第二阶段必须下架食品并禁止购买');
state.hunger=1;
const beforeHunger=state.hunger;
state.hour=9;state.energy=100;
assert.equal(advance(1,{energy:2,hunger:14,stress:0}),true);
assert.equal(state.hunger,beforeHunger,'第二阶段时间消耗不应降低饱腹');
state.lastShiftDay=0;state.lastLeaveDay=0;state.energy=100;state.hour=8;
workShift();
assert.equal(state.hunger,beforeHunger,'第二阶段工作不会影响饱腹');
state.hour=20;state.energy=60;
sleep();
assert.equal(state.hunger,beforeHunger,'第二阶段睡眠不会造成饥饿损失');

const coffee=BEVERAGES.find(g=>g.id==='coffee');
const wine=BEVERAGES.find(g=>g.id==='wine');
const firstCash=state.cash;
assert.equal(buyBeverage('coffee'),true);
assert.equal(state.cash,firstCash-Math.round(coffee.price*state.priceIndex));
assert.equal(supplyCount(),1,'新商品进入家中仓库');
state.energy=40;state.health=80;state.stress=50;
assert.equal(useBeverage('coffee'),true);
assert.equal(state.energy,62,'咖啡提高精力');
assert.equal(state.health,79,'咖啡有健康代价');
assert.equal(state.stress,55,'咖啡增加压力');
assert.equal(state.hunger,beforeHunger,'咖啡不改变饱腹');
assert.equal(useBeverage('coffee'),false,'不能无库存使用');
assert.equal(buyBeverage('coffee'),true);
assert.equal(useBeverage('coffee'),true);
assert.equal(beveragesUsed('coffee'),2);
assert.equal(canUseBeverage('coffee'),false,'当天最多两杯咖啡');
assert.equal(buyBeverage('coffee'),true);
const stock=supplyCount();
assert.equal(useBeverage('coffee'),false,'每日使用上限不能通过再次购买绕过');
assert.equal(supplyCount(),stock,'被拒绝使用时不应该扣库存');
assert.equal(buyBeverage('wine'),true);
const winePreStress=state.stress;
assert.equal(useBeverage('wine'),true);
assert.equal(state.stress,Math.max(0,winePreStress+wine.effect.stress),'酒降低压力');
assert.equal(canUseBeverage('wine'),false);
assert.equal(state.hunger,beforeHunger);

switchMain('shop');assert.equal(state.currentTab,'market');
switchMain('city');assert.equal(state.currentTab,'city');
switchTab('work');assert.equal(state.sectionTabs.city,'work');
switchMain('social');assert.equal(state.currentTab,'phone');
switchMain('journal');assert.equal(state.currentTab,'tasks');
switchTab('history');assert.equal(state.sectionTabs.journal,'history');
switchMain('city');assert.equal(state.currentTab,'work','返回主板块应恢复上次的子标签');
switchMain('home');assert.equal(state.currentTab,'home');
switchTab('inventory');
switchMain('shop');switchMain('home');assert.equal(state.currentTab,'inventory');

save();
assert.equal(JSON.parse(localStorage.getItem('balance-survival-v1-2-3')).mainTab,'home');
assert.equal(JSON.parse(localStorage.getItem('balance-survival-v1-2-3')).supplies.length>0,true);
resetGame();
const {state:resetState}=await import('../js/core/state.js');
assert.equal(resetState.progressPhase,'survival','重开应回到第一阶段');
assert.equal(resetState.mainTab,'home');
assert.equal(resetState.supplies.length,0);
console.log('PASS: v1.4.1 transition, stage-aware hunger, five sections, shop, stock, daily limits, save/reset');
