/** Real browser acceptance; every fixture uses isolated browser storage. */
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import vm from 'node:vm';
import {spawn} from 'node:child_process';
import {once} from 'node:events';
import {fileURLToPath,pathToFileURL} from 'node:url';
import {chromium} from 'playwright';
import {JOBS} from '../js/data/catalog.js';
import {openDesktop} from './helpers/desktop.mjs';

const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const KEY='balance-survival-v1-2-3',args=process.argv.slice(2);
const channel=args.find(s=>s.startsWith('--browser='))?.split('=')[1]||process.env.BALANCE_BROWSER||(process.platform==='win32'?'msedge':'chromium');
const suite=args.find(s=>s.startsWith('--suite='))?.split('=')[1]||'all';
const filter=args.find(s=>s.startsWith('--filter='))?.slice(9);
const headed=args.includes('--headed');
const desktop=args.includes('--desktop');
const output=desktop?path.join(root,'artifacts','desktop-acceptance','gameplay'):path.join(root,'artifacts','browser',channel+(headed?'-headed':''));
fs.mkdirSync(output,{recursive:true});
const factory=fs.readFileSync(path.join(root,'js/core/state.js'),'utf8').match(/export const defaultState = (\(\) => \(\{[\s\S]*?\}\));/);
assert(factory,'default-state fixture factory missing');
const fresh=()=>JSON.parse(JSON.stringify(new vm.Script('('+factory[1]+')()').runInNewContext()));
const stage2=()=>({...fresh(),day:15,hour:12,cash:600000,rentDueDay:100,progressPhase:'stage2',difficulty:'normal',difficultyChosen:true,employed:true,job:JOBS.find(j=>j.id==='office'),performance:{week:1,nextReviewDay:22,samples:[],history:[],last:null}});
const stored=page=>page.evaluate(key=>JSON.parse(localStorage.getItem(key)),KEY);
const results=[];
let browser,server,serverLog='';
const slug=name=>name.replace(/[^a-z0-9-]/gi,'-');
async function run(name,fn){
  if(filter&&!name.includes(filter))return;
  const begin=Date.now();
  try{await fn();results.push({name,passed:true,ms:Date.now()-begin});console.log('BROWSER PASS '+name);}
  catch(error){results.push({name,passed:false,ms:Date.now()-begin,error:error.stack});console.error('BROWSER FAIL '+name+'\n'+error.stack);throw error;}
}
async function withGame(transport,seed,fn,label='fixture'){
  const app=desktop?await openDesktop({root,output}):null;
  const context=app?app.context:await browser.newContext({viewport:{width:1480,height:950}});
  await context.addInitScript(({seed,key})=>{
    if(seed&&!sessionStorage.getItem('balance-audit-seeded')){
      localStorage.setItem(key,JSON.stringify(seed));sessionStorage.setItem('balance-audit-seeded','1');
    }
  },{seed,key:KEY});
  const page=app?app.page:await context.newPage();
  page.setDefaultTimeout(15000);
  const errors=[],dialogs=[];
  page.on('pageerror',e=>errors.push(e.message));
  page.on('dialog',async dialog=>{dialogs.push(dialog.type());await dialog.dismiss();});
  try{
    if(app)await page.reload();
    else await page.goto(transport==='source'?'http://127.0.0.1:8131/?version=1.4.9':pathToFileURL(path.join(root,'artifacts/browser-compatibility/BALANCE_v1.4.9_Standalone.html')).href);
    await page.locator('#introStart').waitFor({state:'visible'});
    await fn(page,context);
    assert.deepEqual(errors,[],'JavaScript page errors');assert.deepEqual(dialogs,[],'unexpected native dialogs');
  }catch(error){await page.screenshot({path:path.join(output,slug(transport+'-'+label)+'-failure.png'),fullPage:true}).catch(()=>{});throw error;}
  finally{if(app)await app.stop();else await context.close();}
}
async function start(page){
  await page.locator('#introStart').click();
  await page.locator('#introOverlay').waitFor({state:'hidden'});
  await page.waitForFunction(()=>!document.body.classList.contains('is-intro'));
  if(await page.locator('#eventOverlay.show').count() && await page.locator('#eventKicker').innerText()==='第一天')await page.locator('#eventChoices button').first().click();
}
async function nav(page,main,tab){await page.locator('[data-main="'+main+'"]').click();if(tab)await page.locator('[data-tab="'+tab+'"]').click();}
async function slider(page,id,value){await page.locator('#'+id).evaluate((node,value)=>{node.value=String(value);node.dispatchEvent(new Event('input',{bubbles:true}));},value);}
async function checkCopy(page,mode){
  const values={rookie:['1.12','1.25','2%～4.5%','9%'],normal:['0.86','0.94','3.5%～7%','6.5%'],elite:['0.57','0.55','7%～12%','4%'],legacy:['0.65','0.65','5%～10%','5%']}[mode];
  await nav(page,'social','phone');assert((await page.locator('#scene').innerText()).includes('×'+values[1]));
  await nav(page,'city','city');assert((await page.locator('#scene').innerText()).includes('×'+values[0]));
  await nav(page,'city','work');assert((await page.locator('#scene').innerText()).includes(values[3]+' 的录用概率'));
  await nav(page,'shop','market');assert((await page.locator('#scene').innerText()).includes(values[2]));
  await nav(page,'journal','tasks');assert.equal(await page.locator('.mission-item').count(),3);
}
async function acceptance(transport){
  for(const mode of ['rookie','normal','elite'])await run(transport+' fresh '+mode,()=>withGame(transport,null,async page=>{
    assert.equal(await page.locator('#difficultySelect option').count(),3);
    await page.locator('#difficultySelect').selectOption(mode);await start(page);
    assert.equal((await stored(page)).difficulty,mode);assert.equal((await stored(page)).difficultyChosen,true);
    await checkCopy(page,mode);await page.reload();await start(page);assert.equal((await stored(page)).difficulty,mode);
    assert.equal(await page.locator('#difficultyPicker').isVisible(),false);
  },mode));
  await run(transport+' legacy difficulty',()=>withGame(transport,(()=>{const s=fresh();delete s.difficulty;delete s.difficultyChosen;return s;})(),async page=>{
    assert.equal(await page.locator('#difficultyPicker').isVisible(),false);await start(page);
    assert.equal((await stored(page)).difficulty,'legacy');await checkCopy(page,'legacy');
  },'legacy'));
  await run(transport+' interaction effects and reduced motion',()=>withGame(transport,stage2(),async page=>{
    await start(page);
    assert(await page.locator('[data-main="home"]').evaluate(node=>{node.click();return Boolean(node.querySelector('.click-sheen'));}));
    assert(await page.evaluate(()=>{document.body.dispatchEvent(new PointerEvent('pointermove',{clientX:3,clientY:500,pointerType:'mouse',bubbles:true}));return document.querySelectorAll('.pixel-glint').length>0;}));
    await page.emulateMedia({reducedMotion:'reduce'});await page.waitForTimeout(750);
    assert.equal(await page.locator('[data-main="home"]').evaluate(node=>{node.click();return Boolean(node.querySelector('.click-sheen'));}),false);
    assert.equal(await page.evaluate(()=>{document.body.dispatchEvent(new PointerEvent('pointermove',{clientX:6,clientY:520,pointerType:'mouse',bubbles:true}));return document.querySelectorAll('.pixel-glint').length;}),0);
  },'effects'));
  if(suite==='startup')return;
  for(const [oldPhase,expected] of [['transition','survival_complete'],['preparation','transition'],['ready','stage2']])await run(transport+' migrate '+oldPhase,()=>{
    const s={...stage2(),progressPhase:oldPhase,health:100,stress:0,rentPaidCount:1,claimedTasks:{s_job:true,s_rent:true,s_buffer:true}};
    delete s.saveSchemaVersion;delete s.difficulty;delete s.difficultyChosen;
    return withGame(transport,s,async page=>{assert.equal((await stored(page)).progressPhase,expected);assert.equal((await stored(page)).difficulty,'legacy');await start(page);assert.equal(await page.locator('#hungerStat').isVisible(),expected!=='stage2');},oldPhase);
  });
  await run(transport+' tasks and stage order',()=>withGame(transport,{...stage2(),progressPhase:'survival',health:100,stress:0,rentPaidCount:1},async page=>{
    await start(page);await nav(page,'journal','tasks');
    for(let i=0;i<3;i++)await page.locator('.mission-claim:not([disabled])').first().click();
    assert.equal((await stored(page)).progressPhase,'survival_complete');await page.locator('#stageContinue').click();
    assert.equal((await stored(page)).progressPhase,'transition');assert.equal(await page.locator('#hungerStat').isVisible(),true);
    for(let i=0;i<3;i++)await page.locator('.mission-claim:not([disabled])').first().click();
    assert.equal((await stored(page)).progressPhase,'transition_complete');await page.locator('#stageContinue').click();
    assert.equal((await stored(page)).progressPhase,'stage2');assert.equal(await page.locator('#hungerStat').isVisible(),false);
    await nav(page,'city','work');assert((await page.locator('#scene').innerText()).includes('下次为第 22 天'));
    await nav(page,'journal','tasks');assert.equal(await page.locator('.mission-claim:not([disabled])').count(),0);
  },'stages'));
  await run(transport+' queued offers survive reload',()=>withGame(transport,{...fresh(),day:15,rentDueDay:100,pendingChoice:{kind:'offer',jobId:'office',source:'first'},savedQueue:[{kind:'offer',jobId:'warehouse',source:'second'},{kind:'offer',jobId:'clerk',source:'third'}]},async page=>{
    await start(page);assert((await page.locator('#eventText').innerText()).includes('行政助理'));
    await page.locator('#eventChoices button').last().click();assert.equal((await stored(page)).savedQueue.length,1);
    await page.reload();await start(page);assert((await page.locator('#eventText').innerText()).includes('仓库分拣员'));
    await page.locator('#eventChoices button').last().click();assert((await page.locator('#eventText').innerText()).includes('便利店店员'));
    await page.locator('#eventChoices button').last().click();assert.equal((await stored(page)).savedQueue.length,0);
  },'queue'));
  await run(transport+' save failure recovery and safe restart',()=>withGame(transport,stage2(),async page=>{
    await start(page);await page.locator('#pauseMenuBtn').click();await page.locator('#pauseSave').click();
    assert.match(await page.locator('#pauseSaveMessage').innerText(),/^已保存/);
    const original=await page.evaluate(key=>localStorage.getItem(key),KEY);
    await page.evaluate(key=>{window.__nativeSetItem=Storage.prototype.setItem;Storage.prototype.setItem=function(k,v){if(k===key)throw new DOMException('audit failure','QuotaExceededError');return window.__nativeSetItem.call(this,k,v);};},KEY);
    await page.locator('#pauseSave').click();assert((await page.locator('#pauseSaveMessage').innerText()).includes('保存失败'));
    await page.locator('#pauseQuit').click();assert.equal(page.isClosed(),false);assert.equal(await page.locator('#pauseOverlay').isVisible(),true);
    await page.locator('#pauseReset').click();await page.locator('#restartConfirm').click();assert.equal(await page.locator('#restartOverlay').isVisible(),true);
    assert.equal(await page.evaluate(key=>localStorage.getItem(key),KEY),original);assert.equal((await stored(page)).day,15);
    await page.locator('#restartCancel').click();await page.evaluate(()=>{Storage.prototype.setItem=window.__nativeSetItem;});
    await page.locator('#pauseSave').click();assert.match(await page.locator('#pauseSaveMessage').innerText(),/^已保存/);
    await page.locator('#pauseReset').click();await page.locator('#restartConfirm').click();
    assert.equal(await page.locator('#introOverlay').isVisible(),true);assert.equal(await page.locator('#difficultyPicker').isVisible(),true);
    assert.equal((await stored(page)).day,1);assert.equal((await stored(page)).difficultyChosen,false);
  },'save'));
  await run(transport+' housing cancel commit fullscreen',()=>withGame(transport,{...stage2(),housingGraceUsed:true},async page=>{
    await start(page);assert.equal(await page.evaluate(()=>Boolean(document.fullscreenElement)),true);
    await nav(page,'shop','housing');const studio=page.locator('.property-card').filter({hasText:'整洁小套间'});
    const before=(await stored(page)).cash;await studio.locator('[data-mode="rent"]').click();
    assert.equal(await page.evaluate(()=>Boolean(document.fullscreenElement)),true);await page.locator('#housingConfirmCancel').click();assert.equal((await stored(page)).cash,before);
    await studio.locator('[data-mode="rent"]').click();await page.locator('#housingConfirmAccept').click();
    const after=await stored(page);assert.equal(after.cash,before-3200);assert.equal(after.housing.id,'studio');assert.equal(after.rentDueDay,45);assert.equal(after.housingGraceUsed,true);
    await page.locator('.property-card').filter({hasText:'庭院住宅'}).locator('[data-mode="rent"]').click();await page.keyboard.press('Escape');assert.equal((await stored(page)).cash,after.cash);
    assert.equal(await page.evaluate(()=>Boolean(document.fullscreenElement)),true);
    await page.locator('#pauseMenuBtn').click();await page.locator('#pauseFullscreen').click();
    await page.waitForFunction(()=>!document.fullscreenElement);assert.equal(await page.locator('body').evaluate(n=>n.classList.contains('windowed-mode')),true);
  },'housing'));
  await run(transport+' news read once and persistence',()=>withGame(transport,stage2(),async page=>{
    await start(page);await nav(page,'social','news');assert.equal(await page.locator('.news-item').count(),3);
    const stress=(await stored(page)).stress;await page.locator('.news-read-btn').first().click();
    assert([5,-4].includes((await stored(page)).stress-stress));assert.equal(await page.locator('.news-body').count(),1);
    await page.reload();await start(page);assert.equal(await page.locator('.news-body').count(),1);
  },'news'));
  await run(transport+' real Lullaby playback and seek',()=>withGame(transport,stage2(),async page=>{
    await start(page);await page.waitForFunction(()=>{const a=document.getElementById('musicAudio');return a.duration>100&&!a.paused&&a.currentTime>.2;});
    await page.locator('#musicBoxBtn').click();await page.locator('#musicAudio').evaluate(a=>a.pause());
    const duration=await page.locator('#musicAudio').evaluate(a=>a.duration);
    await page.locator('#musicProgress').evaluate(node=>{node.dispatchEvent(new Event('pointerdown'));node.value='750';node.dispatchEvent(new Event('input',{bubbles:true}));node.dispatchEvent(new Event('change',{bubbles:true}));});
    await page.waitForFunction(target=>Math.abs(document.getElementById('musicAudio').currentTime-target)<1.5,duration*.75);
    await page.waitForFunction(()=>window.balanceMusic.debug().seekPending===null);await page.locator('#musicBack15').click();
    await page.waitForFunction(target=>Math.abs(document.getElementById('musicAudio').currentTime-target)<1.5,duration*.75-15);
    await page.locator('#musicForward15').click();await page.waitForFunction(target=>Math.abs(document.getElementById('musicAudio').currentTime-target)<1.5,duration*.75);
    await page.waitForFunction(()=>window.balanceMusic.debug().seekPending===null);assert(Math.abs(Number(await page.locator('#musicProgress').inputValue())-750)<12);
  },'music'));
  await run(transport+' IndexedDB music wallpaper and controls',()=>withGame(transport,stage2(),async page=>{
    await start(page);await page.locator('#musicBoxBtn').click();
    await page.locator('#musicImportFile').setInputFiles({name:'audit-local.mp3',mimeType:'audio/mpeg',buffer:fs.readFileSync(path.join(root,'assets/music/Lullaby - Enzalla.mp3'))});
    await page.waitForFunction(()=>document.getElementById('musicLibraryInfo').textContent.includes('1/15'));
    await page.locator('#musicCloseBtn').click();await page.locator('#pauseMenuBtn').click();await page.locator('#pauseWallpaper').click();
    await page.locator('#wallpaperFile').setInputFiles({name:'audit.png',mimeType:'image/png',buffer:Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aK9sAAAAASUVORK5CYII=','base64')});
    await page.waitForFunction(()=>document.body.classList.contains('wallpaper-enabled'));await slider(page,'wallpaperVisibility',70);await slider(page,'wallpaperFrost',80);await page.locator('#wallpaperClose').click();
    await page.reload();await start(page);await page.waitForFunction(()=>document.body.classList.contains('wallpaper-enabled'));
    assert.equal(await page.locator('#wallpaperVisibility').inputValue(),'70');assert.equal(await page.locator('#wallpaperFrost').inputValue(),'80');
    await page.locator('#musicBoxBtn').click();await page.waitForFunction(()=>document.getElementById('musicLibraryInfo').textContent.includes('1/15'));
    await page.locator('.custom-remove').click();await page.waitForFunction(()=>document.getElementById('musicLibraryInfo').textContent.includes('0/15'));
    assert(!JSON.stringify(await stored(page)).includes('base64'),'media must not inflate game save JSON');
  },'assets'));
  await run(transport+' four times of day and contrast',async()=>{
    const opacity=[];
    for(const [hour,theme] of [[7,'dawn'],[12,'day'],[19,'dusk'],[22,'night']])await withGame(transport,{...stage2(),hour},async page=>{
      await start(page);assert.equal(await page.locator('body').getAttribute('data-theme'),theme);await page.waitForTimeout(2000);
      const style=await page.locator('.game-board').evaluate(node=>{const s=getComputedStyle(node);return {color:s.color,radius:s.borderRadius,sky:Number(getComputedStyle(document.body,'::after').opacity)};});
      assert(parseFloat(style.radius)>=24,'game board must have the v1.4.9 rounded corners');assert(style.color.match(/\d+/g).slice(0,3).map(Number).every(n=>n<80),'foreground text must remain dark');opacity.push(style.sky);
      await page.screenshot({path:path.join(output,transport+'-'+theme+'.png'),fullPage:true});
      // Fixed sky layers can look wrong below the viewport in a full-page capture.
      await page.locator('.credit').scrollIntoViewIfNeeded();
      await page.screenshot({path:path.join(output,transport+'-'+theme+'-viewport.png')});
    },theme);
    assert(opacity[1]<.05&&opacity[3]>.95&&opacity[0]>opacity[1]&&opacity[2]<opacity[3],'visible day/night sky separation');
  });
}
try{
  if(desktop){
    console.log('DESKTOP actual WPF/WebView2, original acceptance cases, isolated profiles');
    await acceptance('webview');
  }else{
    server=spawn(process.execPath,['scripts/server.mjs'],{cwd:root,env:{...process.env,PORT:'8131'},stdio:['ignore','pipe','pipe']});
  await new Promise((resolve,reject)=>{
    const timer=setTimeout(()=>reject(Error('Server startup timed out: '+serverLog)),10000);
    server.once('error',e=>{clearTimeout(timer);reject(e);});server.once('exit',code=>{clearTimeout(timer);reject(Error('Server exited '+code+': '+serverLog));});
    server.stderr.on('data',b=>{serverLog+=b;});server.stdout.on('data',b=>{serverLog+=b;if(serverLog.includes('http://127.0.0.1:8131/')){clearTimeout(timer);resolve();}});
  });
  browser=await chromium.launch({channel:channel==='chromium'?undefined:channel,headless:!headed});
  console.log('BROWSER '+channel+' '+browser.version()+' headed='+headed);
  for(const transport of ['source','offline'])await acceptance(transport);
  }
}catch(error){console.error(error.stack);process.exitCode=1;}
finally{
  await browser?.close();
  if(server&&server.exitCode===null){const ended=once(server,'exit');server.kill();await ended;}
  const reportPath=path.join(output,filter?'report-'+slug(filter)+'.json':'report.json');
  fs.writeFileSync(reportPath,JSON.stringify({channel:desktop?'webview2':channel,headed:desktop||headed,suite,node:process.version,results,passed:results.filter(r=>r.passed).length,failed:results.filter(r=>!r.passed).length},null,2));
  console.log('BROWSER RESULT '+results.filter(r=>r.passed).length+'/'+results.length+' passed; report '+reportPath);
}
