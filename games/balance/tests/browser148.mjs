// Compatibility smoke for the retained HTTP and bundled-file entry points.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {spawn} from 'node:child_process';
import {fileURLToPath,pathToFileURL} from 'node:url';
import {chromium} from 'playwright';
import {encodeBal,decodeBal} from '../js/core/bal-file.js';
import {until} from './helpers/desktop.mjs';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..'),out=path.join(root,'artifacts/v1.4.9/compatibility');
fs.mkdirSync(out,{recursive:true});const results=[];
let browser,server;const key='balance-survival-v1-2-3';
try{
  const running=await fetch('http://127.0.0.1:8131/').then(r=>r.headers.get('X-Balance-Version')==='1.4.9').catch(()=>false);
  if(!running){server=spawn(process.execPath,['scripts/server.mjs','--no-open'],{cwd:root,stdio:'ignore',windowsHide:true});
    await until(()=>fetch('http://127.0.0.1:8131/').then(r=>r.headers.get('X-Balance-Version')==='1.4.9').catch(()=>false),'local v1.4.9 server');}
  browser=await chromium.launch({channel:'msedge',headless:true});
  for(const [name,url] of [['http','http://127.0.0.1:8131/'],['offline',pathToFileURL(path.join(root,'artifacts/browser-compatibility/BALANCE_v1.4.9_Standalone.html')).href]]){
    const context=await browser.newContext({acceptDownloads:true,viewport:{width:1400,height:950}}),page=await context.newPage(),errors=[];
    page.on('pageerror',error=>errors.push(error.message));
    try{
      await page.goto(url);await page.locator('#introStart').click();await page.locator('#introOverlay').waitFor({state:'hidden'});
      if(await page.locator('#eventOverlay.show').count())await page.locator('#eventChoices button').first().click();
      await page.locator('#pauseMenuBtn').click();await page.screenshot({path:path.join(out,name+'-menu.png')});
      const received=page.waitForEvent('download');await page.locator('#pauseExport').click();const download=await received;
      assert(download.suggestedFilename().endsWith('.bal'));const exported=await decodeBal(fs.readFileSync(await download.path()));assert.equal(exported.progress.cash,4860);
      const bytes=await encodeBal({...exported.progress,cash:76543});const selected=page.waitForEvent('filechooser');await page.locator('#pauseImport').click();
      await (await selected).setFiles({name:'portable.bal',mimeType:'application/octet-stream',buffer:Buffer.from(bytes)});
      await page.locator('#balImportOverlay.open').waitFor();const reloaded=page.waitForEvent('load');await page.locator('#balImportApply').click();await reloaded;
      await page.locator('#introStart').waitFor();assert.equal(await page.evaluate(key=>JSON.parse(localStorage.getItem(key)).cash,key),76543);
      assert.deepEqual(errors,[]);results.push({name,passed:true});console.log('COMPAT PASS '+name+' bal export import reload');
    }catch(error){results.push({name,passed:false,error:error.stack});throw error;}
    finally{await context.close();}
  }
}catch(error){console.error(error.stack);process.exitCode=1;}
finally{await browser?.close();server?.kill();fs.writeFileSync(path.join(out,'report.json'),JSON.stringify({results,passed:results.filter(r=>r.passed).length,failed:results.filter(r=>!r.passed).length},null,2));}
