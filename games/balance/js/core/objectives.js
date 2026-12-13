import {state,save} from './state.js';
import {OBJECTIVES} from '../data/objectives.js';
import {FOOD} from '../data/catalog.js';
import {realValue} from './utils.js';
import {changeCash,log} from './common.js';
import {addFood} from './inventory.js';
import {toast} from '../ui/notifications.js';
import {initPerformance} from './performance.js';
import {sound} from './sfx.js';
import {render} from '../ui/view.js';

export function currentTaskPhase(){
  return ['survival','survival_complete'].includes(state.progressPhase)?'survival':'preparation';
}
export function tasksForPhase(phase=currentTaskPhase()){return OBJECTIVES[phase]||[];}
export function isTaskMet(id){
  switch(id){
    case 's_job':case 'p_job':return Boolean(state.employed && state.job);
    case 's_rent':return (state.rentPaidCount||0)>=1;
    case 's_buffer':return (state.rentPaidCount||0)>=1 && realValue(Math.max(0,state.cash-(state.unpaidUtilities||0)))>=3000 && !state.rentPending && state.day<state.rentDueDay;
    case 'p_cash':return state.cash>=20000;
    case 'p_wellbeing':return state.health>95 && state.stress<15;
    default:return false;
  }
}
export function isTaskClaimed(id){return Boolean(state.claimedTasks?.[id]);}
export function taskProgress(phase=currentTaskPhase()){
  const all=tasksForPhase(phase);
  return {total:all.length,claimed:all.filter(t=>isTaskClaimed(t.id)).length,met:all.filter(t=>isTaskMet(t.id)).length};
}
export function requirementsSatisfied(phase=currentTaskPhase()){
  return tasksForPhase(phase).every(t=>isTaskClaimed(t.id)&&isTaskMet(t.id));
}
export function mayAdvancePhase(){return state.progressPhase==='survival' && requirementsSatisfied('survival');}
export function mayEnterStage2(){return state.progressPhase==='transition_complete' && requirementsSatisfied('preparation') && !state.ended && !state.rentPending;}
export function reconcileStageProgress(){
  // Called on every redraw: conditions are live; reward receipts are permanent.
  if(['survival','survival_complete'].includes(state.progressPhase)){
    const ok=requirementsSatisfied('survival');
    if(state.progressPhase==='survival'&&ok){state.progressPhase='survival_complete';state.stageClear=true;}
    if(state.progressPhase==='survival_complete'&&!ok){state.progressPhase='survival';state.stageClear=false;}
  }
  if(['transition','transition_complete'].includes(state.progressPhase)){
    const ok=requirementsSatisfied('preparation');
    if(state.progressPhase==='transition'&&ok)state.progressPhase='transition_complete';
    if(state.progressPhase==='transition_complete'&&!ok)state.progressPhase='transition';
  }
}
export function claimTask(id){
  if(state.ended||state.rentPending)return false;
  if(!['survival','transition'].includes(state.progressPhase))return false;
  const task=tasksForPhase().find(t=>t.id===id);
  if(!task||isTaskClaimed(id)||!isTaskMet(id))return false;
  state.claimedTasks ||= {};
  // Receipt permanently records rewards. Eligibility is always recalculated from live state.
  state.claimedTasks[id]=true;
  if(task.reward.cash)changeCash(task.reward.cash);
  if(task.reward.food){const food=FOOD.find(f=>f.id===task.reward.food);if(food)for(let i=0;i<(task.reward.qty||1);i++)addFood(food);}
  log(`任务「${task.title}」奖励已领取。`);
  sound('cash');toast('任务奖励已领取','good');
  if(state.progressPhase==='survival'&&requirementsSatisfied('survival')){
    state.progressPhase='survival_complete';state.stageClear=true;
    log('第一阶段任务全部完成。准备进入过渡阶段。');
  }else if(state.progressPhase==='transition'&&requirementsSatisfied('preparation')){
    state.progressPhase='transition_complete';
    log('过渡阶段任务全部完成。可以正式开始上班族生活。');
  }
  render();save();return true;
}
export function enterPreparation(){
  if(state.progressPhase!=='survival_complete')return false;
  if(!requirementsSatisfied('survival')){state.progressPhase='survival';toast('阶段条件已变化，请先重新达标。','bad');render();save();return false;}
  state.progressPhase='transition';state.currentTab='tasks';state.mainTab='social';state.sectionTabs.social='tasks';
  log('进入过渡阶段：保住工作，积累 ¥20,000，并改善身心状态。');
  save();render();return true;
}
export function enterStageTwo(){
  if(!mayEnterStage2()){
    if(state.progressPhase==='transition_complete')state.progressPhase='transition';
    toast('过渡条件已变化：请重新确认工作、现金与身体状态。','bad');render();save();return false;
  }
  if(state.wageAccrued>0){changeCash(state.wageAccrued);log('过渡期未结工资已按原工资结清。');state.wageAccrued=0;}
  initPerformance();
  state.progressPhase='stage2';state.currentTab='home';state.mainTab='home';state.sectionTabs.home='home';
  log('正式进入第二阶段 · 上班族：饮食不再单独计数，健康、精力和压力保留。');
  save();render();return true;
}
