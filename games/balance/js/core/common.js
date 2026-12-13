import {state} from './state.js';
import {money,clamp,nowStr} from './utils.js';
import {refs} from '../ui/dom.js';
import {toast} from '../ui/notifications.js';
import {beep} from './sfx.js';
import {evaluateMedicalInsurance} from './insurance.js';

export function changeCash(delta){
    state.cash += delta;
    refs.cash.classList.remove("flash","shake");
    void refs.cash.offsetWidth;
    refs.cash.classList.add(delta>=0?"flash":"shake");
    toast((delta>=0?"+":"") + money(delta), delta>=0?"good":"bad");
    beep(delta>=0?"good":"bad");
  }

  export function log(text){
    state.logs.unshift({day:state.day,time:nowStr(),text});
    state.logs = state.logs.slice(0,40);
  }

  export function normalize(){
    state.health=clamp(state.health);
    state.energy=clamp(state.energy);
    state.hunger=clamp(state.hunger);
    state.stress=clamp(state.stress);
    if(state.cash<0) state.cash=0;
    evaluateMedicalInsurance();
  }
