import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import vm from 'node:vm';
import {fileURLToPath} from 'node:url';
import {openDesktop,until} from './helpers/desktop.mjs';
import {encodeBal,decodeBal} from '../js/core/bal-file.js';
import {JOBS} from '../js/data/catalog.js';

const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const output=path.join(root,'artifacts/v1.4.9/presentation-bal');fs.mkdirSync(output,{recursive:true});
const factory=fs.readFileSync(path.join(root,'js/core/state.js'),'utf8').match(/export const defaultState = \(\) => \(([\s\S]*?)\);/)[1];
const fresh=patch=>JSON.parse(JSON.stringify({...new vm.Script('('+factory+')').runInNewContext(),difficultyChosen:true,rentDueDay:99,...patch}));
const key='balance-survival-v1-2-3',results=[];
const only=process.argv.find(s=>s.startsWith('--case='))?.slice(7);
const stored=p=>p.evaluate(key=>JSON.parse(localStorage.getItem(key)),key);
const idle=p=>p.waitForFunction(()=>!document.body.classList.contains('bal-action-busy'));
async function run(name,fn){if(only&&!name.includes(only))return;const begin=Date.now();
  try{await fn();results.push({name,passed:true,ms:Date.now()-begin});console.log('V148 PASS '+name);}
  catch(error){results.push({name,passed:false,ms:Date.now()-begin,error:error.stack});console.error('V148 FAIL '+name+'\n'+error.stack);throw error;}}
async function withGame(seed,fn,{editor=false}={}){
  const app=await openDesktop({root,output,editor,reducedMotion:false});const p=app.page,errors=[];p.on('pageerror',e=>errors.push(e.message));
  try{
    if(!editor){
      await app.context.addInitScript(({seed,key})=>{Math.random=()=>.99;if(!sessionStorage.getItem('v148-seeded')){localStorage.setItem(key,JSON.stringify(seed));sessionStorage.setItem('v148-seeded','1');}},{seed,key});
      await p.reload();await p.locator('#introStart').click();await p.locator('#introOverlay').waitFor({state:'hidden'});
      await p.waitForFunction(()=>!document.body.classList.contains('is-intro'));
      if(await p.locator('#eventOverlay.show').count())await p.locator('#eventChoices button').first().click();
    }
    await fn(p,app);assert.deepEqual(errors,[]);
  }catch(error){await p.screenshot({path:path.join(output,'failure.png')}).catch(()=>{});throw error;}
  finally{await app.stop();}
}
async function nav(p,main,tab){await idle(p);await p.locator('[data-main="'+main+'"]').click();if(tab)await p.locator('[data-tab="'+tab+'"]').click();}
async function menu(p){await idle(p);if(!await p.locator('#pauseOverlay').evaluate(n=>n.classList.contains('open')))await p.locator('#pauseMenuBtn').click();}
async function choice(p,name,cancel=false){await p.evaluate(({name,cancel})=>chrome.webview.postMessage({type:'balance-test-file-choice',name,cancel}),{name,cancel});}
function download(app,name,bytes){const folder=path.join(app.profile,'downloads');fs.mkdirSync(folder,{recursive:true});const file=path.join(folder,name);if(bytes)fs.writeFileSync(file,bytes);return file;}
async function pick(p,app,name,bytes){download(app,name,bytes);await menu(p);await choice(p,name);await p.locator('#pauseImport').click();await until(async()=>!(await p.locator('#pauseImport').isDisabled()),'file import completes');}
async function apply(p){const loaded=p.waitForEvent('load');await p.locator('#balImportApply').click();await loaded;await p.locator('#introStart').waitFor({state:'visible'});}

try{
 await run('main and secondary transitions merge rapid requests and preserve game time',()=>withGame(fresh(),async p=>{
   const before=await stored(p);
   await p.locator('[data-main="shop"]').click();assert(await p.locator('#boardWorkspace').evaluate(n=>n.classList.contains('bal-route-main')));
   await p.locator('[data-tab="housing"]').click();assert(await p.locator('#boardWorkspace').evaluate(n=>n.classList.contains('bal-route-sub')));
   await p.evaluate(()=>{for(const section of ['home','social','shop','city'])document.querySelector('[data-main="'+section+'"]').click();});
   await p.waitForFunction(()=>!document.getElementById('boardWorkspace').hasAttribute('aria-busy'));
   assert.equal((await stored(p)).currentTab,'city');const after=await stored(p);assert.equal(after.day,before.day);assert.equal(after.hour,before.hour);assert.equal(after.cash,before.cash);
   await menu(p);await p.locator('#pauseReduceMotion').check();await p.locator('#pauseReturn').click();await p.locator('[data-main="home"]').click();
   assert.equal(await p.locator('#boardWorkspace').getAttribute('aria-busy'),null);
 }));
 await run('sleep fades to black and settles a day and wages exactly once',()=>withGame(fresh({day:6,hour:20,cash:10000,wageAccrued:400}),async p=>{
   await p.getByRole('button',{name:/^睡觉/}).evaluate(n=>{n.click();n.click();});
   await p.waitForFunction(()=>document.getElementById('balActionOverlay')?.dataset.phase==='wake');
   assert.equal((await stored(p)).day,7);assert.equal((await stored(p)).cash,10400);
   const opacity=await p.locator('#balActionOverlay').evaluate(n=>Number(getComputedStyle(n).opacity));assert(opacity>.8);
   await p.screenshot({path:path.join(output,'sleep-blackout.png')});await idle(p);
   assert.equal((await stored(p)).day,7);assert.equal((await stored(p)).wageAccrued,0);assert.equal(await p.locator('#eventOverlay.show').count(),0);
 }));
 await run('working and eating each show their own scene without repeating the action',()=>withGame(fresh({day:30,hour:8,progressPhase:'stage2',employed:true,job:JOBS.find(j=>j.id==='office'),energy:100,health:100,stress:5,performance:{week:1,nextReviewDay:37,samples:[],history:[],last:null}}),async p=>{
   await nav(p,'city','work');await p.getByRole('button',{name:/^完成今天的正式班次/}).evaluate(n=>{n.click();n.click();});
   await p.locator('#balActionOverlay[data-kind="work"].open').waitFor();assert.equal((await stored(p)).totalShifts,1);
   await p.screenshot({path:path.join(output,'work-scene.png')});await idle(p);assert.equal((await stored(p)).lastShiftDay,30);
 }));
 await run('meal animation removes one portion and updates satiety once',()=>withGame(fresh(),async p=>{
   await nav(p,'home','inventory');const before=await stored(p);await p.locator('[data-action="eat"]').first().evaluate(n=>{n.click();n.click();});
   await p.locator('#balActionOverlay[data-kind="eat"].open').waitFor();const after=await stored(p);
   assert.equal(after.inventory.reduce((n,b)=>n+b.qty,0),before.inventory.reduce((n,b)=>n+b.qty,0)-1);assert(after.hunger>before.hunger);
   await p.screenshot({path:path.join(output,'meal-scene.png')});await idle(p);
 }));
 await run('rest tidy walk and reduced-motion preference retain their real effects',()=>withGame(fresh(),async p=>{
   for(const [pattern,kind] of [[/^休息/,'rest'],[/^整理房间/,'tidy']]){
     await p.getByRole('button',{name:pattern}).click();assert.equal(await p.locator('#balActionOverlay').getAttribute('data-kind'),kind);await idle(p);
   }
   await nav(p,'city','city');await p.getByRole('button',{name:/^在街区散步/}).click();assert.equal(await p.locator('#balActionOverlay').getAttribute('data-kind'),'walk');await idle(p);
   await menu(p);await p.locator('#pauseReduceMotion').check();await p.locator('#pauseReturn').click();await nav(p,'home','home');
   await p.getByRole('button',{name:/^休息/}).click();assert.equal(await p.locator('#balActionOverlay').evaluate(n=>n.classList.contains('open')),false);
   await p.reload();assert.equal(await p.locator('#pauseReduceMotion').isChecked(),true);
 }));
 await run('game menu retains all old entries and exports a real binary bal file',()=>withGame(fresh({day:5,cash:34567}),async(p,app)=>{
   await menu(p);for(const id of ['pauseReturn','pauseSave','pauseFullscreen','pauseWallpaper','pauseReset','pauseQuit','pauseExport','pauseImport'])assert(await p.locator('#'+id).isVisible());
   await p.screenshot({path:path.join(output,'save-menu.png')});await choice(p,'exported.bal');await p.locator('#pauseExport').click();
   const file=download(app,'exported.bal');await until(()=>fs.existsSync(file),'native bal file written');
   const bytes=fs.readFileSync(file),decoded=await decodeBal(bytes);assert.equal(decoded.progress.cash,34567);assert.equal(decoded.progress.day,5);assert.throws(()=>JSON.parse(bytes.toString('utf8')));
   assert.equal(JSON.parse(await p.evaluate(key=>localStorage.getItem(key),key)).cash,34567,'automatic save remains normal JSON');
   fs.copyFileSync(file,path.join(output,'exported-example.bal'));
 }));
 await run('renamed bal import can be inspected and cancelled without changing progress',()=>withGame(fresh(),async(p,app)=>{
   const before=await p.evaluate(key=>localStorage.getItem(key),key);const bytes=await encodeBal(fresh({day:9,cash:98765}));
   await pick(p,app,'旅行存档 # 100%.txt',bytes);await p.locator('#balImportOverlay.open').waitFor();
   assert((await p.locator('#balImportDetails').innerText()).includes('98,765'));assert.equal(await p.evaluate(key=>localStorage.getItem(key),key),before);
   await p.keyboard.press('Escape');assert.equal(await p.locator('#balImportOverlay').isVisible(),false);assert.equal(app.host().fullScreen,true);
   assert.equal(await p.evaluate(key=>localStorage.getItem(key),key),before);
 }));
 await run('import applies on reload keeps a backup and preserves local media and preferences',()=>withGame(fresh({day:5,cash:43210}),async(p,app)=>{
   await p.evaluate(async()=>{localStorage.setItem('balance-v148-preference-sentinel','keep');const {putAsset}=await import('/js/ui/local-assets.js');await putAsset({id:'v148-sentinel',blob:new Blob(['unchanged media'])});});
   await pick(p,app,'restore.bal',await encodeBal(fresh({day:12,cash:65432,sound:false})));
   await p.screenshot({path:path.join(output,'import-confirmation.png')});await apply(p);
   assert.equal((await stored(p)).cash,65432);assert.equal((await stored(p)).day,12);assert.equal((await stored(p)).sound,true);
   const backup=await p.evaluate(key=>JSON.parse(localStorage.getItem(key+':import-backup')),key);assert.equal(backup.cash,43210);
   assert.equal(await p.evaluate(()=>localStorage.getItem('balance-v148-preference-sentinel')),'keep');
   assert.equal(await p.evaluate(async()=>{const {getAsset}=await import('/js/ui/local-assets.js');return (await getAsset('v148-sentinel')).blob.text();}),'unchanged media');
 }));
 await run('damaged and fake bal files are rejected without overwriting progress',()=>withGame(fresh(),async(p,app)=>{
   const before=await p.evaluate(key=>localStorage.getItem(key),key);const bytes=await encodeBal(fresh());bytes[bytes.length-1]^=1;
   for(const [name,value,expected] of [['damaged.bal',bytes,'校验失败'],['fake.bal',Buffer.from(JSON.stringify(fresh())),'不是 BALANCE']]){
     await pick(p,app,name,value);assert((await p.locator('#pauseSaveMessage').innerText()).includes(expected));assert.equal(await p.evaluate(key=>localStorage.getItem(key),key),before);
   }
 }));
 await run('file dialog cancellation and export write failure preserve progress',()=>withGame(fresh(),async(p,app)=>{
   await menu(p);const before=await p.evaluate(key=>localStorage.getItem(key),key);
   await choice(p,'cancel.bal',true);await p.locator('#pauseExport').click();await p.waitForFunction(()=>document.getElementById('pauseSaveMessage').textContent.includes('取消导出'));
   assert(!fs.existsSync(download(app,'cancel.bal')));await choice(p,'cancel.bal',true);await p.locator('#pauseImport').click();await p.waitForFunction(()=>document.getElementById('pauseSaveMessage').textContent.includes('取消导入'));
   fs.mkdirSync(download(app,'directory.bal'));await choice(p,'directory.bal');await p.locator('#pauseExport').click();await p.waitForFunction(()=>document.getElementById('pauseSaveMessage').textContent.includes('导出失败'));
   assert.equal(await p.evaluate(key=>localStorage.getItem(key),key),before);assert(!fs.readdirSync(path.join(app.profile,'downloads')).some(n=>n.endsWith('.tmp')));
 }));
 await run('failed import backup or save leaves current progress and confirmation intact',()=>withGame(fresh({cash:45678}),async(p,app)=>{
   await pick(p,app,'write-failure.bal',await encodeBal(fresh({cash:99999})));
   const before=await p.evaluate(key=>localStorage.getItem(key),key);
   for(const backup of [true,false]){
     await p.evaluate(({key,backup})=>{window.restoreStorage??=Storage.prototype.setItem;Storage.prototype.setItem=function(k,v){if(k===(backup?key+':import-backup':key))throw new DOMException('test quota','QuotaExceededError');return window.restoreStorage.call(this,k,v);};},{key,backup});
     await p.locator('#balImportApply').click();assert((await p.locator('#balImportStatus').innerText()).includes('当前进度已保留'));
     assert.equal(await p.evaluate(key=>localStorage.getItem(key),key),before);assert(await p.locator('#balImportOverlay').isVisible());
   }
   await p.evaluate(()=>{Storage.prototype.setItem=window.restoreStorage;});await p.locator('#balImportCancel').click();
 }));
 await run('official editor reads modifies and exports the same portable bal format',()=>withGame(null,async(p,app)=>{
   download(app,'editor-input.bal',await encodeBal(fresh({cash:22222,day:8})));
   await p.locator('[data-panel="backups"]').click();await choice(p,'editor-input.bal');await p.locator('#importBalBtn').click();
   await p.waitForFunction(()=>document.querySelector('.messages').textContent.includes('已导入'));
   await p.locator('[data-panel="advanced"]').click();const draft=JSON.parse(await p.locator('#jsonEditor').inputValue());draft.cash=33333;
   await p.locator('#jsonEditor').fill(JSON.stringify(draft));await p.locator('#applyJson').click();await p.locator('[data-panel="backups"]').click();
   await choice(p,'editor-output.bal');await p.locator('#exportBalBtn').click();const file=download(app,'editor-output.bal');await until(()=>fs.existsSync(file),'editor exports bal');
   assert.equal((await decodeBal(fs.readFileSync(file))).progress.cash,33333);
 },{editor:true}));
}catch{process.exitCode=1;}
finally{fs.writeFileSync(path.join(output,only?'report-'+only+'.json':'report.json'),JSON.stringify({scope:'Actual v1.4.9 WPF/WebView2 scenes and native BAL file bridge',results,passed:results.filter(x=>x.passed).length,failed:results.filter(x=>!x.passed).length},null,2));console.log('V148 RESULT '+results.filter(x=>x.passed).length+'/'+results.length);}
