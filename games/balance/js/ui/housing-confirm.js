import {quoteHouse,switchHouse} from '../core/housing.js';
import {money} from '../core/utils.js';
import {sound} from '../core/sfx.js';

// An in-page transaction dialog is essential: window.confirm() exits fullscreen
// in some browsers, and would break the game's immersive mode.
const byId=id=>document.getElementById(id);
const modal=byId('housingConfirmOverlay');
const cancel=byId('housingConfirmCancel');
const accept=byId('housingConfirmAccept');
let pending=null;
let returnFocus=null;

export const isHousingConfirmationOpen=()=>modal.classList.contains('open');
export function closeHousingConfirmation(){
  if(!isHousingConfirmationOpen())return;
  modal.classList.remove('open');
  modal.setAttribute('aria-hidden','true');
  pending=null;
  const target=returnFocus;returnFocus=null;
  if(target?.isConnected && !target.disabled)target.focus();
}
export function openHousingConfirmation(id,tenure){
  const q=quoteHouse(id,tenure);
  if(!q || !q.affordable)return false;
  if(isHousingConfirmationOpen())return false;
  pending={id,tenure};
  returnFocus=document.activeElement;
  byId('housingConfirmTitle').textContent=`确认${tenure==='owned'?'购买':'租赁'}「${q.house.name}」？`;
  byId('housingConfirmSubtitle').textContent=tenure==='owned'?'购买产权 · 一次性付款':'租赁入住 · 预付首期30天房租';
  byId('housingConfirmOld').textContent=q.old.name;
  byId('housingConfirmNew').textContent=q.house.name;
  byId('housingConfirmCost').textContent=money(q.cost);
  byId('housingConfirmRecovery').textContent=q.recovered?`+${money(q.recovered)}`:'无';
  byId('housingConfirmAfter').textContent=money(q.balanceAfter);
  byId('housingConfirmNext').textContent=money(q.nextPayment)+' / 30天';
  byId('housingConfirmNote').textContent=q.recovered
    ?'当前自有住房将按原购入价的75%出售，原产权同时消失。'
    :'确认后原住房将自动退出，未使用的租期不退款。';
  accept.textContent=`确认${tenure==='owned'?'购买':'租赁'}`;
  modal.classList.add('open');
  modal.setAttribute('aria-hidden','false');
  cancel.focus();sound('click');
  return true;
}

cancel.addEventListener('click',closeHousingConfirmation);
modal.querySelector('.housing-confirm-shade').addEventListener('click',closeHousingConfirmation);
accept.addEventListener('click',()=>{
  const trade=pending;
  closeHousingConfirmation();
  if(trade)switchHouse(trade.id,trade.tenure);
});
modal.addEventListener('keydown',e=>{
  if(e.key==='Escape'){e.preventDefault();e.stopPropagation();closeHousingConfirmation();}
  if(e.key==='Tab'){
    const first=cancel,last=accept;
    if(e.shiftKey && document.activeElement===first){e.preventDefault();last.focus();}
    else if(!e.shiftKey && document.activeElement===last){e.preventDefault();first.focus();}
  }
});
