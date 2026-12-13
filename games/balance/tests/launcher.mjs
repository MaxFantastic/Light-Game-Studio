/** Windows app-mode acceptance using the launcher's arguments and a private profile. */
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {chromium} from 'playwright';
import {spawn} from 'node:child_process';

const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const channel=process.argv.find(s=>s.startsWith('--browser='))?.split('=')[1]||'msedge';
const output=path.join(root,'artifacts','launcher',channel);
fs.mkdirSync(output,{recursive:true});
const testRoot=path.join(output,'path # 100%');
fs.mkdirSync(path.join(testRoot,'release'),{recursive:true});
const html=path.join(testRoot,'release','BALANCE_v1.4.8_Standalone.html');
fs.copyFileSync(path.join(root,'release','BALANCE_v1.4.9_Standalone.html'),html);
fs.copyFileSync(path.join(root,'tests/fixtures/legacy-launchers/START_BALANCE_FULLSCREEN.vbs'),path.join(testRoot,'START_BALANCE_FULLSCREEN.vbs'));
// Match the VBS encoding order; exercise real #, %, and spaces on disk.
const url='file:///'+html.replaceAll('%','%25').replaceAll('#','%23').replaceAll('\\','/').replaceAll(' ','%20');
assert.equal(fileURLToPath(url),html);
const profile=fs.mkdtempSync(path.join(output,'profile-'));
let context,browser,processHandle;
const report={channel,mode:'headed app window; VBS arguments with an isolated test profile',url,passed:false};
try{
  // Launch with the shipping arguments, then attach without Playwright overrides.
  const candidates=channel==='msedge'
    ?[path.join(process.env['ProgramFiles(x86)']||'','Microsoft/Edge/Application/msedge.exe'),path.join(process.env.ProgramFiles||'','Microsoft/Edge/Application/msedge.exe')]
    :channel==='chrome'?[path.join(process.env.ProgramFiles||'','Google/Chrome/Application/chrome.exe')]:[chromium.executablePath()];
  const executable=candidates.find(p=>fs.existsSync(p));assert(executable,'browser executable missing');
  processHandle=spawn(executable,['--app='+url,'--window-size=1180,780','--no-first-run','--user-data-dir='+profile,'--remote-debugging-port=0','--remote-debugging-address=127.0.0.1'],{stdio:'ignore'});
  const portFile=path.join(profile,'DevToolsActivePort');
  for(let i=0;i<100&&!fs.existsSync(portFile);i++)await new Promise(resolve=>setTimeout(resolve,100));
  assert(fs.existsSync(portFile),'browser debugging endpoint missing');
  const port=Number(fs.readFileSync(portFile,'utf8').split(/\r?\n/)[0]);
  browser=await chromium.connectOverCDP('http://127.0.0.1:'+port,{noDefaults:true,timeout:10000});
  context=browser.contexts()[0];
  report.browserVersion=browser.version();
  let page;
  for(let i=0;i<100&&!page;i++){page=context.pages().find(p=>p.url().startsWith('file:'));if(!page)await new Promise(resolve=>setTimeout(resolve,100));}
  assert(page,'app-mode game page missing');
  page.setDefaultTimeout(10000);
  await page.bringToFront();
  const cdp=await context.newCDPSession(page);
  const errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  await page.locator('#introStart').waitFor({state:'visible'});
  report.before=await page.evaluate(()=>({outerWidth,outerHeight,innerWidth,innerHeight}));
  await page.locator('#introStart').click();await page.locator('#introOverlay').waitFor({state:'hidden'});
  await page.waitForFunction(()=>!document.body.classList.contains('is-intro'));
  if(await page.locator('#eventOverlay.show').count())await page.locator('#eventChoices button').first().click();
  await page.waitForFunction(()=>Boolean(document.fullscreenElement));
  await page.waitForFunction(()=>innerWidth>=screen.width-2&&innerHeight>=screen.height-2,null,{timeout:5000}).catch(async()=>{
    throw Error('Fullscreen geometry: '+JSON.stringify({page:await page.evaluate(()=>({outerWidth,outerHeight,innerWidth,innerHeight,screenWidth:screen.width,screenHeight:screen.height,fullscreen:Boolean(document.fullscreenElement)})),window:await cdp.send('Browser.getWindowForTarget')}));
  });
  report.fullscreen=await page.evaluate(()=>({outerWidth,outerHeight,innerWidth,innerHeight}));
  await page.screenshot({path:path.join(output,'app-fullscreen.png')});
  await page.locator('#pauseMenuBtn').click();await page.locator('#pauseSave').click();
  assert.match(await page.locator('#pauseSaveMessage').innerText(),/^已保存/);
  await page.locator('#pauseFullscreen').click();await page.waitForFunction(()=>!document.fullscreenElement);
  await page.waitForFunction(width=>window.outerWidth===width,report.before.outerWidth);
  report.after=await page.evaluate(()=>({outerWidth,outerHeight,innerWidth,innerHeight}));
  assert.equal(report.after.outerHeight,report.before.outerHeight,'exit fullscreen restores app window height');
  await page.locator('#pauseReturn').click();
  await page.evaluate(()=>{Math.random=()=>.99;});
  for(let i=0;i<7;i++)await page.getByRole('button',{name:/^休息2小时/}).click();
  assert.equal(await page.locator('body').getAttribute('data-theme'),'night');
  await page.waitForTimeout(2000);
  // Inspect the footer in an actual scrolled viewport (full-page shots stretch fixed layers).
  await page.locator('.credit').scrollIntoViewIfNeeded();
  await page.screenshot({path:path.join(output,'app-window.png')});
  assert.deepEqual(errors,[]);
  report.passed=true;
  console.log('APP MODE PASS '+channel+' '+JSON.stringify({before:report.before,fullscreen:report.fullscreen,after:report.after}));
}catch(error){report.error=error.stack;console.error(error.stack);process.exitCode=1;}
finally{
  await browser?.close();
  if(processHandle?.exitCode===null)processHandle.kill();
  fs.writeFileSync(path.join(output,'report.json'),JSON.stringify(report,null,2));
}
