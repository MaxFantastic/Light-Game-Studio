import {state,save} from './state.js';
import {isSecondStage} from './stage.js';
import {POLICIES,policyById} from '../data/insurance.js';
import {toast} from '../ui/notifications.js';
import {money} from './utils.js';

export function ensureInsurance(){
 if(!state.insurance||typeof state.insurance!=='object')state.insurance={active:{},claimCounts:{},history:[]};
 state.insurance.active ||= {};state.insurance.claimCounts ||= {};state.insurance.history ||= [];state.insurance.medicalEpisodeActive=Boolean(state.insurance.medicalEpisodeActive);
}
export function premiumFor(id){
 ensureInsurance();const plan=policyById(id);if(!plan)return 0;
 return Math.round(plan.premium*Math.max(1,Number(state.priceIndex)||1)*Math.pow(1.20,Math.min(12,state.insurance.claimCounts[id]||0)));
}
export function activePolicy(id){
 ensureInsurance();const p=state.insurance.active[id];
 return p && state.day<p.expiresDay?p:null;
}
export function buyPolicy(id){
 const plan=policyById(id);
 if(!plan||!isSecondStage()||state.ended||state.rentPending)return false;
 const existing=activePolicy(id);
 if(existing&&!existing.claimed){toast('这份保险仍在保障期内，不能叠加购买。');return false;}
 const cost=premiumFor(id);
 if(state.cash<cost){toast('保费不足，暂时无法投保。','bad');return false;}
 state.cash-=cost;
 state.insurance.active[id]={id,startDay:state.day,eligibleDay:state.day+1,expiresDay:state.day+30,premium:cost,claimed:false};
 if(id==='medical' && state.health<=35)state.insurance.medicalEpisodeActive=true; // no coverage for an existing untreated crisis
 state.logs.unshift({day:state.day,time:'保险',text:`购买${plan.name}，保费 ${money(cost)}；次日起生效，第 ${state.day+30} 天失效。`});
 state.logs=state.logs.slice(0,40);
 toast(`${plan.name}已投保 · ${money(cost)}`,'good');save();return true;
}
// Return false if not eligible. A claim is atomic and marks the term as claimed BEFORE the grant.
export function claimInsurance(id){
 if(!isSecondStage())return false;
 const plan=policyById(id),policy=activePolicy(id);
 if(!plan||!policy||policy.claimed||state.day<policy.eligibleDay)return false;
 policy.claimed=true;policy.claimDay=state.day;
 state.insurance.claimCounts[id]=(state.insurance.claimCounts[id]||0)+1;
 state.cash+=plan.payout;
 if(id==='medical'){
   state.health=Math.min(100,Math.max(0,state.health)+8); // emergency stabilization before medicine can be used
   state.supplies ||= [];
   let med=state.supplies.find(x=>x.id==='medicine');
   if(med)med.qty+=2;
   else state.supplies.push({uid:state.nextSupplyId++,id:'medicine',qty:2});
 }
 const record={id,day:state.day,amount:plan.payout};
 state.insurance.history.unshift(record);state.insurance.history=state.insurance.history.slice(0,40);
 const msg=`${plan.name}理赔成功：补偿 ${money(plan.payout)}${id==='medical'?'，急救药品 ×2':''}。本期已用尽理赔次数，下次购买保费会上涨。`;
 state.logs.unshift({day:state.day,time:'保险',text:msg});state.logs=state.logs.slice(0,40);
 toast(msg,'good');save();return true;
}
export function evaluateMedicalInsurance(){
 ensureInsurance();
 if(state.health>45){state.insurance.medicalEpisodeActive=false;return false;}
 if(state.health<=35&&!state.ended&&!state.insurance.medicalEpisodeActive){
   state.insurance.medicalEpisodeActive=true;
   return claimInsurance('medical');
 }
 return false;
}
