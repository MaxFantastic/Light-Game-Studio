import {state} from '../core/state.js';
import {getDifficulty} from '../core/settings.js';
import {isSecondStage} from '../core/stage.js';

const percent=value=>`${Number((value*100).toFixed(2))}%`;
export function difficultyText(){
  const d=getDifficulty(state.difficulty);
  return {
    income:`${d.name}收入系数 ×${d.incomeFactor.toFixed(2)}`,
    recruitment:`${d.name}求职概率系数 ×${d.jobFactor.toFixed(2)}，实际录用率还受岗位、压力与求职加成影响`,
    inflation:`${percent(d.weeklyMin)}～${percent(d.weeklyMax)}`,
    referral:`${percent(d.referralChance)}`
  };
}
export function payScheduleText(){
  if(!isSecondStage())return '每逢第 7、14、21… 天结算实际出勤工资';
  const day=state.performance?.nextReviewDay;
  return '每 7 个游戏日按周绩效结算实际出勤工资'+(Number.isFinite(day)?`，下次为第 ${day} 天（还有 ${Math.max(0,day-state.day)} 天）`:'');
}
