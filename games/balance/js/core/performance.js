import {state,save} from './state.js';
import {isSecondStage} from './stage.js';
import {clamp,money} from './utils.js';
import {getDifficulty} from './settings.js';
import {changeCash,log} from './common.js';
import {toast} from '../ui/notifications.js';
import {claimInsurance} from './insurance.js';

// A snapshot is recorded immediately before each night's sleep. Stress contributes positively only when LOW.
export const performanceScore=(s=state)=>Math.round((clamp(s.health)*.3+clamp(s.energy)*.3+(100-clamp(s.stress))*.4)*10)/10;
export const weeklyThreshold=(week)=>{const d=getDifficulty(state.difficulty);return Math.min(d.performanceCap,42+Math.max(0,week-1)*3+d.performanceOffset);};
export const performanceWeek=()=>Math.max(1,(state.performance?.week||1));
export const performanceThreshold=()=>weeklyThreshold(performanceWeek());
export function initPerformance(){
 state.performance={week:1,nextReviewDay:state.day+7,samples:[],history:[],last:null};
}
export function ensurePerformance(){
 if(!state.performance||!Number.isFinite(state.performance.nextReviewDay))initPerformance();
 state.performance.samples ||= [];state.performance.history ||= [];
 state.performance.week=Math.max(1,Math.floor(Number(state.performance.week)||1));
}
export function recordPerformanceDay(){
 if(!isSecondStage())return;
 ensurePerformance();
 state.performance.samples.push(performanceScore());
}
// At the end of seven stage-II days the accumulated wages are settled, and the review can fire a worker.
export function reviewPerformance(){
 if(!isSecondStage())return false;
 ensurePerformance();
 if(state.day<state.performance.nextReviewDay)return false;
 const perf=state.performance;
 const values=perf.samples;
 const score=values.length?Math.round(values.reduce((s,v)=>s+v,0)/values.length*10)/10:performanceScore();
 const threshold=weeklyThreshold(perf.week);
 // At threshold: regular wages; healthy surplus: premium; poor results: pay deduction and possible layoff.
 const multiplier=clamp(1+(score-threshold)*.01,.55,1.25);
 const base=Math.max(0,state.wageAccrued||0);
 const paid=Math.round(base*multiplier);
 state.wageAccrued=0;
 if(paid>0)changeCash(paid);
 const fired=Boolean(state.employed&&state.job&&score<threshold);
 const record={week:perf.week,day:state.day,score,threshold,multiplier,base,paid,fired};
 perf.history.unshift(record);perf.history=perf.history.slice(0,24);
 perf.last=record;
 log(`第 ${perf.week} 次绩效：${score.toFixed(1)} 分 / 门槛 ${threshold}；工资 ${money(base)} × ${multiplier.toFixed(2)} = ${money(paid)}。${fired?'未通过考核，已被解雇。':'完成结算。'}`);
 if(fired){state.employed=false;state.job=null;state.stress=clamp(state.stress+12);toast('绩效考核未达标：你失业了','bad');claimInsurance('unemployment');}
 else toast(`本周绩效 ${score.toFixed(1)} / ${threshold} · 实发 ${money(paid)}`,score>=threshold?'good':'bad');
 perf.samples=[];perf.week++;perf.nextReviewDay+=7;
 // Debug presets can jump over many dates: no automatic imaginary payroll.
 if(perf.nextReviewDay<=state.day)perf.nextReviewDay=state.day+7;
 save();return true;
}
