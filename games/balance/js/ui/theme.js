import {state} from '../core/state.js';
import {refs} from './dom.js';

export function themeForHour(h){
    if(h>=6&&h<8)return {id:"dawn",label:"◐ 清晨"};
    if(h>=8&&h<18)return {id:"day",label:"☀ 白天"};
    if(h>=18&&h<20)return {id:"dusk",label:"◒ 黄昏"};
    return {id:"night",label:"☾ 夜晚"};
  }
  export function applyTheme(){
    const {id,label}=themeForHour(state.hour);
    document.body.dataset.theme=id;
    refs.clockHint.textContent=label;
  }
