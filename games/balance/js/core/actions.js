import {advance,canSpendTime} from './time.js';
import {log} from './common.js';
import {save,state} from './state.js';
import {isSecondStage} from './stage.js';
import {currentHouse} from './housing.js';
import {bonusFor} from './secondhand.js';

export const restOptions=()=>isSecondStage()?{...currentHouse().rest,energy:currentHouse().rest.energy+bonusFor('restEnergy'),stress:currentHouse().rest.stress+bonusFor('restStress')}:{hours:2,energy:16,stress:-7};
export const tidyOptions=()=>isSecondStage()?{...currentHouse().tidy,hours:Math.max(1,currentHouse().tidy.hours+bonusFor('tidyHours')),stress:currentHouse().tidy.stress+bonusFor('tidyStress')}:{hours:1,energy:3,stress:-5};
export function rest(){
 const v=restOptions();
 if(advance(v.hours,{energy:-v.energy,hunger:5,stress:v.stress})){
   log(`你在${currentHouse().name}休息 ${v.hours} 小时：精力 +${v.energy}，压力 ${v.stress}。`);save();
 }
}
export function tidy(){
 const v=tidyOptions();
 if(advance(v.hours,{energy:-v.energy,hunger:2,stress:v.stress})){
   log(`你整理了${currentHouse().name}：精力 +${v.energy}，压力 ${v.stress}。`);save();
 }
}
export function walk(){
 if(advance(1,{energy:6,hunger:2,stress:-4})){
   log('你在街区里走了一圈。很多店铺都贴着招租告示。');save();
 }
}
