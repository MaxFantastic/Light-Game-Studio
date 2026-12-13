import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import vm from 'node:vm';
import {fileURLToPath} from 'node:url';
import {openDesktop,until} from './helpers/desktop.mjs';
import {createStockMarket} from '../js/core/stock-market.js';
import {decodeBal} from '../js/core/bal-file.js';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..'),output=path.join(root,'artifacts/v1.4.9/features');fs.mkdirSync(output,{recursive:true});
const factory=fs.readFileSync(path.join(root,'js/core/state.js'),'utf8').match(/export const defaultState = \(\) => \(([\s\S]*?)\);/)[1];
const fresh=(patch={})=>({...new vm.Script('('+factory+')').runInNewContext(),cash:10000,difficultyChosen:true,rentDueDay:99,progressPhase:'stage2',stockMarket:createStockMarket(1,123456),...patch});
const key='balance-survival-v1-2-3',results=[],only=process.argv.find(x=>x.startsWith('--case='))?.slice(7);
const stored=p=>p.evaluate(key=>JSON.parse(localStorage.getItem(key)),key);
async function start(p){await p.locator('#introStart').click();await p.locator('#introOverlay').waitFor({state:'hidden'});await p.waitForFunction(()=>!document.body.classList.contains('is-intro'));if(await p.locator('#eventOverlay.show').count())await p.locator('#eventChoices button').first().click();}
async function stocks(p){await p.locator('[data-main="city"]').click();await p.locator('[data-tab="stocks"]').click();await p.locator('#stockQuantity').waitFor();}
async function menu(p){if(!await p.locator('#pauseOverlay').evaluate(n=>n.classList.contains('open')))await p.locator('#pauseMenuBtn').click();}
async function order(p,side,shares){await p.locator('#stockQuantity').fill(String(shares));await p.locator(side==='buy'?'#stockBuy':'#stockSell').click();}
async function confirm(p){await p.locator('#stockTradeConfirm').click();await p.locator('#stockTradeOverlay').waitFor({state:'hidden'});}
async function choice(p,name){await p.evaluate(name=>chrome.webview.postMessage({type:'balance-test-file-choice',name}),name);}
async function run(name,fn){if(only&&!name.includes(only))return;const begin=Date.now();try{await fn();results.push({name,passed:true,ms:Date.now()-begin});console.log('V149 PASS '+name);}catch(e){results.push({name,passed:false,error:e.stack,ms:Date.now()-begin});console.error('V149 FAIL '+name+'\n'+e.stack);throw e;}}
async function withGame(seed,fn,{editor=false,startGame=true}={}){
 const app=await openDesktop({root,output,editor}),p=app.page,errors=[];p.on('pageerror',e=>errors.push(e.message));
 try{if(!editor){await app.context.addInitScript(({seed,key})=>{Math.random=()=>.99;if(!sessionStorage.getItem('v149-seeded')){localStorage.setItem(key,JSON.stringify(seed));sessionStorage.setItem('v149-seeded','1');}},{seed,key});await p.reload();if(startGame)await start(p);}await fn(p,app);assert.deepEqual(errors,[]);}catch(e){await p.screenshot({path:path.join(output,'failure.png'),fullPage:true}).catch(()=>{});fs.writeFileSync(path.join(output,'failure-state.json'),JSON.stringify({host:app.host(),errors,save:await stored(p).catch(()=>null)},null,2));throw e;}finally{await app.stop();}
}
try{
 await run('earlier stages observe six stocks and preserve the opening while game surfaces round',async()=>{
  for(const phase of ['survival','transition'])await withGame(fresh({progressPhase:phase}),async(p)=>{
   assert.equal(await p.locator('#introStart').evaluate(n=>getComputedStyle(n).borderRadius),'0px');await start(p);await stocks(p);
   assert.equal(await p.locator('[data-stock]').count(),6);assert(await p.locator('#stockBuy').isDisabled());assert(await p.locator('#stockSell').isDisabled());
   assert(parseFloat(await p.locator('.game-board').evaluate(n=>getComputedStyle(n).borderRadius))>=24);
   assert.equal((await stored(p)).cash,10000);
  },{startGame:false});
 });
 await run('trade cancellation and Escape preserve cash holdings focus and native fullscreen',()=>withGame(fresh(),async(p,app)=>{
  await stocks(p);const before=await stored(p);await order(p,'buy',10);assert(await p.locator('#stockTradeOverlay').isVisible());
  assert.equal(await p.locator('#stockTradeCancel').evaluate(n=>n===document.activeElement),true);await p.keyboard.press('Escape');
  await p.locator('#stockTradeOverlay').waitFor({state:'hidden'});assert.equal(app.host().fullScreen,true);assert.deepEqual((await stored(p)).stockMarket,before.stockMarket);assert.equal((await stored(p)).cash,before.cash);
  await order(p,'buy',10);await p.locator('#stockTradeCancel').click();assert.equal((await stored(p)).cash,10000);
 }));
 await run('confirmed buy settles once and persists exact cost fees and cash',()=>withGame(fresh(),async(p)=>{
  await stocks(p);await order(p,'buy',10);await p.evaluate(()=>{document.getElementById('stockTradeConfirm').click();document.getElementById('stockTradeConfirm').click();});await p.locator('#stockTradeOverlay').waitFor({state:'hidden'});
  const s=await stored(p);assert.equal(s.cash,9815);assert.deepEqual(s.stockMarket.holdings.consumer,{shares:10,costCents:18500});assert.equal(s.stockMarket.trades.length,1);assert.equal(s.hour,8);assert.equal(s.day,1);assert.equal(await p.locator('#stockHeldShares').innerText(),'10 股');
  await p.screenshot({path:path.join(output,'exchange-held.png'),fullPage:true});
 }));
 await run('partial sales account for cost and reject overselling fractional and empty orders',()=>withGame(fresh(),async(p)=>{
  await stocks(p);await order(p,'buy',10);await confirm(p);await order(p,'sell',20);assert.match(await p.locator('#stockOrderStatus').innerText(),/持仓不足/);
  await order(p,'buy',1.5);assert.match(await p.locator('#stockOrderStatus').innerText(),/整数股数/);
  await p.locator('#stockQuantity').fill('');await p.locator('#stockBuy').click();assert.match(await p.locator('#stockOrderStatus').innerText(),/整数股数/);
  await order(p,'sell',4);await confirm(p);const s=await stored(p);assert.equal(s.cash,9887.6);assert.deepEqual(s.stockMarket.holdings.consumer,{shares:6,costCents:11100});assert.equal(s.stockMarket.realizedCents,-140);
 }));
 await run('storage failure retains confirmation and retries without losing or duplicating funds',()=>withGame(fresh(),async(p)=>{
  await stocks(p);await order(p,'buy',10);const before=await stored(p);
  await p.evaluate(key=>{window.v149Set=Storage.prototype.setItem;Storage.prototype.setItem=function(k,v){if(k===key)throw new DOMException('quota','QuotaExceededError');return window.v149Set.call(this,k,v);};},key);
  await p.locator('#stockTradeConfirm').click();assert.match(await p.locator('#stockTradeStatus').innerText(),/保存失败/);assert.deepEqual(await stored(p),before);assert.equal(await p.locator('#stockHeldShares').innerText(),'0 股');
  await p.evaluate(()=>{Storage.prototype.setItem=window.v149Set;});await confirm(p);assert.equal((await stored(p)).cash,9815);assert.equal((await stored(p)).stockMarket.trades.length,1);
 }));
 await run('actual sleep settles six companies once and reload retains quotes seed and holdings',()=>withGame(fresh(),async(p)=>{
  await stocks(p);await order(p,'buy',10);await confirm(p);const before=await stored(p);
  await p.evaluate(async()=>{const {state,save}=await import('./js/core/state.js');state.hour=19;state.energy=90;save();});
  await p.locator('[data-main="home"]').click();await p.getByRole('button',{name:/睡觉/}).click();await p.waitForFunction(()=>!document.body.classList.contains('bal-action-busy'));
  const next=await stored(p);assert.equal(next.day,2);assert.equal(next.stockMarket.day,2);assert.equal(next.stockMarket.revision,before.stockMarket.revision+1);assert.equal(next.stockMarket.holdings.consumer.shares,10);
  assert(Object.values(next.stockMarket.companies).every(c=>c.history.length===2));await p.reload();await start(p);await stocks(p);assert.deepEqual((await stored(p)).stockMarket,next.stockMarket);
  await p.screenshot({path:path.join(output,'exchange-day-two.png'),fullPage:true});
 }));
 await run('native bal export import preview cancellation and apply preserve the entire portfolio',()=>withGame(fresh(),async(p,app)=>{
  await stocks(p);await order(p,'buy',10);await confirm(p);const checkpoint=await stored(p);const folder=path.join(app.profile,'downloads');fs.mkdirSync(folder,{recursive:true});
  await menu(p);await choice(p,'portfolio.bal');await p.locator('#pauseExport').click();const file=path.join(folder,'portfolio.bal');await until(()=>fs.existsSync(file),'real stock bal export');
  assert.deepEqual((await decodeBal(fs.readFileSync(file))).progress.stockMarket,checkpoint.stockMarket);
  await p.locator('#pauseReturn').click();await order(p,'sell',4);await confirm(p);const changed=await stored(p);
  await menu(p);await choice(p,'portfolio.bal');await p.locator('#pauseImport').click();await p.locator('#balImportOverlay.open').waitFor();await p.locator('#balImportCancel').click();assert.deepEqual((await stored(p)).stockMarket,changed.stockMarket);
  await choice(p,'portfolio.bal');await p.locator('#pauseImport').click();await p.locator('#balImportOverlay.open').waitFor();const loaded=p.waitForEvent('load');await p.locator('#balImportApply').click();await loaded;await p.locator('#introStart').waitFor();assert.deepEqual((await stored(p)).stockMarket,checkpoint.stockMarket);assert.equal((await stored(p)).cash,checkpoint.cash);
 }));
 await run('old saves without market fields keep progress and restart clears securities',()=>withGame((()=>{const s=fresh();delete s.stockMarket;return s;})(),async(p)=>{
  await stocks(p);assert.equal((await stored(p)).cash,10000);assert((await stored(p)).stockMarket);await order(p,'buy',10);await confirm(p);
  await menu(p);await p.locator('#pauseReset').click();await p.locator('#restartConfirm').click();await p.locator('#introStart').waitFor({state:'visible'});
  const s=await stored(p);assert.equal(s.cash,4860);assert.equal(s.day,1);assert(Object.values(s.stockMarket.holdings).every(h=>h.shares===0));
 }));
 await run('dedicated editor changes holdings and same-window game menu exits with the save intact',()=>withGame(null,async(p,app)=>{
  await p.locator('[data-panel="stocks"]').click();const row=p.locator('#stockEditorRows tr').filter({hasText:'禾丰生活'});
  await row.locator('[data-stock-field="shares"]').fill('50');await row.locator('[data-stock-field="cost"]').fill('1000');await row.locator('[data-stock-field="price"]').fill('22');
  await p.locator('[data-panel="stages"]').click();await p.locator('#phaseSelect').selectOption('stage2');await p.locator('#saveBtn').click();assert.match(await p.locator('#alerts').innerText(),/已保存/);
  assert.equal(await p.locator('.card').first().evaluate(n=>getComputedStyle(n).borderRadius),'0px');
  await p.locator('#gameBtn').click();await p.locator('#introStart').waitFor();await start(p);await stocks(p);assert.equal(await p.locator('#stockHeldShares').innerText(),'50 股');assert.equal((await stored(p)).stockMarket.companies.consumer.priceCents,2200);
  const profile=app.profile;await menu(p);await p.locator('#pauseQuit').click();await until(()=>app.child.exitCode!==null,'editor game menu exits');assert.equal(app.child.exitCode,0);await app.stop();
  const resumed=await openDesktop({root,output,profile});try{assert.equal((await stored(resumed.page)).stockMarket.holdings.consumer.shares,50);await resumed.page.evaluate(()=>chrome.webview.postMessage({type:'balance-test-close'}));await until(()=>resumed.child.exitCode!==null,'resumed native close');}finally{await resumed.stop();}
 },{editor:true}));
 await run('900px window keeps stock layout readable without page overflow and corners remain consistent',()=>withGame(fresh(),async(p,app)=>{
  await menu(p);await p.locator('#pauseFullscreen').click();await until(()=>app.host().fullScreen===false,'windowed');await p.locator('#pauseReturn').click();await p.evaluate(()=>chrome.webview.postMessage({type:'balance-test-window',action:'resize'}));await until(()=>Math.abs(app.host().width-900)<2,'900px');await stocks(p);
  const geometry=await p.evaluate(()=>({page:document.documentElement.scrollWidth,width:innerWidth,board:parseFloat(getComputedStyle(document.querySelector('.game-board')).borderRadius),card:parseFloat(getComputedStyle(document.querySelector('.stock-card')).borderRadius),continuous:CSS.supports('corner-shape','superellipse(1.25)')}));assert(geometry.page<=geometry.width+2);assert(geometry.board>=24);assert(geometry.card>=18);
  await p.screenshot({path:path.join(output,'exchange-windowed.png'),fullPage:true});fs.writeFileSync(path.join(output,'corner-geometry.json'),JSON.stringify(geometry,null,2));
  await order(p,'buy',10);await p.screenshot({path:path.join(output,'trade-confirmation.png')});await p.keyboard.press('Escape');
 }));
 await run('bill and ending states block direct order requests without changing balances',()=>withGame(fresh(),async(p)=>{
  await stocks(p);for(const patch of [{rentPending:true},{rentPending:false,ended:true}]){await p.evaluate(async patch=>{const {state}=await import('./js/core/state.js');Object.assign(state,patch);},patch);await order(p,'buy',10);assert.match(await p.locator('#stockOrderStatus').innerText(),/生存状态|到期账单/);assert.equal((await stored(p)).cash,10000);}
 }));
 await run('published stock bulletin and reading life news never reroll quotes',()=>withGame(fresh(),async(p)=>{
  await stocks(p);const market=(await stored(p)).stockMarket;await p.locator('[data-main="social"]').click();await p.locator('[data-tab="news"]').click();assert.equal(await p.locator('.stock-news-brief').count(),1);await p.locator('.news-read-btn').first().click();assert.deepEqual((await stored(p)).stockMarket,market);
  await stocks(p);for(const id of ['health','technology','property'])await p.locator('[data-stock="'+id+'"]').click();assert.deepEqual((await stored(p)).stockMarket,market);
 }));
}catch{process.exitCode=1;}
finally{fs.writeFileSync(path.join(output,only?'report-filtered.json':'report.json'),JSON.stringify({scope:'Actual WPF/WebView2 v1.4.9 stocks, rounded surfaces and save integration',results,passed:results.filter(x=>x.passed).length,failed:results.filter(x=>!x.passed).length},null,2));console.log('V149 RESULT '+results.filter(x=>x.passed).length+'/'+results.length);}
