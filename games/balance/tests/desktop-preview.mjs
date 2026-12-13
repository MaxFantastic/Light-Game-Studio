/** Limited preview check against the actual WPF/WebView2 executable; no player data. */
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {spawn} from 'node:child_process';
import {chromium} from 'playwright';

const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const output=path.join(root,'artifacts','desktop-preview');
fs.mkdirSync(output,{recursive:true});
const profile=fs.mkdtempSync(path.join(output,'profile-'));
const executable=path.join(root,'release','BALANCE_WebView_Preview','BALANCE.exe');
const key='balance-survival-v1-2-3';
const report={scope:'WebView desktop preview smoke; not full acceptance',profile,executable,checks:[],passed:false};
let child,browser,page;
const errors=[];
const delay=ms=>new Promise(resolve=>setTimeout(resolve,ms));
async function until(fn,description){
  for(let i=0;i<160;i++){const value=await fn();if(value)return value;await delay(100);}
  throw Error('Timeout: '+description);
}
function host(){try{return JSON.parse(fs.readFileSync(path.join(profile,'balance-host.json'),'utf8'));}catch{return null;}}
function pass(name){report.checks.push(name);console.log('DESKTOP PASS '+name);}
async function launch(){
  // Remove only this test's stale debugging port file before restarting its own profile.
  const portFile=path.join(profile,'EBWebView','DevToolsActivePort');
  if(fs.existsSync(portFile))fs.unlinkSync(portFile);
  child=spawn(executable,['--test-mode','--user-data-dir='+profile],{stdio:'ignore'});
  child.on('error',error=>errors.push(error.message));
  const port=await until(()=>{try{const value=Number(fs.readFileSync(portFile,'utf8').split(/\r?\n/)[0]);return value>0?value:null;}catch(error){if(['ENOENT','EBUSY','EPERM'].includes(error.code))return null;throw error;}},'readable WebView2 debug endpoint');
  browser=await chromium.connectOverCDP('http://127.0.0.1:'+port,{noDefaults:true,timeout:15000});
  page=await until(()=>browser.contexts()[0]?.pages().find(p=>p.url().startsWith('https://balance.test/')),'local game page');
  page.setDefaultTimeout(12000);
  page.on('pageerror',error=>errors.push(error.message));
  await page.locator('#introStart').waitFor({state:'visible'});
  await until(()=>host()?.ready,'native navigation ready');
}
async function start(){
  await page.locator('#introStart').click();
  await page.locator('#introOverlay').waitFor({state:'hidden'});
  await page.waitForFunction(()=>!document.body.classList.contains('is-intro'));
  if(await page.locator('#eventOverlay.show').count())await page.locator('#eventChoices button').first().click();
}
try{
  await launch();
  report.runtime=host().runtime;
  assert.match(page.url(),/^https:\/\/balance\.test\/index\.html$/);
  assert.equal(await page.locator('#difficultySelect option').count(),3);
  await page.screenshot({path:path.join(output,'intro.png')});
  pass('actual .NET/WPF host loads original local modules and three difficulty choices');
  await page.locator('#difficultySelect').selectOption('normal');
  await start();
  await page.waitForFunction(()=>Boolean(document.fullscreenElement));
  await until(()=>host()?.fullScreen,'native full screen');
  const geometry=await page.evaluate(()=>({width:innerWidth,height:innerHeight,screenWidth:screen.width,screenHeight:screen.height}));
  assert(geometry.width>=geometry.screenWidth-3&&geometry.height>=geometry.screenHeight-3,JSON.stringify(geometry));
  report.fullscreen=geometry;
  pass('start enters actual borderless full screen');
  await page.evaluate(()=>{Math.random=()=>.99;});
  await page.getByRole('button',{name:/^休息2小时/}).click();
  const saved=await page.evaluate(key=>JSON.parse(localStorage.getItem(key)),key);
  assert.equal(saved.hour,10);assert.equal(saved.difficulty,'normal');
  pass('existing rest action advances game time and saves new WebView progress');
  for(const tab of ['city','social','shop','journal','home']){
    await page.locator('[data-main="'+tab+'"]').click();
    assert(await page.locator('[data-main="'+tab+'"]').evaluate(node=>node.classList.contains('active')));
  }
  pass('all five main sections respond');
  await page.waitForFunction(()=>{const a=document.querySelector('audio');return a&&!a.paused&&a.currentTime>0&&a.readyState>=2;});
  pass('bundled Lullaby decodes and plays');
  await page.locator('#pauseMenuBtn').click();
  await page.locator('#pauseSave').click();
  assert.match(await page.locator('#pauseSaveMessage').innerText(),/^已保存/);
  await page.locator('#pauseFullscreen').click();
  await until(()=>host()?.fullScreen===false,'restored native window');
  await page.waitForFunction(()=>!document.fullscreenElement);
  await page.locator('#pauseReturn').click();
  await page.screenshot({path:path.join(output,'game-window.png')});
  pass('manual save and menu full screen restore work');
  // Exercise the native Closing handshake directly, independent of the game's quit button.
  await page.evaluate(()=>{
    window.balanceTestOriginalSetItem=Storage.prototype.setItem;
    Storage.prototype.setItem=function(){throw new DOMException('test only','QuotaExceededError');};
    chrome.webview.postMessage({type:'balance-test-close'});
  });
  await until(()=>host()?.saveFailed,'native save failure guard');
  assert.equal(child.exitCode,null);
  pass('native close is blocked when saving fails');
  await page.evaluate(()=>{Storage.prototype.setItem=window.balanceTestOriginalSetItem;});
  const processToClose=child;
  await page.evaluate(()=>chrome.webview.postMessage({type:'balance-test-close'}));
  await until(()=>processToClose.exitCode!==null,'native close after recovery');
  assert.equal(processToClose.exitCode,0);
  browser=null;
  pass('native close saves successfully after recovery');
  await launch();
  const resumed=await page.evaluate(key=>JSON.parse(localStorage.getItem(key)),key);
  assert.equal(resumed.hour,saved.hour);assert.equal(resumed.cash,saved.cash);
  assert.equal(await page.locator('#difficultyPicker').isVisible(),false);
  await start();
  pass('restarting EXE resumes its own saved progress');
  await page.locator('#pauseMenuBtn').click();
  await page.locator('#pauseQuit').click();
  await until(()=>child.exitCode!==null,'game save and quit');
  assert.equal(child.exitCode,0);
  pass('game menu save and quit closes the desktop program');
  assert.deepEqual(errors,[]);
  report.passed=true;
}catch(error){
  report.error=error.stack;
  console.error(error.stack);
  process.exitCode=1;
  await page?.screenshot({path:path.join(output,'failure.png')}).catch(()=>{});
}finally{
  report.errors=errors;
  if(child&&child.exitCode===null)child.kill();
  await browser?.close().catch(()=>{});
  fs.writeFileSync(path.join(output,'report.json'),JSON.stringify(report,null,2));
}
