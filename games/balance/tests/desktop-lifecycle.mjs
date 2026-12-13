/** Native-window, fault-injection, offline and packaged-path acceptance. */
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {spawn} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {openDesktop,until} from './helpers/desktop.mjs';

const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const output=path.join(root,'artifacts/desktop-acceptance/lifecycle');
fs.mkdirSync(output,{recursive:true});
const key='balance-survival-v1-2-3';
const results=[];
const only=process.argv.find(s=>s.startsWith('--case='))?.slice(7);
const delay=ms=>new Promise(resolve=>setTimeout(resolve,ms));
function inside(target){const rel=path.relative(output,path.resolve(target));assert(rel&&!rel.startsWith('..')&&!path.isAbsolute(rel),'test path must stay inside '+output);return target;}
async function run(name,fn){
  if(only&&!name.includes(only))return;
  const begin=Date.now();
  try{await fn();results.push({name,passed:true,ms:Date.now()-begin});console.log('NATIVE PASS '+name);}
  catch(error){results.push({name,passed:false,ms:Date.now()-begin,error:error.stack});console.error('NATIVE FAIL '+name+'\n'+error.stack);throw error;}
}
async function start(app){
  await app.page.locator('#introStart').click();await app.page.locator('#introOverlay').waitFor({state:'hidden'});
  await app.page.waitForFunction(()=>!document.body.classList.contains('is-intro'));
  if(await app.page.locator('#eventOverlay.show').count())await app.page.locator('#eventChoices button').first().click();
  await app.page.evaluate(()=>{Math.random=()=>.99;});
}
async function nativeClose(app){
  await app.page.evaluate(()=>chrome.webview.postMessage({type:'balance-test-close'}));
  await until(()=>app.child.exitCode!==null,'native close');assert.equal(app.child.exitCode,0);
}
async function stored(app){return app.page.evaluate(key=>JSON.parse(localStorage.getItem(key)),key);}
async function withApp(fn){
  const app=await openDesktop({root,output});const errors=[];app.page.on('pageerror',e=>errors.push(e.message));
  try{await fn(app);assert.deepEqual(errors,[]);}
  catch(error){await app.page.screenshot({path:path.join(output,'failure.png')}).catch(()=>{});throw error;}
  finally{await app.stop();}
}
let testPackage;
function packageCopy(){
  if(testPackage)return testPackage;
  const base=inside(fs.mkdtempSync(path.join(output,'package-')));
  testPackage=inside(path.join(base,'中文 # 100% 目录'));
  fs.cpSync(path.join(root,'release/BALANCE_WebView_Preview'),testPackage,{recursive:true});
  return testPackage;
}
async function errorLaunch({executable,env,expected}){
  const profile=inside(fs.mkdtempSync(path.join(output,'error-profile-')));
  const child=spawn(executable??path.join(root,'release/BALANCE_WebView_Preview/BALANCE.exe'),
    ['--test-mode','--user-data-dir='+profile],{stdio:'ignore',env:{...process.env,...env}});
  const record=path.join(profile,'balance-host.json');
  try{
    const state=await until(()=>{try{const s=JSON.parse(fs.readFileSync(record,'utf8'));return s.statusText.includes(expected)?s:null;}catch{return null;}},'friendly startup error');
    assert.equal(state.ready,false);assert.equal(child.exitCode,null);
    assert(state.statusText.includes('无法启动'));fs.writeFileSync(path.join(output,'startup-'+expected.replace(/[^a-z]/gi,'x')+'.json'),JSON.stringify(state,null,2));
  }finally{if(child.exitCode===null&&child.signalCode===null){child.kill();await until(()=>child.exitCode!==null||child.signalCode!==null,'error process cleanup');}}
}

try{
  await run('window resize maximize minimize and full screen restore',()=>withApp(async app=>{
    const p=app.page;await start(app);await p.locator('#pauseMenuBtn').click();await p.locator('#pauseFullscreen').click();
    await until(()=>app.host()?.fullScreen===false,'windowed mode');await p.locator('#pauseReturn').click();
    const send=action=>p.evaluate(action=>chrome.webview.postMessage({type:'balance-test-window',action}),action);
    await send('resize');await until(()=>Math.abs(app.host()?.width-900)<2,'900 wide native window');
    await p.waitForFunction(()=>document.documentElement.scrollWidth<=innerWidth+2);
    await p.screenshot({path:path.join(output,'window-900x650.png')});
    await send('maximize');await until(()=>app.host()?.windowState==='Maximized','native maximized');
    assert.equal(await p.evaluate(()=>Boolean(document.fullscreenElement)),false);
    await send('minimize');await until(()=>app.host()?.windowState==='Minimized','native minimized');
    await send('restore');await until(()=>app.host()?.windowState==='Maximized','native restored to previous maximized state');
    await send('resize');await until(()=>app.host()?.windowState==='Normal'&&Math.abs(app.host()?.width-900)<2,'normal window after restore');
    await p.locator('#pauseMenuBtn').click();await p.locator('#pauseFullscreen').click();
    await until(()=>app.host()?.fullScreen===true,'full screen from resized window');
    await p.locator('#pauseFullscreen').click();await until(()=>app.host()?.fullScreen===false,'restored from full screen');
    assert(Math.abs(app.host().width-900)<2);assert(Math.abs(app.host().height-650)<2);
  }));

  await run('native close timeout stays visible and can recover',()=>withApp(async app=>{
    const p=app.page;await start(app);
    await p.evaluate(()=>{
      window.testOriginalPost=chrome.webview.postMessage.bind(chrome.webview);
      chrome.webview.postMessage=message=>{if(message?.type!=='balance-close-save-result')window.testOriginalPost(message);};
      chrome.webview.postMessage({type:'balance-test-close'});chrome.webview.postMessage({type:'balance-test-close'});
    });
    await until(()=>app.host()?.saveFailed,'close acknowledgment timeout');
    await p.waitForFunction(()=>document.getElementById('pauseSaveMessage').textContent.includes('保存超时'));
    assert(await p.locator('#pauseOverlay').isVisible());assert.equal(app.child.exitCode,null);
    await p.evaluate(()=>{chrome.webview.postMessage=window.testOriginalPost;});await nativeClose(app);
  }));

  await run('offline local resources and self-contained .NET startup',async()=>{
    const app=await openDesktop({root,output,env:{DOTNET_ROOT:path.join(output,'no-global-dotnet'),DOTNET_MULTILEVEL_LOOKUP:'0'}});
    try{
      await app.context.setOffline(true);await app.page.reload();await start(app);
      await app.page.waitForFunction(()=>{const a=document.getElementById('musicAudio');return a.currentTime>0&&!a.paused;});
      await app.page.getByRole('button',{name:/^休息2小时/}).click();assert.equal((await stored(app)).hour,10);
      assert.equal(new URL(app.page.url()).host,'balance.test');
      await nativeClose(app);
    }finally{await app.stop();}
  });

  await run('renderer crash recovers last save after EXE restart',async()=>{
    let app=await openDesktop({root,output});const profile=app.profile;
    try{
      await start(app);await app.page.getByRole('button',{name:/^休息2小时/}).click();const checkpoint=await stored(app);
      const cdp=await app.context.newCDPSession(app.page);
      const crashing=cdp.send('Page.crash').catch(()=>{});await Promise.race([crashing,delay(1000)]);
      await until(()=>app.host()?.statusText.includes('渲染进程已停止'),'native renderer failure display');
      assert.equal(app.host().ready,false);await app.stop();
      app=await openDesktop({root,output,profile});await start(app);
      const restored=await stored(app);assert.equal(restored.hour,checkpoint.hour);assert.equal(restored.cash,checkpoint.cash);
      await nativeClose(app);
    }finally{await app.stop();}
  });

  await run('packaged Chinese hash percent path and directory relocation',async()=>{
    const first=packageCopy();let app=await openDesktop({root,output,executable:path.join(first,'BALANCE.exe')});const profile=app.profile;
    try{
      await start(app);await app.page.getByRole('button',{name:/^休息2小时/}).click();const checkpoint=await stored(app);await nativeClose(app);await app.stop();
      const moved=inside(path.join(path.dirname(first),'Game_Dev moved'));
      inside(first);inside(moved);
      await until(()=>{try{fs.renameSync(first,moved);return true;}catch(error){if(error.code==='EPERM'||error.code==='EBUSY')return false;throw error;}},'move owned test package');
      testPackage=moved;
      app=await openDesktop({root,output,profile,executable:path.join(moved,'BALANCE.exe')});await start(app);
      assert.equal((await stored(app)).hour,checkpoint.hour);assert.equal((await stored(app)).cash,checkpoint.cash);
      await nativeClose(app);
    }finally{await app.stop();}
  });

  await run('editor game quit retains menu on save failure and retries native close',async()=>{
    let app=await openDesktop({root,output,editor:true});
    try{
      const p=app.page;
      await p.locator('#saveBtn').click();await p.locator('#gameBtn').click();
      await p.locator('#introStart').waitFor({state:'visible'});await start(app);
      await p.getByRole('button',{name:/^休息2小时/}).click();
      const checkpoint=await stored(app);
      await p.locator('#pauseMenuBtn').click();
      await p.evaluate(()=>{
        window.testOriginalStorageWrite=Storage.prototype.setItem;
        Storage.prototype.setItem=function(){throw new DOMException('initial save failure','QuotaExceededError');};
      });
      await p.locator('#pauseQuit').click();
      assert.equal(app.child.exitCode,null);assert(await p.locator('#pauseOverlay').isVisible());
      assert.equal(await p.locator('#pauseQuit').isDisabled(),false);
      assert.match(await p.locator('#pauseSaveMessage').innerText(),/保存失败/);
      await p.evaluate(key=>{
        let writes=0;
        Storage.prototype.setItem=function(name,value){
          if(name===key&&++writes===2)throw new DOMException('native handshake save failure','QuotaExceededError');
          return window.testOriginalStorageWrite.call(this,name,value);
        };
      },key);
      await p.locator('#pauseQuit').click();
      await until(()=>app.host()?.saveFailed,'native second-save failure after editor navigation');
      await p.waitForFunction(()=>!document.getElementById('pauseQuit').disabled);
      assert.equal(app.child.exitCode,null);assert(await p.locator('#pauseOverlay').isVisible());
      assert.match(await p.locator('#pauseSaveMessage').innerText(),/保存失败/);
      assert(!(await p.locator('#pauseSaveMessage').innerText()).includes('浏览器不允许'));
      await p.locator('#pauseReturn').click();assert.equal(await p.locator('#pauseOverlay').isVisible(),false);
      await p.locator('#pauseMenuBtn').click();assert(await p.locator('#pauseOverlay').isVisible());
      assert.equal(await p.locator('#pauseQuit').isDisabled(),false);
      await p.screenshot({path:path.join(output,'editor-quit-save-failure.png')});
      await p.evaluate(()=>{Storage.prototype.setItem=window.testOriginalStorageWrite;});
      const profile=app.profile;
      await p.locator('#pauseQuit').click();await until(()=>app.child.exitCode!==null,'retry menu quit closes native process');
      assert.equal(app.child.exitCode,0);await app.stop();
      app=await openDesktop({root,output,profile});
      const resumed=await stored(app);assert.equal(resumed.hour,checkpoint.hour);assert.equal(resumed.cash,checkpoint.cash);
      await nativeClose(app);
    }finally{await app.stop();}
  });

  await run('missing WebView runtime gives a clear startup error',async()=>{
    const absent=inside(path.join(output,'absent-runtime'));fs.mkdirSync(absent,{recursive:true});
    await errorLaunch({env:{WEBVIEW2_BROWSER_EXECUTABLE_FOLDER:absent},expected:'WebView2 Runtime'});
  });

  await run('missing packaged resources gives a clear startup error',async()=>{
    const directory=packageCopy(),html=inside(path.join(directory,'wwwroot/index.html')),disabled=inside(html+'.disabled');
    fs.renameSync(html,disabled);
    try{await errorLaunch({executable:path.join(directory,'BALANCE.exe'),expected:'缺少 wwwroot/index.html'});}
    finally{fs.renameSync(disabled,html);}
  });
}catch{process.exitCode=1;}
finally{
  fs.writeFileSync(path.join(output,only?'report-'+only+'.json':'report.json'),JSON.stringify({scope:'Actual native WebView lifecycle, fault injection, packaging',results,passed:results.filter(r=>r.passed).length,failed:results.filter(r=>!r.passed).length},null,2));
  console.log('NATIVE RESULT '+results.filter(r=>r.passed).length+'/'+results.length);
}
