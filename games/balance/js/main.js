// 入口：初始化音乐盒、绑定按钮、恢复队列与开场。
import './music/player.js';
import {JOBS} from './data/catalog.js';
import {EVENTS} from './data/events.js';
import {state,save,HAS_V123_SAVE} from './core/state.js';
import {el,refs} from './ui/dom.js';
import {render,switchTab,switchMain,syncStageOverlay} from './ui/view.js';
import {enterPreparation,enterStageTwo} from './core/objectives.js';
import {toast} from './ui/notifications.js';
import {beep,sound} from './core/sfx.js';
import {log} from './core/common.js';
import {resetGame} from './core/session.js';
import {eventQueue,showEvent,flushEventQueue,rentEvent} from './core/events.js';
import {buildOffer,showJobOffer} from './core/employment.js';
import {initWallpaper} from './ui/wallpaper.js';
import {initViewport1453} from './ui/viewport1453.js';
import {initDifficultyPicker,confirmDifficultyOnStart} from './ui/difficulty.js';
import {initInteraction147} from './ui/interaction147.js';
import {initSaveFeedback} from './ui/save-feedback.js';
import {initPresentation} from './ui/presentation148.js';
import {initSaveManager} from './ui/save-manager.js';

function boot(){
  el("inventoryQuick").onclick=()=>switchTab("inventory");
  el("missionQuick").onclick=()=>switchTab("tasks");
  el("logTicker")?.addEventListener("click",()=>switchTab("history"));
  el("stageContinue").onclick=()=>{
    if(state.progressPhase==='survival_complete')enterPreparation();
    else if(state.progressPhase==='transition_complete')enterStageTwo();
    sound('day');syncStageOverlay();
  };
  el('primaryNav').addEventListener('click',e=>{
    const b=e.target.closest('.primary-tab');
    if(b)switchMain(b.dataset.main);
  });
  refs.nav.addEventListener("click",e=>{
    const b=e.target.closest(".sub-tab");
    if(b) switchTab(b.dataset.tab);
  });

  // v1.4.2: game saves / quitting are managed by the console-style pause menu.

  el("soundBtn").onclick=()=>{
    state.sound=!state.sound;
    el("soundBtn").textContent="音效："+(state.sound?"开":"关");
    if(state.sound)beep("soft");
    save();
  };

  el("soundBtn").textContent="音效："+(state.sound?"开":"关");
  el("introResume").textContent=HAS_V123_SAVE?`已有存档 · 第 ${state.day} 天 · 点击开始继续`:"第一阶段 · 生存 · 新游戏";
  // Preserve queued offers and random events across reload, but never duplicate a rent demand.
  const recoveredQueue=Array.isArray(state.savedQueue)?state.savedQueue:[];
  recoveredQueue.forEach(ref=>{
    if(ref.kind==="random"){
      const evt=EVENTS.find(e=>e.id===ref.id);
      if(evt){evt.saveRef={kind:"random",id:evt.id};eventQueue.push(evt);}
    }else if(ref.kind==="offer"){
      const j=JOBS.find(x=>x.id===ref.jobId);
      if(j)eventQueue.push(buildOffer(j,ref.source));
    }
  });
  // Rehydrate only decisions that can be described by stable ids; rent always has priority.
  if(state.rentPending || state.day>=state.rentDueDay){
    // Rent takes priority; do not silently lose a job offer that was already visible.
    const preRent=state.pendingChoice;
    if(preRent && preRent.kind==="offer"){
      const j=JOBS.find(job=>job.id===preRent.jobId);
      if(j)eventQueue.unshift(buildOffer(j,preRent.source));
    }else if(preRent && preRent.kind==="random"){
      const e=EVENTS.find(x=>x.id===preRent.id);
      if(e){e.saveRef={kind:"random",id:e.id};eventQueue.unshift(e);}
    }
    state.pendingChoice=null;
    rentEvent();
  }else if(state.pendingChoice){
    const pending=state.pendingChoice;
    state.pendingChoice=null;
    if(pending.kind==="random"){
      const evt=EVENTS.find(e=>e.id===pending.id);
      if(evt){evt.saveRef={kind:"random",id:evt.id};showEvent(evt);}
    }else if(pending.kind==="offer"){
      const j=JOBS.find(job=>job.id===pending.jobId);
      if(j)showJobOffer(j,pending.source||"招聘网站");
    }
  }

  if(!refs.overlay.classList.contains("show"))flushEventQueue();
  render();
  save();

  function showOpeningIfNew(){
    if(state.rentPending || refs.overlay.classList.contains("show") || state.day!==1 || state.logs.length>2)return;
    showEvent({
      kicker:"第一天",
      title:"你被解雇了",
      text:"公司在邮件里感谢你的付出。账户里还有 ¥4,860，房租 12 天后到期。冰箱里只剩三份能算作正餐的东西。",
      choices:[{label:"知道了",effect:s=>{log("第一天开始。先活过这个月。");render();}}]
    });
  }
  // 开始按钮是唯一进入点。移动端的首次音频上下文也在真实手势中解锁。
  el("introStart").onclick=()=>{
    const intro=el("introOverlay");
    confirmDifficultyOnStart();
    render(); // immediately reflect selected difficulty in the status header
    window.balanceMusic?.startFromGameGesture();
    // Browsers only allow true fullscreen inside a user gesture.
    // Do not block gameplay if the request is declined (e.g. iOS Safari).
    if(document.fullscreenEnabled && !document.fullscreenElement){
      document.documentElement.requestFullscreen?.().catch(()=>{});
    }
    sound("start");
    intro.classList.add("leaving");
    intro.setAttribute("aria-hidden","true");
    el("introStart").disabled=true;
    setTimeout(()=>{intro.style.display="none";document.body.classList.remove('is-intro');showOpeningIfNew();syncStageOverlay();},780);
  };

  window.addEventListener('beforeunload',event=>{
    if(window.balanceImportApplying)return;
    if(save())return;
    event.preventDefault();
    event.returnValue='';
  });
  initConsoleControls();
  initSaveFeedback();
  initWallpaper();
  initViewport1453();
  initDifficultyPicker();
  initInteraction147();
  initPresentation();
  initSaveManager();

}
boot();


function initConsoleControls(){
  const pause=el('pauseOverlay');
  const trigger=el('pauseMenuBtn');
  const resume=el('pauseReturn');
  const saveButton=el('pauseSave');
  const quit=el('pauseQuit');
  const fullscreen=el('pauseFullscreen');
  const restart=el('pauseReset');
  const restartOverlay=el('restartOverlay');
  const musicFloat=el('musicFloat');
  const orb=el('musicBoxBtn');
  let open=false;
  document.body.classList.add('is-intro');
  const setMenu=show=>{
    open=show;
    pause.classList.toggle('open',show);
    document.body.classList.toggle('menu-open',show);
    pause.setAttribute('aria-hidden',show?'false':'true');
    trigger.setAttribute('aria-expanded',show?'true':'false');
    if(show){window.balanceMusic?.hidePanel?.(); resume.focus();}
    else trigger.focus();
  };
  trigger.addEventListener('click',()=>setMenu(!open));
  el('pauseWallpaper').addEventListener('click',()=>setMenu(false));
  resume.addEventListener('click',()=>setMenu(false));
  pause.querySelector('.pause-shade').addEventListener('click',()=>setMenu(false));
  saveButton.addEventListener('click',()=>{
    if(!save()){sound('error');return;}
    sound('click');
    el('pauseSaveMessage').textContent=`已保存 · 第 ${state.day} 天 ${String(state.hour).padStart(2,'0')}:${String(state.minute).padStart(2,'0')}`;
    toast('游戏存档已保存','good');
  });
  fullscreen.addEventListener('click',async()=>{
    try{
      if(document.fullscreenElement)await document.exitFullscreen();
      else if(document.fullscreenEnabled)await document.documentElement.requestFullscreen();
      else throw Error('不支持全屏');
    }catch(e){toast('此浏览器不支持该全屏方式，可使用 F11 或无边框启动器。','bad');}
  });
  const updateFullscreen=()=>{const label=document.fullscreenElement?"退出全屏":"进入全屏"; fullscreen.innerHTML=`<span class="pause-btn-icon" aria-hidden="true">⛶</span><span class="pause-btn-label">${label}</span>`;};
  document.addEventListener('fullscreenchange',updateFullscreen);
  updateFullscreen();
  quit.addEventListener('click',async()=>{
    if(!save()){sound('error');return;}
    if(window.chrome?.webview?.postMessage){
      // The native host owns window lifetime, including editor -> game navigation.
      // It repeats the save handshake and keeps this menu usable if saving fails.
      quit.disabled=true;
      el('pauseSaveMessage').textContent='正在保存并退出…';
      try{window.chrome.webview.postMessage({type:'balance-request-close'});}
      catch(error){
        quit.disabled=false;
        el('pauseSaveMessage').textContent='无法关闭游戏窗口，窗口已保留，请重试。';
        sound('error');
      }
      return;
    }
    window.balanceMusic?.returnToIntro?.();
    setMenu(false);
    // In a regular tab the browser is intentionally allowed to refuse window.close().
    // This fallback is retained only for internal browser compatibility checks.
    try{window.close();}catch(e){}
    setTimeout(()=>{
      if(window.closed)return;
      setMenu(true);
      el('pauseSaveMessage').textContent='存档已保存。浏览器不允许网页自行关闭，请按 Alt + F4 或关闭窗口。';
      quit.disabled=false;quit.innerHTML=`<span class="pause-btn-icon" aria-hidden="true">✓</span><span class="pause-btn-label">存档已保存</span>`;
    },220);
  });
  const setRestart=show=>{
    restartOverlay.classList.toggle('open',show);
    restartOverlay.setAttribute('aria-hidden',show?'false':'true');
    if(show)el('restartCancel').focus();
    else restart.focus();
  };
  restart.addEventListener('click',()=>setRestart(true));
  el('restartCancel').addEventListener('click',()=>setRestart(false));
  el('restartConfirm').addEventListener('click',()=>{
    if(!resetGame()){sound('error');return;}
    setRestart(false);setMenu(false);toast('已开始新游戏','good');
  });
  document.addEventListener('keydown',e=>{
    if(e.key==='Escape' && restartOverlay.classList.contains('open')){e.stopPropagation();setRestart(false);return;}
    if(e.key==='Escape' && open){e.stopPropagation();setMenu(false);}
  });

  // Floating music shortcut. Snap to the nearest screen edge and remember Y.
  const FLOAT_KEY='balance-music-orb-v1.4.5.1';
  let pos={edge:'right',y:.54};
  try{
    const data=JSON.parse(localStorage.getItem(FLOAT_KEY)||'null');
    if(data && (data.edge==='left'||data.edge==='right') && Number.isFinite(data.y)) pos={edge:data.edge,y:Math.min(.87,Math.max(.12,data.y))};
  }catch(e){}
  const place=()=>{
    const h=orb.offsetHeight||50;
    const y=Math.max(16,Math.min(window.innerHeight-h-16,pos.y*window.innerHeight));
    musicFloat.style.top=`${y}px`;
    musicFloat.style.left=pos.edge==='left'?'10px':'';
    musicFloat.style.right=pos.edge==='right'?'10px':'';
    musicFloat.dataset.edge=pos.edge;
  };
  place();window.addEventListener('resize',place);
  let drag=null, suppressClick=false;
  orb.addEventListener('pointerdown',e=>{
    if(e.button!==0)return;
    drag={id:e.pointerId,x:e.clientX,y:e.clientY,startX:musicFloat.getBoundingClientRect().left,startY:musicFloat.getBoundingClientRect().top,moved:false};
    orb.setPointerCapture?.(e.pointerId);
  });
  orb.addEventListener('pointermove',e=>{
    if(!drag||drag.id!==e.pointerId)return;
    const dx=e.clientX-drag.x,dy=e.clientY-drag.y;
    if(Math.hypot(dx,dy)>8)drag.moved=true;
    if(!drag.moved)return;
    e.preventDefault();
    const w=musicFloat.offsetWidth||54,h=musicFloat.offsetHeight||54;
    musicFloat.style.left=Math.min(window.innerWidth-w-5,Math.max(5,drag.startX+dx))+'px';
    musicFloat.style.right='auto';
    musicFloat.style.top=Math.min(window.innerHeight-h-8,Math.max(8,drag.startY+dy))+'px';
    musicFloat.classList.add('dragging');
  });
  const finishDrag=e=>{
    if(!drag || e.pointerId!==drag.id)return;
    if(drag.moved){
      suppressClick=true;
      const rect=musicFloat.getBoundingClientRect();
      pos.edge=(rect.left+rect.width/2<window.innerWidth/2)?'left':'right';
      pos.y=(rect.top/window.innerHeight);
      try{localStorage.setItem(FLOAT_KEY,JSON.stringify(pos));}catch(e){}
      place();
    }
    drag=null;musicFloat.classList.remove('dragging');
  };
  orb.addEventListener('pointerup',finishDrag);
  orb.addEventListener('pointercancel',finishDrag);
  orb.addEventListener('click',e=>{
    if(suppressClick){e.stopImmediatePropagation();e.preventDefault();suppressClick=false;}
  },true);
}
