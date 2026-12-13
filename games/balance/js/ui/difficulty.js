import {state,save} from '../core/state.js';
import {getDifficulty} from '../core/settings.js';
import {el} from './dom.js';
const DESCRIPTIONS={
 rookie:'新手：求职更容易、收入更高，好消息较多，通胀较低。',
 normal:'普通：稳健的收入与求职难度，适合常规游玩。',
 elite:'精英：求职与收入压力更大，通胀和绩效考核更严。'
};
export function syncDifficultyPicker(){
 const picker=el('difficultyPicker'),select=el('difficultySelect');
 if(!picker||!select)return;
 picker.hidden=Boolean(state.difficultyChosen);
 select.value=['rookie','normal','elite'].includes(state.difficulty)?state.difficulty:'normal';
 el('difficultyInfo').textContent=DESCRIPTIONS[select.value];
}
export function initDifficultyPicker(){
 syncDifficultyPicker();
 el('difficultySelect')?.addEventListener('change',()=>{
   el('difficultyInfo').textContent=DESCRIPTIONS[el('difficultySelect').value];
 });
}
export function confirmDifficultyOnStart(){
 if(state.difficultyChosen)return;
 const mode=el('difficultySelect')?.value;
 state.difficulty=['rookie','normal','elite'].includes(mode)?mode:'normal';
 state.difficultyChosen=true;
 save();
 el('difficultyPicker').hidden=true;
}
