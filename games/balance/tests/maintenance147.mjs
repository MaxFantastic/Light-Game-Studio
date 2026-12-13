import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {pathToFileURL} from 'node:url';
import './smoke.mjs';
import {state,setState,defaultState,save,getLastSaveResult} from '../js/core/state.js';
import {SAVE_KEY} from '../js/core/settings.js';
import {resetGame} from '../js/core/session.js';
import {eventQueue} from '../js/core/events.js';
import {JOBS} from '../js/data/catalog.js';
import {renderPhone,renderCity,renderMarket,renderWork} from '../js/ui/view.js';
import {payScheduleText} from '../js/ui/rule-text.js';

setState({...defaultState(),day:23,cash:12345,difficulty:'legacy',difficultyChosen:true});
eventQueue.length=0;
eventQueue.push({saveRef:{kind:'offer',jobId:'office',source:'regression'}});
assert.equal(save(),true);
const originalRaw=localStorage.getItem(SAVE_KEY);
const originalRun=state;
assert.equal(JSON.parse(originalRaw).savedQueue[0].jobId,'office');
const setItem=localStorage.setItem;
let closeCalls=0;
window.close=()=>{closeCalls++;window.closed=true;};
try{
  localStorage.setItem=()=>{throw new Error('simulated quota/security failure');};
  assert.equal(save(),false);
  assert.equal(getLastSaveResult().ok,false);
  document.getElementById('pauseSave').click();
  assert.match(document.getElementById('pauseSaveMessage').textContent,/保存失败/);
  assert.equal(localStorage.getItem(SAVE_KEY),originalRaw,'failed save preserves stored bytes');
  await document.getElementById('pauseQuit').events.click();
  assert.equal(closeCalls,0,'failed save must not close the window');
  assert.equal(resetGame(),false);
  assert.equal(state,originalRun,'failed restart preserves current run');
  assert.equal(eventQueue.length,1,'failed restart preserves queued choices');
  assert.equal(localStorage.getItem(SAVE_KEY),originalRaw,'failed restart must not delete old storage');
  let prevented=false;
  const unload={preventDefault(){prevented=true;}};
  window.events.beforeunload(unload);
  assert.equal(prevented,true,'request a browser warning before leaving unsaved progress');
}finally{localStorage.setItem=setItem;}
document.getElementById('pauseSave').click();
assert.match(document.getElementById('pauseSaveMessage').textContent,/^已保存/);
assert.equal(getLastSaveResult().ok,true);
await document.getElementById('pauseQuit').events.click();
assert.equal(closeCalls,1,'successful save still permits quitting');
let successPrevented=false;
window.events.beforeunload({preventDefault(){successPrevented=true;}});
assert.equal(successPrevented,false,'successful unload remains unblocked');
assert.equal(resetGame(),true);
assert.equal(state.day,1);
assert.equal(state.difficultyChosen,false);
assert.equal(eventQueue.length,0);
assert.equal(JSON.parse(localStorage.getItem(SAVE_KEY)).day,1);

for(const [mode,income,job,range,referral] of [
  ['rookie','1.12','1.25','2%～4.5%','9%'],
  ['normal','0.86','0.94','3.5%～7%','6.5%'],
  ['elite','0.57','0.55','7%～12%','4%'],
  ['legacy','0.65','0.65','5%～10%','5%']
]){
  setState({...defaultState(),difficulty:mode,difficultyChosen:true});
  renderPhone();assert(document.getElementById('scene').innerHTML.includes('×'+job));
  renderCity();assert(document.getElementById('scene').innerHTML.includes('×'+income));
  renderMarket();assert(document.getElementById('scene').innerHTML.includes(range));
  renderWork();assert(document.getElementById('scene').innerHTML.includes(referral+' 的录用概率'));
}
state.employed=true;state.job=JOBS[0];state.day=31;
assert(payScheduleText().includes('第 7、14、21'));
state.progressPhase='stage2';state.performance={week:2,nextReviewDay:38,samples:[],history:[]};
renderWork();
assert(document.getElementById('scene').innerHTML.includes('下次为第 38 天'));
assert(!document.getElementById('scene').innerHTML.includes('每逢第 7、14'));

const unusual=path.resolve('folder # 100%','index.html');
assert.equal(new URL('assets/music/test.mp3',pathToFileURL(unusual)).hash,'');
const launcher=fs.readFileSync('tests/fixtures/legacy-launchers/START_BALANCE_FULLSCREEN.vbs','utf8');
assert(launcher.includes('"#", "%23"')&&launcher.includes('"%", "%25"'));
for(const file of ['tests/fixtures/legacy-launchers/START_BALANCE_WINDOWS.bat','scripts/server.mjs','scripts/serve.py']){
  const source=fs.readFileSync(file,'utf8');assert(!source.includes('version=1.4.5'));assert(!source.includes('BALANCE v1.4.5'));
}
console.log('PASS maintenance: failed save/quit/restart/unload, recovery, queue preservation, four-mode copy, payroll dates, encoded paths, launch versions');
