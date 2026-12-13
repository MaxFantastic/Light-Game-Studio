import {state,save} from './state.js';
import {HOUSES,houseById} from '../data/housing.js';
import {isSecondStage} from './stage.js';
import {money} from './utils.js';
import {changeCash,log} from './common.js';
import {toast} from '../ui/notifications.js';
import {render} from '../ui/view.js';
import {claimInsurance} from './insurance.js';

export const currentHouse=()=>houseById(state.housing?.id);
export const houseCost=(h,kind)=>Math.max(1,Math.round((kind==='buy'?h.buy:kind==='fee'?h.fee:h.rent)*state.priceIndex));
export function housePayment(){
  const h=currentHouse();
  return state.housing?.tenure==='owned' ? houseCost(h,'fee') : houseCost(h,'rent');
}
// Quotation has NO side effects. The UI must obtain explicit consent separately.
// Trade values are recalculated on commit, so an old quotation cannot bypass affordability.
export function quoteHouse(id,tenure){
  if(!isSecondStage() || state.ended || state.rentPending)return null;
  const h=HOUSES.find(x=>x.id===id);
  if(!h || !['rent','owned'].includes(tenure) || (tenure==='owned'&&!h.buy))return null;
  if(state.housing?.id===id && state.housing.tenure===tenure)return null;
  const old=state.housing||{id:'old_room',tenure:'rent',costPaid:0};
  const recovered=old.tenure==='owned'?Math.round(Math.max(0,Number(old.costPaid)||0)*.75):0;
  const cost=houseCost(h,tenure==='owned'?'buy':'rent');
  return {id,tenure,house:h,old:currentHouse(),cost,recovered,
    balanceAfter:state.cash+recovered-cost,
    affordable:state.cash+recovered>=cost,
    nextPayment:tenure==='owned'?houseCost(h,'fee'):houseCost(h,'rent')};
}

// Applies an already-approved trade atomically. Never invokes a browser-native dialog.
export function switchHouse(id,tenure){
  const q=quoteHouse(id,tenure);
  if(!q){toast('无法完成此住房交易。','bad');return false;}
  if(!q.affordable){toast('现金不足，无法完成这笔交易。','bad');return false;}
  if(q.recovered)changeCash(q.recovered);
  changeCash(-q.cost);
  state.housing={id,tenure,costPaid:tenure==='owned'?q.cost:0};
  state.rent=housePayment();
  state.rentDueDay=state.day+30;
  state.rentPending=false;
  state.rentDeferrals=0;
  // IMPORTANT: moving homes must not replenish a previously used emergency housing week.
  // That entitlement resets only after a normal housing bill is actually paid.
  if(tenure==='rent')state.rentPaidCount=(state.rentPaidCount||0)+1;
  log(`${tenure==='owned'?'购买':'租赁'}了「${q.house.name}」，原住房自动替换。下次${tenure==='owned'?'维护费':'房租'}将在 30 天后结算。`);
  render();save();return true;
}

// If the player first fails to pay in stage II, automatically provide one free emergency week.
// Repeated non-payment in the free room invokes the normal deferred-rent process rather than infinite free housing.
export function emergencyHousingFallback(){
  if(!isSecondStage() || state.cash>=state.rent || state.housingGraceUsed)return false;
  state.housing={id:'old_room',tenure:'rent',costPaid:0};
  state.rent=housePayment();
  state.rentDueDay=state.day+7;
  state.rentPending=false;
  state.rentDeferrals=0;
  state.housingGraceUsed=true;
  log('无法支付住房费用。你自动搬回老旧单间，获得 7 天免费宽限；宽限结束必须处理房租。');
  toast('住房应急安置：老旧单间，免费 7 天','bad');
  claimInsurance('housing');
  return true;
}
