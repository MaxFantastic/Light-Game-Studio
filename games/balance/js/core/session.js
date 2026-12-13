import {syncStockMarket} from './stock-market.js';
import {state,save,persistState,defaultState,setState} from './state.js';
import {realValue} from './utils.js';
import {syncDifficultyPicker} from '../ui/difficulty.js';
import {refs,el} from '../ui/dom.js';
import {eventQueue,showEvent} from './events.js';
import {setSelectedBatchUid} from './inventory.js';
import {log,normalize} from './common.js';
import {render} from '../ui/view.js';

// 任务领奖与阶段切换由 objectives.js 负责；保留此入口兼容旧模块调用。
export function checkGoal(){
  // 不再自动弹出旧的第一阶段结局；需要逐项领取任务奖励。
}

// 旧调用方若要求显示阶段结语，则进入正式的过渡阶段。
export function stageEnding(){
  if(state.progressPhase==="survival" && !state.ended)state.progressPhase="survival_complete";
  render();save();
}

  export function checkFail(){
    if(state.health<=0 && !state.ended){
      eventQueue.length=0;
      refs.overlay.classList.remove("show");
      state.pendingChoice=null;
      state.rentPending=false;
      state.ended=true;
      state.endingKind="failure";
      showEvent({
        kicker:"失败",
        title:"身体先撑不住了",
        text:"你被送进医院。账户余额、欠款和停掉的工作同时压了下来。第一阶段结束。",
        choices:[{label:"重新开始",effect:()=>resetGame()}]
      });
    }
  }

  export function resetGame(){
    const next=defaultState();
    syncStockMarket(next);
    // Replace storage atomically; a failed restart must preserve the old save and run.
    if(!persistState(next,[]))return false;
    window.balanceMusic?.returnToIntro();
    eventQueue.length=0;
    setSelectedBatchUid(null);
    setState(next);
    refs.overlay.classList.remove("show");
    syncDifficultyPicker();
    render();
    save();
    // 真正的新游戏会重新展示片头，避免重开后跳过“开始”按钮。
    const splash=el("introOverlay");
    splash.style.display="grid";
    splash.classList.remove("leaving");
    splash.removeAttribute("aria-hidden");
    el("introStart").disabled=false;
    el("introResume").textContent="第一阶段 · 生存 · 新游戏";
    return true;
  }
