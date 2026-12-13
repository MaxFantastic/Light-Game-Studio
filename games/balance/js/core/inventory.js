import {state, save} from './state.js';
import {FOOD} from '../data/catalog.js';
import {isSecondStage} from './stage.js';
import {clamp,signed} from './utils.js';
import {log} from './common.js';
import {toast} from '../ui/notifications.js';
import {sound} from './sfx.js';
import {showEvent} from './events.js';
import {checkFail} from './session.js';
import {render} from '../ui/view.js';

export let selectedBatchUid = null;
export function setSelectedBatchUid(uid){ selectedBatchUid=uid; }
  export const countFood = () => state.inventory.reduce((total,b)=>total+b.qty,0);
  export const countSpoiled = () => state.inventory.reduce((total,b)=>total+(state.day>b.expiresDay?b.qty:0),0);
  export const countExpiring = () => state.inventory.reduce((total,b)=>total+(state.day<=b.expiresDay && b.expiresDay-state.day<=1?b.qty:0),0);
  export const isExpired = b => state.day > b.expiresDay;
  export const getFood = id => FOOD.find(f=>f.id===id);
  export const freshDescription = b => {
    const left=b.expiresDay-state.day;
    if(left<0) return `已过期 ${-left} 天 · 第 ${b.expiresDay} 天到期`;
    if(left===0) return `今日到期 · 第 ${b.expiresDay} 天`;
    return `剩余 ${left} 天 · 第 ${b.expiresDay} 天到期`;
  };
  export function addFood(food){
    const expiresDay=state.day+food.shelfDays;
    let batch=state.inventory.find(b=>b.foodId===food.id && b.expiresDay===expiresDay);
    if(batch) batch.qty++;
    else state.inventory.push({uid:state.nextBatchId++,foodId:food.id,qty:1,boughtDay:state.day,expiresDay});
  }
  export function removeOne(uid){
    const idx=state.inventory.findIndex(b=>b.uid===uid);
    if(idx<0) return null;
    const batch=state.inventory[idx];
    batch.qty--;
    if(batch.qty<=0)state.inventory.splice(idx,1);
    if(!state.inventory.some(b=>b.uid===selectedBatchUid)) selectedBatchUid=null;
    return batch;
  }
  export function discardFood(uid){
    const batch=state.inventory.find(b=>b.uid===uid);
    if(!batch)return;
    const food=getFood(batch.foodId);
    removeOne(uid);
    log(`你丢掉了一份${food.name}。`);
    render();save();
  }
  export function eatFood(uid,confirmed=false){
    if(isSecondStage())return;
    const batch=state.inventory.find(b=>b.uid===uid);
    if(!batch)return;
    const food=getFood(batch.foodId);
    if(!food)return;
    const spoiled=isExpired(batch);
    if(spoiled && !confirmed){
      showEvent({kicker:"食品安全",title:"这份食物已经变质",text:`${food.name}在第 ${batch.expiresDay} 天到期，已经过期。冒险食用将大幅降低健康，并且只能恢复少量饱腹感。`,
        choices:[
          {label:"不吃了",effect:()=>{}},
          {label:"仍然吃下去",effect:()=>eatFood(uid,true)}
        ]});
      return;
    }
    const satiety=spoiled?Math.max(4,Math.floor(food.hunger*.35)):food.hunger;
    const health=spoiled?Math.min(-10,food.health-10):food.health;
    const beforeHunger=state.hunger, beforeHealth=state.health;
    removeOne(uid);
    state.hunger=clamp(state.hunger+satiety);
    state.health=clamp(state.health+health);
    if(spoiled) state.stress=clamp(state.stress+5);
    log(`你吃下${food.name}${spoiled?"（已变质）":""}：饱腹 ${signed(state.hunger-beforeHunger)}，健康 ${signed(state.health-beforeHealth)}。`);
    toast(`${food.name} · 饱腹 ${signed(state.hunger-beforeHunger)} / 健康 ${signed(state.health-beforeHealth)}`,spoiled?"bad":"good");
    sound(spoiled?"error":"eat");
    checkFail();render();save();
  }
  export function updateFoodFreshness(){
    const newlySpoiled=state.inventory.filter(b=>b.expiresDay===state.day-1);
    const mustEatToday=state.inventory.filter(b=>b.expiresDay===state.day);
    if(newlySpoiled.length){
      const names=newlySpoiled.map(b=>`${getFood(b.foodId)?.name||"食物"} ×${b.qty}`).join("、");
      log(`仓库里有食物变质了：${names}。`);
      toast("有食物已经过期，请检查仓库。","bad");
    }
    if(mustEatToday.length){
      const names=mustEatToday.map(b=>`${getFood(b.foodId)?.name||"食物"} ×${b.qty}`).join("、");
      log(`保质期提醒：${names}今天到期。`);
    }
  }
