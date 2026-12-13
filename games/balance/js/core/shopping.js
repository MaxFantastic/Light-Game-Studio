import {state,save} from './state.js';
import {BEVERAGES} from '../data/beverages.js';
import {isSecondStage} from './stage.js';
import {priceFor,money,clamp,signed} from './utils.js';
import {changeCash,log,normalize} from './common.js';
import {toast} from '../ui/notifications.js';
import {sound} from './sfx.js';
import {render} from '../ui/view.js';
import {bonusFor} from './secondhand.js';

export const supplyCount=()=>state.supplies.reduce((sum,s)=>sum+s.qty,0);
export const dailyLimit=(id)=>id==='coffee'?2:1;
export function beveragesUsed(id){
  if(state.beverageUsage?.day!==state.day)return 0;
  return Number(state.beverageUsage[id])||0;
}
export const canUseBeverage=(id)=>beveragesUsed(id)<dailyLimit(id);
export function buyBeverage(id){
  if(!isSecondStage() || state.ended || state.rentPending)return false;
  const good=BEVERAGES.find(b=>b.id===id);
  if(!good)return false;
  const cost=priceFor(good);
  if(state.cash<cost){toast('余额不足，暂时无法购买。','bad');return false}
  changeCash(-cost);
  const line=state.supplies.find(s=>s.id===id);
  if(line)line.qty++;else state.supplies.push({uid:state.nextSupplyId++,id,qty:1});
  log(`购买${good.name} ×1，支出 ${money(cost)}；已存入家中的仓库。`);
  sound('buy');render();save();return true;
}
export function useBeverage(id){
  if(!isSecondStage() || state.ended || state.rentPending)return false;
  const batch=state.supplies.find(s=>s.id===id&&s.qty>0);
  const good=BEVERAGES.find(b=>b.id===id);
  if(!batch||!good)return false;
  if(!canUseBeverage(id)){toast('今天已达到这类饮品的使用上限。','bad');return false;}
  if(state.beverageUsage?.day!==state.day)state.beverageUsage={day:state.day,coffee:0,wine:0};
  state.beverageUsage[id]=(state.beverageUsage[id]||0)+1;
  batch.qty--;
  if(!batch.qty)state.supplies.splice(state.supplies.indexOf(batch),1);
  const before={health:state.health,energy:state.energy,stress:state.stress};
  const effect={...good.effect};
  if(id==='coffee'){effect.energy+=bonusFor('coffeeEnergy');effect.stress+=bonusFor('coffeeStress');}
  if(id==='wine'){effect.stress+=bonusFor('wineStress');}
  for(const key of ['health','energy','stress'])state[key]=clamp(state[key]+effect[key]);
  normalize();
  const effectLabel=['health','energy','stress'].map(k=>`${{health:'健康',energy:'精力',stress:'压力'}[k]} ${signed(state[k]-before[k])}`).join(' · ');
  log(`你使用了${good.name}：${effectLabel}。`);
  toast(`${good.name} · ${effectLabel}`,good.effect.health<0?'':'good');
  sound('eat');render();save();return true;
}
export function useMedicine(){
 if(!isSecondStage() || state.ended || state.rentPending || state.medicineUsageDay===state.day)return false;
 const batch=state.supplies.find(s=>s.id==='medicine'&&s.qty>0);if(!batch)return false;
 batch.qty--;if(!batch.qty)state.supplies.splice(state.supplies.indexOf(batch),1);
 state.medicineUsageDay=state.day;
 state.health=clamp(state.health+22);state.energy=clamp(state.energy+8);state.stress=clamp(state.stress-4);
 log('使用急救药品：健康 +22、精力 +8、压力 -4（每天最多一次）。');
 toast('药品生效：健康 +22','good');render();save();return true;
}
