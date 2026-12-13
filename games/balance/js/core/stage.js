// v1.4.1 chapters: survival -> transition (financial security) -> stage2 (salaried life).
import {state} from './state.js';
export const isSecondStage=()=>state.progressPhase==='stage2';
export const stageLabel=()=>({
  survival:'第一阶段 · 生存',
  survival_complete:'第一阶段 · 生存完成',
  transition:'过渡阶段 · 稳定生活',
  transition_complete:'过渡阶段 · 达成目标',
  stage2:'第二阶段 · 上班族'
})[state.progressPhase]||'第一阶段 · 生存';
