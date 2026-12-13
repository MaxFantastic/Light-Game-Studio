import {state} from './state.js';
import {getDifficulty} from './settings.js';

export const money = n => (n < 0 ? "−" : "") + "¥" + Math.abs(Math.round(n)).toLocaleString("zh-CN");
  export const clamp = (n,min=0,max=100)=>Math.max(min,Math.min(max,n));
  export const pick = arr => arr[Math.floor(Math.random()*arr.length)];

  export const earn = value => Math.max(1,Math.round(value*getDifficulty(state.difficulty).incomeFactor));
  export const priceFor = food => Math.max(1,Math.round(food.price*state.priceIndex));
  export const realValue = nominal => Math.max(0,Math.round(nominal / state.priceIndex));
  export const weekOf = day => Math.floor((day-1)/7)+1;
  export const pct = value => (value*100).toFixed(1)+"%";

  export function nowStr(){
    return String(state.hour).padStart(2,"0")+":"+String(state.minute).padStart(2,"0");
  }

  // 离线 Web Audio 拟音；只有交互音效，没有背景音乐或循环乐曲。

  export const signed = n => n>0 ? `+${n}` : String(n);
