import assert from 'node:assert/strict';
import fs from 'node:fs';
import './smoke.mjs';
import {state,setState,defaultState,save,load} from '../js/core/state.js';
import {getDifficulty,DIFFICULTY_PRESETS} from '../js/core/settings.js';
import {earn} from '../js/core/utils.js';
import {weeklyThreshold} from '../js/core/performance.js';
import {todaysNews} from '../js/core/news.js';

const modes=['rookie','normal','elite','legacy'];
assert.deepEqual(Object.keys(DIFFICULTY_PRESETS),modes);
assert(getDifficulty('rookie').incomeFactor>getDifficulty('normal').incomeFactor);
assert(getDifficulty('normal').incomeFactor>getDifficulty('legacy').incomeFactor);
assert(getDifficulty('legacy').incomeFactor>getDifficulty('elite').incomeFactor);
assert(getDifficulty('rookie').jobFactor>getDifficulty('normal').jobFactor);
assert(getDifficulty('normal').jobFactor>getDifficulty('elite').jobFactor);
assert(getDifficulty('rookie').positiveNewsChance>getDifficulty('normal').positiveNewsChance);
assert(getDifficulty('normal').positiveNewsChance>getDifficulty('elite').positiveNewsChance);
assert(getDifficulty('rookie').weeklyMax<getDifficulty('normal').weeklyMax);
assert(getDifficulty('normal').weeklyMax<getDifficulty('elite').weeklyMax);
const pay={};
for(const mode of modes){const s=defaultState();s.difficulty=mode;s.difficultyChosen=true;setState(s);pay[mode]=earn(1000);}
assert.deepEqual(pay,{rookie:1120,normal:860,elite:570,legacy:650});
setState({...defaultState(),difficulty:'legacy',difficultyChosen:true});
assert.equal(weeklyThreshold(1),42);
assert.equal(weeklyThreshold(100),88);
setState({...defaultState(),difficulty:'rookie',difficultyChosen:true});
assert.equal(weeklyThreshold(1),35);
assert.equal(weeklyThreshold(100),81);
setState({...defaultState(),difficulty:'elite',difficultyChosen:true});
assert.equal(weeklyThreshold(1),46);
assert.equal(weeklyThreshold(100),92);
const originalRandom=Math.random;
try{
  const tone={};
  for(const mode of ['rookie','normal','elite','legacy']){
    setState({...defaultState(),difficulty:mode,difficultyChosen:true});
    Math.random=()=>.30;
    tone[mode]=todaysNews()[0].article.tone;
  }
  assert.deepEqual(tone,{rookie:'positive',normal:'positive',elite:'negative',legacy:'negative'});
}finally{Math.random=originalRandom;}
const html=fs.readFileSync('index.html','utf8'),css=fs.readFileSync('css/interaction147.css','utf8'),controller=fs.readFileSync('js/ui/interaction147.js','utf8');
assert(html.includes('id="difficultyPicker"')&&html.includes('id="difficultySelect"'));
assert(html.includes('css/interaction147.css'));
assert(css.includes('@keyframes balance-click-sweep')&&css.includes('@keyframes balance-pixel-fade'));
assert(controller.includes("document.addEventListener('click'")&&controller.includes('pointermove'));
assert(controller.includes("prefers-reduced-motion: reduce")&&controller.includes('alive>=20'));
assert(fs.existsSync('artifacts/browser-compatibility/BALANCE_v1.4.9_Standalone.html'));
assert(fs.readFileSync('artifacts/browser-compatibility/BALANCE_v1.4.9_Standalone.html','utf8').includes('balance-click-sweep'));
console.log('PASS v1.4.9: 3 difficulty levels + legacy compatibility, earnings, news, performance, startup control, effects, offline build');
