// Presentation only. The supplied game action is executed exactly once.
const preferenceKey='balance-motion-preference';
const scenes={
  sleep:['夜间休息','NIGHT / RECOVERY','关灯，暂时放下今天。',1250],
  work:['工作进行中','WORK / SHIFT','完成眼前的任务。',650],
  eat:['补充能量','MEAL / RECOVERY','给自己留一顿饭的时间。',460],
  rest:['放慢节奏','REST / RECOVERY','让呼吸重新平稳。',520],
  tidy:['整理空间','ROOM / ORDER','让生活回到秩序。',480],
  walk:['街区漫步','CITY / WALK','走过熟悉的街道。',480],
  buy:['交易完成','MARKET / RECEIPT','物资已经放入仓库。',360],
  drink:['片刻休息','DRINK / BREAK','给忙碌按下短暂的暂停。',420]
};
let actionBusy=false,overlay,routeTimer;
export function motionEnabled(){
  if(typeof window==='undefined'||typeof window.matchMedia!=='function')return false;
  try{if(localStorage.getItem(preferenceKey)==='reduced')return false;}catch{}
  return !window.matchMedia('(prefers-reduced-motion: reduce)').matches;
}
export const isActionBusy=()=>actionBusy;
export function setMotionReduced(reduced){
  try{localStorage.setItem(preferenceKey,reduced?'reduced':'full');}catch{}
  document.body.classList.toggle('bal-reduced-motion',reduced);
}
function actionOverlay(){
  if(overlay)return overlay;
  overlay=document.createElement('div');overlay.id='balActionOverlay';overlay.className='bal-action-overlay';
  overlay.setAttribute('aria-hidden','true');
  overlay.innerHTML='<div class="bal-action-card"><span class="bal-action-code"></span><div class="bal-action-symbol" aria-hidden="true"><i></i><i></i><i></i><i></i></div><h2></h2><p></p><div class="bal-action-track" aria-hidden="true"><span></span></div></div>';
  document.body.append(overlay);return overlay;
}
export function runAction(kind,commit){
  if(actionBusy)return false;
  if(!scenes[kind]||!motionEnabled())return commit();
  const [title,code,description,duration]=scenes[kind];
  actionBusy=true;
  const node=actionOverlay();node.dataset.kind=kind;node.dataset.phase='start';
  node.style.setProperty('--action-duration',duration+'ms');
  node.querySelector('h2').textContent=title;node.querySelector('p').textContent=description;
  node.querySelector('.bal-action-code').textContent=code;
  node.setAttribute('aria-hidden','false');document.body.classList.add('bal-action-busy');node.classList.add('open');
  const finish=()=>{node.classList.remove('open');node.setAttribute('aria-hidden','true');document.body.classList.remove('bal-action-busy');actionBusy=false;};
  if(kind!=='sleep'){
    try{const result=commit();if(result===false){finish();return result;}}
    catch(error){finish();throw error;}
    setTimeout(finish,duration);return true;
  }
  return new Promise((resolve,reject)=>{
    setTimeout(()=>{
      try{commit();node.dataset.phase='wake';}
      catch(error){finish();reject(error);return;}
      setTimeout(()=>{finish();resolve(true);},duration-480);
    },480);
  });
}
export function animateNavigation(main,label){
  const workspace=document.getElementById('boardWorkspace');
  clearTimeout(routeTimer);workspace.classList.remove('view-enter','bal-route-main','bal-route-sub');
  workspace.removeAttribute('aria-busy');
  if(!motionEnabled())return;
  let indicator=workspace.querySelector('.bal-route-indicator');
  if(!indicator){indicator=document.createElement('div');indicator.className='bal-route-indicator';indicator.setAttribute('aria-hidden','true');workspace.append(indicator);}
  indicator.textContent=label;
  void workspace.offsetWidth;
  workspace.classList.add(main?'bal-route-main':'bal-route-sub');workspace.setAttribute('aria-busy','true');
  routeTimer=setTimeout(()=>{workspace.classList.remove('bal-route-main','bal-route-sub');workspace.removeAttribute('aria-busy');},main?320:170);
}
export function initPresentation(){
  let reduced=false;try{reduced=localStorage.getItem(preferenceKey)==='reduced';}catch{}
  document.body.classList.toggle('bal-reduced-motion',reduced);
  const setting=document.getElementById('pauseReduceMotion');if(setting){setting.checked=reduced;setting.addEventListener('change',()=>setMotionReduced(setting.checked));}
  // Capture also blocks newly rendered action buttons while a presentation is in progress.
  document.addEventListener('click',event=>{
    if(actionBusy&&event.target.closest?.('#boardWorkspace,#primaryNav,#inventoryQuick,#missionQuick,#pauseMenuBtn,#logTicker')){
      event.preventDefault();event.stopImmediatePropagation();
    }
  },true);
  window.addEventListener('keydown',event=>{
    if(actionBusy&&['Enter',' ','Escape'].includes(event.key)){event.preventDefault();event.stopImmediatePropagation();}
  },true);
}
