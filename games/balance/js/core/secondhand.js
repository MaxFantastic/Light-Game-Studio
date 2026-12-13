import {state,save} from './state.js';
import {isSecondStage} from './stage.js';
import {USED_GOODS,usedById} from '../data/secondhand.js';
import {toast} from '../ui/notifications.js';
import {money} from './utils.js';
export function ensureUsedGoods(){
 if(!Array.isArray(state.ownedGoods))state.ownedGoods=[];
 // filter corrupted/duplicate item ids from old developer saves
 state.ownedGoods=[...new Set(state.ownedGoods.filter(id=>Boolean(usedById(id))))];
}
export function hasUsedGood(id){ensureUsedGoods();return state.ownedGoods.includes(id);}
export const goodsCost=id=>Math.round((usedById(id)?.price||0)*Math.max(1,Number(state.priceIndex)||1));
export function buyUsedGood(id){
 if(!isSecondStage()||state.ended||state.rentPending)return false;
 const good=usedById(id);if(!good||hasUsedGood(id))return false;
 const cost=goodsCost(id);if(state.cash<cost){toast('现金不足，无法购买这件旧物。','bad');return false;}
 state.cash-=cost;state.ownedGoods.push(id);
 state.usedPurchasePrices ||= {};state.usedPurchasePrices[id]=cost;
 state.logs.unshift({day:state.day,time:'二手市场',text:`购买${good.name}，支出 ${money(cost)}。家中的生活效果已生效。`});state.logs=state.logs.slice(0,40);
 toast(`已购入：${good.name}`,'good');save();return true;
}
export function sellUsedGood(id){
 if(!isSecondStage()||state.ended||state.rentPending||!hasUsedGood(id))return false;
 const good=usedById(id);
 const paid=Number(state.usedPurchasePrices?.[id])||goodsCost(id);
 // Selling cannot mint cash by buying and reselling the same item on the same day.
 const offer=Math.max(1,Math.round(Math.min(paid,goodsCost(id))*.55));
 state.ownedGoods=state.ownedGoods.filter(x=>x!==id);state.cash+=offer;
 delete state.usedPurchasePrices?.[id];
 state.logs.unshift({day:state.day,time:'二手市场',text:`出售${good.name}，回收 ${money(offer)}；对应增益已移除。`});state.logs=state.logs.slice(0,40);
 toast(`出售成功 +${money(offer)}`,'good');save();return true;
}
export function bonusFor(key){ensureUsedGoods();return state.ownedGoods.reduce((sum,id)=>sum+(Number(usedById(id)?.bonus?.[key])||0),0);}
