/** Additional actual WebView integration cases; fixture setup uses real game modules. */
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import vm from 'node:vm';
import {fileURLToPath} from 'node:url';
import {openDesktop,until} from './helpers/desktop.mjs';
import {JOBS} from '../js/data/catalog.js';

const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const output=path.join(root,'artifacts/desktop-acceptance/systems');
fs.mkdirSync(output,{recursive:true});
const key='balance-survival-v1-2-3';
const factory=fs.readFileSync(path.join(root,'js/core/state.js'),'utf8').match(/export const defaultState = (\(\) => \(\{[\s\S]*?\}\));/)[1];
const fresh=()=>JSON.parse(JSON.stringify(new vm.Script('('+factory+')()').runInNewContext()));
const stage2=()=>({...fresh(),day:30,hour:8,cash:600000,rentDueDay:120,progressPhase:'stage2',difficulty:'normal',difficultyChosen:true,health:90,energy:100,stress:10,employed:true,job:JOBS.find(j=>j.id==='office'),performance:{week:1,nextReviewDay:37,samples:[],history:[],last:null}});
const stored=p=>p.evaluate(key=>JSON.parse(localStorage.getItem(key)),key);
const results=[];
let environment;
const only=process.argv.find(s=>s.startsWith('--case='))?.slice(7);
async function run(name,fn){
  if(only&&!name.includes(only))return;
  const begin=Date.now();
  try{await fn();results.push({name,passed:true,ms:Date.now()-begin});console.log('SYSTEM PASS '+name);}
  catch(error){results.push({name,passed:false,ms:Date.now()-begin,error:error.stack});console.error('SYSTEM FAIL '+name+'\n'+error.stack);throw error;}
}
async function start(p){
  await p.locator('#introStart').click();await p.locator('#introOverlay').waitFor({state:'hidden'});
  await p.waitForFunction(()=>!document.body.classList.contains('is-intro'));
  if(await p.locator('#eventOverlay.show').count())await p.locator('#eventChoices button').first().click();
  await p.evaluate(()=>{Math.random=()=>.99;});
}
async function nav(p,main,tab){await p.locator('[data-main="'+main+'"]').click();if(tab)await p.locator('[data-tab="'+tab+'"]').click();}
async function patch(p,fields){await p.evaluate(async fields=>{const {state,save}=await import('/js/core/state.js');Object.assign(state,fields);(await import('/js/ui/view.js')).render();save();},fields);}
async function withGame(seed,fn,label){
  const app=await openDesktop({root,output});const p=app.page;
  environment??={runtime:app.host().runtime,...await p.evaluate(()=>({userAgent:navigator.userAgent,devicePixelRatio,screenWidth:screen.width,screenHeight:screen.height}))};
  const errors=[];p.on('pageerror',e=>errors.push(e.message));
  try{
    if(seed!==null){
      await app.context.addInitScript(({key,seed})=>{
        if(!sessionStorage.getItem('balance-systems-seeded')){
          localStorage.setItem(key,typeof seed==='string'?seed:JSON.stringify(seed));
          sessionStorage.setItem('balance-systems-seeded','1');
        }
      },{key,seed});
      await p.reload();
    }
    await p.locator('#introStart').waitFor({state:'visible'});
    await fn(p,app);
    assert.deepEqual(errors,[],'page errors');
  }catch(error){await p.screenshot({path:path.join(output,label+'-failure.png')}).catch(()=>{});throw error;}
  finally{await app.stop();}
}

try{
  await run('survival food purchase consumption and expiry disposal',()=>withGame({...fresh(),difficultyChosen:true},async p=>{
    await start(p);await nav(p,'shop','market');
    const before=await stored(p);await p.locator('.list-item').first().getByRole('button',{name:'购买',exact:true}).click();
    let s=await stored(p);assert(s.cash<before.cash);assert.equal(s.inventory.reduce((n,b)=>n+b.qty,0),4);
    await nav(p,'home','inventory');
    await p.locator('.food-item').filter({hasText:'未过期'}).first().locator('[data-action="eat"]').click();
    s=await stored(p);assert(s.hunger>before.hunger);assert.equal(s.inventory.reduce((n,b)=>n+b.qty,0),3);
    await patch(p,{day:4});
    const bad=p.locator('.food-item').filter({hasText:'已变质'}).first();assert(await bad.isVisible());
    const health=(await stored(p)).health;await bad.locator('[data-action="discard"]').click();
    assert.equal((await stored(p)).health,health);assert.equal((await stored(p)).inventory.reduce((n,b)=>n+b.qty,0),2);
  },'food'));

  await run('survival rent bill is paid once through its event',()=>withGame({...fresh(),day:11,hour:20,cash:6000,rentDueDay:12,difficultyChosen:true},async p=>{
    await start(p);await p.getByRole('button',{name:/^睡觉/}).click();
    assert.equal((await stored(p)).rentPending,true);assert((await p.locator('#eventTitle').innerText()).includes('房租'));
    await p.locator('#eventChoices').getByRole('button',{name:/^支付房租/}).click();
    const s=await stored(p);assert.equal(s.cash,4200);assert.equal(s.rentPending,false);assert.equal(s.rentDueDay,42);assert.equal(s.rentPaidCount,1);
    await p.reload();await start(p);assert.equal((await stored(p)).cash,4200);assert.equal(await p.locator('#eventOverlay.show').count(),0);
  },'rent'));

  await run('work and leave are mutually exclusive',()=>withGame(stage2(),async p=>{
    await start(p);await nav(p,'city','work');
    await p.getByRole('button',{name:/^完成今天的正式班次/}).click();
    let s=await stored(p);assert.equal(s.totalShifts,1);assert.equal(s.wageAccrued,Math.round(s.job.pay*.86));
    assert(await p.getByRole('button',{name:/^请假休息/}).isDisabled());
    await patch(p,{day:31,hour:8,energy:100});
    await p.getByRole('button',{name:/^请假休息/}).click();
    s=await stored(p);assert.equal(s.lastLeaveDay,31);assert.equal(s.hour,14);assert.equal(s.totalShifts,1);
    assert(await p.getByRole('button',{name:/^完成今天的正式班次/}).isDisabled());
  },'work'));

  await run('inflation changes purchasing power without cash deduction',()=>withGame({...fresh(),day:7,hour:20,rentDueDay:120,difficultyChosen:true},async p=>{
    await start(p);const before=await stored(p);
    await p.getByRole('button',{name:/^睡觉/}).click();
    const after=await stored(p);assert.equal(after.day,8);assert.equal(after.cash,before.cash);
    assert(after.priceIndex>1);assert.equal(after.inflationHistory.length,1);
    assert((await p.locator('#realCash').innerText()).includes('购买力'));
    assert.equal(await p.locator('#eventOverlay.show').count(),0,'sleep must not create ordinary morning event');
  },'inflation'));

  await run('medical and housing insurance waiting period single claim and premium',()=>withGame(stage2(),async p=>{
    await start(p);await nav(p,'shop','insurance');
    for(const type of ['MEDICAL','HOUSING'])await p.locator('.commerce-item').filter({hasText:'INSURANCE / '+type}).getByRole('button').click();
    const before=(await stored(p)).cash;
    const noClaim=await p.evaluate(async()=> (await import('/js/core/insurance.js')).claimInsurance('medical'));
    assert.equal(noClaim,false);
    await patch(p,{day:31,health:30});
    // Rendering normalizes health and invokes the existing medical crisis evaluator.
    let s=await stored(p);assert.equal(s.cash,before+2400);assert.equal(s.insurance.claimCounts.medical,1);
    await patch(p,{});assert.equal((await stored(p)).cash,s.cash);
    await nav(p,'home','inventory');await p.getByRole('button',{name:'使用药品',exact:true}).click();
    assert(await p.getByRole('button',{name:'今日已使用',exact:true}).isDisabled());
    const fallback=await p.evaluate(async()=>{
      const {state,save}=await import('/js/core/state.js');state.cash=100;state.rent=4900;state.housing={id:'transit',tenure:'rent',costPaid:0};
      const h=await import('/js/core/housing.js');const first=h.emergencyHousingFallback(),second=h.emergencyHousingFallback();save();
      return {first,second,premium:(await import('/js/core/insurance.js')).premiumFor('housing')};
    });
    assert.deepEqual(fallback,{first:true,second:false,premium:456});
    s=await stored(p);assert.equal(s.cash,4300);assert.equal(s.housing.id,'old_room');assert.equal(s.rentDueDay,38);
    assert.equal(s.insurance.claimCounts.housing,1);
    const expiry=await p.evaluate(async()=>{const {state,save}=await import('/js/core/state.js');state.day=60;save();return (await import('/js/core/insurance.js')).activePolicy('medical');});
    assert.equal(expiry,null);
  },'insurance'));

  await run('weekly performance payroll dismissal and unemployment insurance',()=>withGame({...stage2(),day:21,hour:20,health:30,energy:30,stress:90,wageAccrued:1000,performance:{week:1,nextReviewDay:22,samples:[5,5,5,5,5,5],history:[],last:null}},async p=>{
    await start(p);await nav(p,'shop','insurance');await p.locator('.commerce-item').filter({hasText:'INSURANCE / UNEMPLOYMENT'}).getByRole('button').click();
    const before=(await stored(p)).cash;await nav(p,'home','home');await p.getByRole('button',{name:/^睡觉/}).click();
    let s=await stored(p);assert.equal(s.day,22);assert.equal(s.performance.last.score,7.4);assert.equal(s.performance.last.paid,654);
    assert.equal(s.cash,before+654+3400);assert.equal(s.employed,false);assert.equal(s.job,null);assert.equal(s.wageAccrued,0);
    assert.equal(s.insurance.claimCounts.unemployment,1);
    assert.equal(await p.evaluate(async()=> (await import('/js/core/performance.js')).reviewPerformance()),false);
    await patch(p,{});assert.equal((await stored(p)).cash,s.cash);
    await nav(p,'city','work');assert((await p.locator('#scene').innerText()).includes('失业'));
  },'performance'));

  await run('owned home purchase trade-in and unpaid maintenance',()=>withGame({...stage2(),hour:20,cash:200000,rentDueDay:31},async p=>{
    await start(p);await nav(p,'shop','housing');
    await p.locator('.property-card').filter({hasText:'整洁小套间'}).locator('[data-mode="owned"]').click();await p.locator('#housingConfirmAccept').click();
    assert.equal((await stored(p)).cash,80000);assert.equal((await stored(p)).housing.costPaid,120000);
    await patch(p,{cash:0,rentDueDay:31});await nav(p,'home','home');await p.getByRole('button',{name:/^睡觉/}).click();
    const s=await stored(p);assert.equal(s.housing.tenure,'owned');assert.equal(s.housing.id,'studio');
    assert.equal(s.unpaidUtilities,360);assert.equal(s.rentPending,false);assert.equal(s.rentDueDay,61);
    await patch(p,{cash:300000});await nav(p,'shop','housing');
    await p.locator('.property-card').filter({hasText:'交通便利公寓'}).locator('[data-mode="owned"]').click();await p.locator('#housingConfirmAccept').click();
    const after=await stored(p);assert.equal(after.cash,110000);assert.equal(after.housing.id,'transit');assert.equal(after.housing.costPaid,280000);assert.equal(after.unpaidUtilities,360);
  },'maintenance'));

  await run('used goods resale bonuses and coffee daily limit',()=>withGame(stage2(),async p=>{
    await start(p);await nav(p,'shop','secondhand');
    const item=p.locator('.commerce-item').filter({has:p.getByRole('heading',{name:'二手吸尘器',exact:true})});
    await item.getByRole('button',{name:'购入',exact:true}).click();
    assert.equal(await p.evaluate(async()=> (await import('/js/core/actions.js')).tidyOptions().hours),1);
    await item.getByRole('button',{name:'出售',exact:true}).click();
    assert.equal((await stored(p)).cash,600000-680+374);
    assert.equal(await p.evaluate(async()=> (await import('/js/core/secondhand.js')).bonusFor('tidyHours')),0);
    await p.locator('.commerce-item').filter({has:p.getByRole('heading',{name:'二手咖啡机',exact:true})}).getByRole('button',{name:'购入',exact:true}).click();
    await nav(p,'shop','market');
    const coffee=p.locator('.commerce-item').filter({has:p.getByRole('heading',{name:'咖啡',exact:true})});
    for(let i=0;i<3;i++)await coffee.getByRole('button').click();
    await patch(p,{energy:20,stress:20});await nav(p,'home','inventory');
    const stock=p.locator('.commerce-item').filter({has:p.getByRole('heading',{name:'咖啡',exact:true})});
    await stock.getByRole('button').click();let s=await stored(p);assert.equal(s.energy,50);assert.equal(s.stress,23);
    await stock.getByRole('button').click();s=await stored(p);assert.equal(s.beverageUsage.coffee,2);
    assert.equal(s.supplies.find(x=>x.id==='coffee').qty,1);assert(await stock.getByRole('button').isDisabled());
  },'goods'));

  await run('corrupt save recovers to a playable fresh game',()=>withGame('{bad json',async p=>{
    assert(await p.locator('#difficultyPicker').isVisible());await start(p);
    assert.equal((await stored(p)).day,1);await p.getByRole('button',{name:/^休息2小时/}).click();assert.equal((await stored(p)).hour,10);
  },'corrupt'));

  await run('wallpaper drop paste validation and solid restoration',()=>withGame(stage2(),async p=>{
    await start(p);await p.locator('#pauseMenuBtn').click();await p.locator('#pauseWallpaper').click();
    await p.locator('#wallpaperFile').setInputFiles({name:'bad.txt',mimeType:'text/plain',buffer:Buffer.from('invalid')});
    assert.equal(await p.locator('body').evaluate(b=>b.classList.contains('wallpaper-enabled')),false);
    await p.evaluate(()=>{
      const bytes=Uint8Array.from(atob('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aK9sAAAAASUVORK5CYII='),c=>c.charCodeAt(0));
      const data=new DataTransfer();data.items.add(new File([bytes],'drop.png',{type:'image/png'}));window.testWallpaperData=data;
      document.getElementById('wallpaperDrop').dispatchEvent(new DragEvent('drop',{bubbles:true,cancelable:true,dataTransfer:data}));
    });
    await p.waitForFunction(()=>document.body.classList.contains('wallpaper-enabled'));
    await p.locator('#wallpaperSolid').click();
    await p.evaluate(()=>document.dispatchEvent(new ClipboardEvent('paste',{bubbles:true,cancelable:true,clipboardData:window.testWallpaperData})));
    await p.waitForFunction(()=>document.body.classList.contains('wallpaper-enabled'));
    await p.locator('#wallpaperSolid').click();await p.locator('#wallpaperClose').click();
    await p.reload();await start(p);assert.equal(await p.locator('body').evaluate(b=>b.classList.contains('wallpaper-enabled')),false);
  },'wallpaper'));

  await run('28 consecutive days keep payroll and state consistent',()=>withGame(stage2(),async p=>{
    await start(p);
    const result=await p.evaluate(async()=>{
      const {state,save}=await import('/js/core/state.js');
      const employment=await import('/js/core/employment.js');
      const actions=await import('/js/core/actions.js');
      const time=await import('/js/core/time.js');
      const initial=state.day,initialHunger=state.hunger;
      for(let i=0;i<28;i++){
        if((state.day-1)%7<5)employment.workShift();
        for(let attempt=0;state.hour<18;attempt++){
          if(attempt>10||state.ended||state.rentPending)throw Error('Rest interrupted on day '+state.day);
          actions.rest();
        }
        time.sleep();
        if(state.ended||state.rentPending)throw Error('Unexpected interruption on day '+state.day);
        for(const name of ['cash','priceIndex','health','energy','stress'])if(!Number.isFinite(state[name]))throw Error('Nonfinite '+name);
      }
      save();return {days:state.day-initial,shifts:state.totalShifts,reviews:state.performance.history.length,employed:state.employed,hungerUnchanged:state.hunger===initialHunger,logs:state.logs.length};
    });
    assert.deepEqual(result,{days:28,shifts:20,reviews:4,employed:true,hungerUnchanged:true,logs:40});
    await p.reload();await start(p);assert.equal((await stored(p)).day,58);
  },'continuous'));

  await run('developer editor validation import export save and game launch',async()=>{
    const app=await openDesktop({root,output,editor:true});const p=app.page;
    const errors=[];p.on('pageerror',e=>errors.push(e.message));
    try{
      assert.equal(await p.locator('#difficultyDev').count(),1);
      await p.locator('[data-panel="advanced"]').click();await p.locator('#jsonEditor').fill(JSON.stringify({...stage2(),cash:12345}));
      await p.locator('#applyJson').click();await p.locator('#saveBtn').click();assert.equal((await stored(p)).cash,12345);
      await p.locator('[data-panel="backups"]').click();
      await p.locator('#exportBtn').click();
      const downloadPath=await until(()=>{
        const folder=path.join(app.profile,'downloads');if(!fs.existsSync(folder))return null;
        const file=fs.readdirSync(folder).find(f=>f.endsWith('.json'));if(!file)return null;
        try{JSON.parse(fs.readFileSync(path.join(folder,file),'utf8'));return path.join(folder,file);}catch{return null;}
      },'native WebView JSON export');
      fs.copyFileSync(downloadPath,path.join(output,'editor-export.json'));
      assert.equal(JSON.parse(fs.readFileSync(downloadPath,'utf8')).cash,12345);
      await p.locator('#fileInput').setInputFiles({name:'invalid.json',mimeType:'application/json',buffer:Buffer.from('{"day":0}')});
      assert((await p.locator('.messages').innerText()).includes('导入失败'));assert.equal((await stored(p)).cash,12345);
      await p.locator('#fileInput').setInputFiles({name:'valid.json',mimeType:'application/json',buffer:Buffer.from(JSON.stringify({...stage2(),cash:23456}))});
      await p.waitForFunction(()=>document.getElementById('pendingHint').textContent.includes('有未保存'));
      await p.locator('#saveBtn').click();assert.equal((await stored(p)).cash,23456);
      assert((await p.locator('#backupsList .backupitem').count())>=1,
        JSON.stringify(await p.evaluate(()=>({keys:Object.keys(localStorage),html:document.getElementById('backupsList').innerHTML,alerts:document.getElementById('alerts').textContent}))));
      assert.equal(await p.locator('#difficultyDev').count(),1,'rerender must not duplicate difficulty control');
      assert(!(await p.locator('#alerts').innerText()).includes('保存失败'));
      await p.locator('#gameBtn').click();await p.locator('#introStart').waitFor({state:'visible'});await start(p);
      assert.equal((await stored(p)).cash,23456);
      const checkpoint=await stored(p);
      await p.locator('#pauseMenuBtn').click();await p.locator('#pauseQuit').click();
      await until(()=>app.child.exitCode!==null,'editor -> game -> menu quit exits the native process');
      assert.equal(app.child.exitCode,0);
      const resumed=await openDesktop({root,output,profile:app.profile});
      try{assert.equal((await stored(resumed.page)).cash,checkpoint.cash);assert.equal((await stored(resumed.page)).hour,checkpoint.hour);}
      finally{await resumed.stop();}
      assert.deepEqual(errors,[]);
    }catch(error){
      await p.screenshot({path:path.join(output,'editor-quit-failure.png')}).catch(()=>{});
      const state=await p.evaluate(()=>({url:location.href,historyLength:history.length,quitDisabled:document.getElementById('pauseQuit').disabled,message:document.getElementById('pauseSaveMessage').textContent})).catch(()=>null);
      fs.writeFileSync(path.join(output,'editor-quit-failure.json'),JSON.stringify({state,host:app.host(),error:error.stack},null,2));
      throw error;
    }finally{await app.stop();}
  });

  await run('external navigation blocked and malformed bridge messages ignored',()=>withGame(stage2(),async(p,app)=>{
    const uri=p.url();await p.evaluate(()=>window.open('https://example.invalid/'));
    assert.equal(app.context.pages().length,1);
    await p.evaluate(()=>{location.href='https://example.invalid/';});await p.waitForTimeout(300);assert.equal(p.url(),uri);
    await p.evaluate(()=>{for(const message of [null,[],"text",{type:3},{type:'balance-close-save-result',id:3,ok:'yes'}])chrome.webview.postMessage(message);});
    await p.waitForTimeout(500);assert.equal(app.child.exitCode,null);assert.equal(await p.locator('#introStart').isVisible(),true);
  },'bridge'));

  await run('F11 native full screen and restored window',()=>withGame(stage2(),async(p,app)=>{
    await start(p);await until(()=>app.host()?.fullScreen,'initial full screen');
    await p.keyboard.press('F11');await until(()=>app.host()?.fullScreen===false,'F11 exits full screen');
    assert.equal(await p.evaluate(()=>Boolean(document.fullscreenElement)),false);
    await p.keyboard.press('F11');await until(()=>app.host()?.fullScreen===true,'F11 enters full screen');
    await p.screenshot({path:path.join(output,'native-fullscreen.png')});
  },'fullscreen'));
}catch{process.exitCode=1;}
finally{
  fs.writeFileSync(path.join(output,only?'report-'+only+'.json':'report.json'),JSON.stringify({scope:'Actual WebView integration systems',environment,results,passed:results.filter(r=>r.passed).length,failed:results.filter(r=>!r.passed).length},null,2));
  console.log('SYSTEM RESULT '+results.filter(r=>r.passed).length+'/'+results.length);
}
