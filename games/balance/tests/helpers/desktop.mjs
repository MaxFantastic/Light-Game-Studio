import fs from 'node:fs';
import path from 'node:path';
import {spawn} from 'node:child_process';
import {chromium} from 'playwright';

const delay=ms=>new Promise(resolve=>setTimeout(resolve,ms));
export async function until(fn,label,timeout=20000){
  const deadline=Date.now()+timeout;
  while(Date.now()<deadline){const value=await fn();if(value)return value;await delay(100);}
  throw Error('Timeout: '+label);
}

export async function openDesktop({root,output,profile,editor=false,executable,env={},reducedMotion=true}){
  fs.mkdirSync(output,{recursive:true});
  profile??=fs.mkdtempSync(path.join(output,'profile-'));
  const portFile=path.join(profile,'EBWebView','DevToolsActivePort');
  await until(()=>{try{if(fs.existsSync(portFile))fs.unlinkSync(portFile);return true;}catch(error){if(['EBUSY','EPERM'].includes(error.code))return false;throw error;}},'release previous test debug file');
  const args=['--test-mode','--user-data-dir='+profile,...(editor?['--devtools']:[])];
  const child=spawn(executable??path.join(root,'release/BALANCE_WebView_Preview/BALANCE.exe'),args,
    {stdio:'ignore',env:{...process.env,...env}});
  let spawnError;
  child.on('error',error=>{spawnError=error;});
  let browser;
  const host=()=>{try{return JSON.parse(fs.readFileSync(path.join(profile,'balance-host.json'),'utf8'));}catch{return null;}};
  const stop=async()=>{
    if(child.exitCode===null&&child.signalCode===null){
      // Dispose only this owned test process. Never attach to a player's running game.
      child.kill();
      await until(()=>child.exitCode!==null||child.signalCode!==null,'test process cleanup',5000).catch(()=>{});
    }
    await browser?.close().catch(()=>{});
  };
  try{
    const port=await until(()=>{
      if(spawnError)throw spawnError;
      if(child.exitCode!==null||child.signalCode!==null)throw Error('Host exited '+child.exitCode);
      try{const value=Number(fs.readFileSync(portFile,'utf8').split(/\r?\n/)[0]);return value>0?value:null;}
      catch(error){if(['ENOENT','EBUSY','EPERM'].includes(error.code))return null;throw error;}
    },'readable WebView endpoint');
    browser=await chromium.connectOverCDP('http://127.0.0.1:'+port,{noDefaults:true,timeout:15000});
    const context=browser.contexts()[0];
    const target=editor?'/devtools.html':'/index.html';
    const page=await until(()=>context.pages().find(p=>p.url().startsWith('https://balance.test'+target)),'game target');
    page.setDefaultTimeout(15000);
    await page.locator(editor?'#saveBtn':'#introStart').waitFor({state:'visible'});
    await until(()=>host()?.ready,'host ready');
    if(host()?.scriptErrors?.length)throw Error('Startup JavaScript error: '+JSON.stringify(host().scriptErrors));
    if(reducedMotion)await page.evaluate(()=>{
      localStorage.setItem('balance-motion-preference','reduced');document.body.classList.add('bal-reduced-motion');
      const setting=document.getElementById('pauseReduceMotion');if(setting)setting.checked=true;
    });
    return {browser,context,page,child,profile,host,stop};
  }catch(error){await stop();throw error;}
}
