/** Executes real Inno installers/uninstallers. No UI clicks or production profile access for gameplay. */
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {createHash} from 'node:crypto';
import {spawn,execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {openDesktop,until} from './helpers/desktop.mjs';

const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const output=path.join(root,'artifacts/installer-acceptance');
fs.mkdirSync(output,{recursive:true});
const session=fs.mkdtempSync(path.join(output,'run-'));
const install=path.join(session,'中文 # 100% 游戏');
const executable=path.join(install,'BALANCE.exe');
const version=JSON.parse(fs.readFileSync(path.join(root,'package.json'),'utf8')).version;
const currentRevision=JSON.parse(fs.readFileSync(path.join(root,'build-info.json'),'utf8').replace(/^\uFEFF/,'')).PackageVersion;
const finalSetup=path.join(root,`BALANCE_Setup_${version}_Offline_x64.exe`);
const baseline=path.join(root,'..','BALANCE_v1.4.8','BALANCE_Setup_1.4.8_Offline_x64.exe');
const previousRevision='1.4.8.2';
const registry='HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\{A6279A2A-0578-4A61-92C5-20F34B8D8471}_is1';
const group='BALANCE Acceptance '+path.basename(session);
const quote=value=>"'"+String(value).replaceAll("'","''")+"'";
const hash=file=>createHash('sha256').update(fs.readFileSync(file)).digest('hex');
const report={scope:'Real local Inno Setup silent installation, upgrade and uninstall',baselineInstaller:baseline,currentInstaller:finalSetup,session,install,checks:[],limits:[
  'No manual wizard clicks: this session has no node_repl / Computer Use endpoint.',
  'The host already has WebView2; a clean Windows machine with no Runtime is not covered.',
  'The upgrade baseline is the retained, previously accepted v1.4.8 installer (revision 1.4.8.2).'
]};
let app,ownsInstall=false;
function ps(script){
  return execFileSync('powershell.exe',['-NoProfile','-NonInteractive','-OutputFormat','Text','-EncodedCommand',Buffer.from("$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; [Console]::OutputEncoding=New-Object System.Text.UTF8Encoding; "+script,'utf16le').toString('base64')],
    {encoding:'utf8',windowsHide:true,timeout:30000,env:{...process.env,PSModulePath:path.join(process.env.SystemRoot,'System32/WindowsPowerShell/v1.0/Modules')}}).replace(/^\uFEFF/,'').trim();
}
function registration(){return JSON.parse(ps(`if(Test-Path -LiteralPath ${quote(registry)}){Get-ItemProperty -LiteralPath ${quote(registry)} | Select-Object DisplayVersion,InstallLocation,UninstallString | ConvertTo-Json -Compress}else{'null'}`));}
function execute(file,args,timeout=120000){return new Promise((resolve,reject)=>{
  const child=spawn(file,args,{stdio:'ignore',windowsHide:true});
  const timer=setTimeout(()=>{child.kill();reject(Error('Timed out: '+file));},timeout);
  child.once('error',error=>{clearTimeout(timer);reject(error);});
  child.once('exit',(code,signal)=>{clearTimeout(timer);resolve({code,signal});});
});}
async function setup(file,name,args=[]){
  const log=path.join(output,name+'.log');
  const result=await execute(file,['/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/SP-','/LOG='+log,...args]);
  return {...result,log};
}
async function check(name,fn){const begin=Date.now();try{
  const detail=await fn();report.checks.push({name,passed:true,ms:Date.now()-begin,...(detail?{detail}:{})});console.log('INSTALLER PASS '+name);
}catch(error){report.checks.push({name,passed:false,ms:Date.now()-begin,error:error.stack});throw error;}}
async function close(){
  if(!app)return;
  await app.page.evaluate(()=>chrome.webview.postMessage({type:'balance-test-close'}));
  await until(()=>app.child.exitCode!==null,'installed game closes');assert.equal(app.child.exitCode,0);
  await app.stop();app=null;
}
function manifest(directory){const result={};if(!fs.existsSync(directory))return result;
  function scan(folder){for(const entry of fs.readdirSync(folder,{withFileTypes:true})){const target=path.join(folder,entry.name);
    if(entry.isDirectory())scan(target);else if(entry.isFile())result[path.relative(directory,target)]=hash(target);}}
  scan(directory);return result;
}
function link(file){return JSON.parse(ps(`$s=New-Object -ComObject WScript.Shell;$l=$s.CreateShortcut(${quote(file)});@{Target=$l.TargetPath;Arguments=$l.Arguments;WorkingDirectory=$l.WorkingDirectory}|ConvertTo-Json -Compress`));}
const folders=JSON.parse(ps("@{Desktop=[Environment]::GetFolderPath('DesktopDirectory');Programs=[Environment]::GetFolderPath('Programs');Local=[Environment]::GetFolderPath('LocalApplicationData')}|ConvertTo-Json -Compress"));
const shortcutGame=path.join(folders.Desktop,'余额 BALANCE.lnk');
const shortcutEditor=path.join(folders.Desktop,'余额 BALANCE 开发者修改器.lnk');
const menu=path.join(folders.Programs,group);
const production=path.join(folders.Local,'MaxFantasticGameStudio/BALANCE/WebView2/EBWebView/Default');
const productionBefore={localStorage:manifest(path.join(production,'Local Storage')),indexedDB:manifest(path.join(production,'IndexedDB'))};
const sourceFiles={};
for(const directory of ['js','css','assets']){
  const walk=folder=>{for(const entry of fs.readdirSync(folder,{withFileTypes:true})){const file=path.join(folder,entry.name);if(entry.isDirectory())walk(file);else sourceFiles[path.relative(root,file)]=hash(file);}};
  walk(path.join(root,directory));
}
for(const file of ['index.html','devtools.html'])sourceFiles[file]=hash(path.join(root,file));
const profile=path.join(session,'player-profile');
const key='balance-survival-v1-2-3';
let saved;let finalCash=23456;
try{
  assert.equal(registration(),null,'A user-installed BALANCE already exists; do not replace it for acceptance.');
  assert(!fs.existsSync(shortcutGame)&&!fs.existsSync(shortcutEditor),'Existing desktop shortcuts must not be overwritten by tests.');
  assert(fs.existsSync(baseline)&&fs.existsSync(finalSetup),'Keep the accepted baseline in its own v1.4.7 directory and build the current installer first.');
  await check('pinned Microsoft offline installer signature and full payload',()=>{
    const lock=JSON.parse(fs.readFileSync(path.join(root,'installer/runtime.lock.json'),'utf8'));
    const file=path.join(root,'.cache/installer',lock.filename);
    assert.equal(fs.statSync(file).size,lock.bytes);assert.equal(hash(file),lock.sha256);
    const sig=JSON.parse(ps(`$s=Get-AuthenticodeSignature -LiteralPath ${quote(file)};@{Status=$s.Status.ToString();Signer=$s.SignerCertificate.Subject}|ConvertTo-Json -Compress`));
    assert.equal(sig.Status,'Valid');assert.equal(sig.Signer,lock.signer);
    assert(fs.statSync(finalSetup).size>lock.bytes,'The complete offline prerequisite must be embedded.');return sig;
  });
  await check('install old packaging revision to a Chinese hash percent path without editor or shortcuts',async()=>{
    ownsInstall=true;
    const result=await setup(baseline,'install-baseline',['/DIR='+install,'/GROUP='+group,'/COMPONENTS=game','/TASKS=']);
    assert.equal(result.code,0,fs.readFileSync(result.log,'utf8').slice(-5000));
    assert(fs.existsSync(executable));assert(!fs.existsSync(path.join(install,'wwwroot/devtools.html')));
    assert(!fs.existsSync(shortcutGame)&&!fs.existsSync(shortcutEditor));
    assert.equal(registration().DisplayVersion,previousRevision);
    assert(fs.readFileSync(result.log,'utf8').includes('compatible WebView2 Runtime found; offline prerequisite skipped'));
    fs.writeFileSync(path.join(install,'personal-note.txt'),'unowned file must survive update and uninstall');
    return registration();
  });
  await check('missing optional editor has a clear native message',async()=>{
    const editorProfile=path.join(session,'missing-editor');
    const child=spawn(executable,['--test-mode','--user-data-dir='+editorProfile,'--devtools'],{stdio:'ignore',windowsHide:true});
    try{
      const status=await until(()=>{try{const s=JSON.parse(fs.readFileSync(path.join(editorProfile,'balance-host.json'),'utf8'));return s.statusText.includes('尚未安装')?s:null;}catch{return null;}},'missing editor message');
      assert.equal(status.ready,false);assert.equal(child.exitCode,null);return {message:status.statusText};
    }finally{child.kill();await until(()=>child.exitCode!==null||child.signalCode!==null,'missing editor process cleanup');}
  });
  await check('installed self-contained game runs offline and saves its own progress',async()=>{
    app=await openDesktop({root,output:session,profile,executable,env:{DOTNET_ROOT:path.join(session,'no-dotnet'),DOTNET_MULTILEVEL_LOOKUP:'0'}});
    await app.context.setOffline(true);await app.page.reload();
    await app.page.locator('#difficultySelect').selectOption('normal');await app.page.locator('#introStart').click();
    await app.page.locator('#introOverlay').waitFor({state:'hidden'});
    await app.page.waitForFunction(()=>!document.body.classList.contains('is-intro'));
    if(await app.page.locator('#eventOverlay.show').count())await app.page.locator('#eventChoices button').first().click();
    await app.page.evaluate(()=>{Math.random=()=>.99;});
    await app.page.getByRole('button',{name:/^休息2小时/}).click();
    await app.page.waitForFunction(()=>{const a=document.querySelector('audio');return a&&!a.paused&&a.currentTime>0;});
    saved=await app.page.evaluate(key=>JSON.parse(localStorage.getItem(key)),key);assert.equal(saved.hour,10);
    await app.page.screenshot({path:path.join(output,'installed-game.png')});
    return {runtime:app.host().runtime,hour:saved.hour};
  });
  await check('second game or editor using the same profile is blocked',async()=>{
    const result=await execute(executable,['--test-mode','--user-data-dir='+profile,'--devtools']);
    assert.equal(result.code,2);assert.equal(app.child.exitCode,null);
    assert.equal(JSON.parse(fs.readFileSync(path.join(profile,'balance-instance-blocked.json'),'utf8')).blocked,true);
    assert.equal((await app.page.evaluate(key=>JSON.parse(localStorage.getItem(key)),key)).hour,saved.hour);
  });
  await check('running game blocks installer update without killing the game',async()=>{
    const before=hash(path.join(install,'BALANCE.dll'));
    const result=await setup(finalSetup,'blocked-update');assert.notEqual(result.code,0);
    assert.equal(app.child.exitCode,null);assert.equal(hash(path.join(install,'BALANCE.dll')),before);
    assert.equal(registration().DisplayVersion,previousRevision);return {exitCode:result.code};
  });
  await check('running game blocks uninstall and retains save protection',async()=>{
    const result=await setup(path.join(install,'unins000.exe'),'blocked-uninstall');assert.notEqual(result.code,0);
    assert(fs.existsSync(executable));assert.equal(app.child.exitCode,null);
    await close();return {exitCode:result.code};
  });
  await check('upgrade to final installer remembers location and replaces old files',async()=>{
    fs.writeFileSync(path.join(install,'wwwroot/js/core/settings.js'),'// old packaging fixture');
    const result=await setup(finalSetup,'upgrade-final',['/COMPONENTS=game,editor','/TASKS=desktopgame,desktopeditor']);
    assert.equal(result.code,0,fs.readFileSync(result.log,'utf8').slice(-5000));
    assert.equal(registration().DisplayVersion,currentRevision);
    assert.equal(path.resolve(registration().InstallLocation),path.resolve(install));
    assert.equal(hash(path.join(install,'wwwroot/js/core/settings.js')),hash(path.join(root,'js/core/settings.js')));
    assert(fs.existsSync(path.join(install,'personal-note.txt')));assert(fs.existsSync(path.join(install,'wwwroot/devtools.html')));
    assert.equal(JSON.parse(fs.readFileSync(path.join(install,'install-build.json'),'utf8').replace(/^\uFEFF/,'')).PackageVersion,currentRevision);
    const installedFiles=fs.readdirSync(install,{recursive:true});
    assert.deepEqual(installedFiles.filter(file=>/\.(vbs|bat|cmd|sh)$/i.test(file)),[],'installed product must contain no script launchers');
    assert.deepEqual(installedFiles.filter(file=>/_Standalone\.html$/i.test(file)),[],'installed product must contain no standalone browser release');
  });
  await check('both desktop shortcuts and Start Menu entries have the correct distinct targets',()=>{
    const game=link(shortcutGame),editor=link(shortcutEditor);
    assert.equal(path.resolve(game.Target),path.resolve(executable));assert.equal(game.Arguments,'');
    assert.equal(path.resolve(editor.Target),path.resolve(executable));assert.equal(editor.Arguments,'--devtools');
    assert.equal(path.resolve(game.WorkingDirectory),path.resolve(install));
    for(const name of ['余额 BALANCE.lnk','开发者存档修改器.lnk','卸载余额 BALANCE.lnk'])assert(fs.existsSync(path.join(menu,name)),name);
    return {game,editor};
  });
  await check('older installer cannot downgrade a newer installed revision',async()=>{
    const before=hash(path.join(install,'BALANCE.dll'));
    const result=await setup(baseline,'reject-downgrade');assert.notEqual(result.code,0);
    assert.equal(registration().DisplayVersion,currentRevision);assert.equal(hash(path.join(install,'BALANCE.dll')),before);
    return {exitCode:result.code};
  });
  await check('all gameplay and self-contained runtime files match published sources',()=>{
    const before=sourceFiles;
    let count=0;for(const [file,expected] of Object.entries(before)){
      assert.equal(hash(path.join(root,file)),expected,'source gameplay changed: '+file);
      assert.equal(hash(path.join(install,'wwwroot',file)),expected,'installed file mismatch: '+file);count++;
    }
    for(const file of ['BALANCE.exe','BALANCE.dll','coreclr.dll','hostfxr.dll','Microsoft.Web.WebView2.Core.dll'])
      assert.equal(hash(path.join(install,file)),hash(path.join(root,'release/BALANCE_WebView_Preview',file)));
    return {gameplayFiles:count};
  });
  await check('installed editor uses the shared isolated save and opens the normal game',async()=>{
    app=await openDesktop({root,output:session,profile,executable,editor:true});
    const current=await app.page.evaluate(key=>JSON.parse(localStorage.getItem(key)),key);assert.equal(current.hour,saved.hour);
    await app.page.locator('[data-panel="advanced"]').click();
    await app.page.locator('#jsonEditor').fill(JSON.stringify({...current,cash:23456}));
    await app.page.locator('#applyJson').click();await app.page.locator('#saveBtn').click();
    assert.equal((await app.page.evaluate(key=>JSON.parse(localStorage.getItem(key)),key)).cash,23456);
    await app.page.screenshot({path:path.join(output,'installed-editor.png')});
    await app.page.locator('#gameBtn').click();await app.page.locator('#introStart').waitFor({state:'visible'});
    assert.equal((await app.page.evaluate(key=>JSON.parse(localStorage.getItem(key)),key)).cash,23456);
    await app.page.locator('#introStart').click();await app.page.locator('#introOverlay').waitFor({state:'hidden'});
    await app.page.waitForFunction(()=>!document.body.classList.contains('is-intro'));
    if(await app.page.locator('#eventOverlay.show').count())await app.page.locator('#eventChoices button').first().click();
    await app.page.evaluate(async()=>{const {state,save}=await import('./js/core/state.js');const {render}=await import('./js/ui/view.js');state.progressPhase='stage2';render();save();});
    await app.page.locator('[data-main="city"]').click();await app.page.locator('[data-tab="stocks"]').click();
    await app.page.locator('#stockQuantity').fill('10');await app.page.locator('#stockBuy').click();await app.page.locator('#stockTradeConfirm').click();await app.page.locator('#stockTradeOverlay').waitFor({state:'hidden'});
    const portfolioSave=await app.page.evaluate(key=>JSON.parse(localStorage.getItem(key)),key);assert.equal(portfolioSave.stockMarket.holdings.consumer.shares,10);finalCash=portfolioSave.cash;assert(finalCash<23456);
    await app.page.screenshot({path:path.join(output,'installed-stock-exchange.png'),fullPage:true});
    await app.page.locator('#pauseMenuBtn').click();await app.page.locator('#pauseQuit').click();
    await until(()=>app.child.exitCode!==null,'installed editor -> game -> menu save and quit');
    assert.equal(app.child.exitCode,0);await app.stop();app=null;
  });
  await check('repair can deselect editor and remove both desktop shortcuts',async()=>{
    const result=await setup(finalSetup,'remove-components',['/COMPONENTS=game','/TASKS=']);assert.equal(result.code,0);
    assert(!fs.existsSync(path.join(install,'wwwroot/devtools.html')));assert(!fs.existsSync(shortcutGame)&&!fs.existsSync(shortcutEditor));
    assert(!fs.existsSync(path.join(menu,'开发者存档修改器.lnk')));assert(fs.existsSync(executable));
  });
  await check('upgrade cannot silently leave two installation directories',async()=>{
    const other=path.join(session,'different-location');const result=await setup(finalSetup,'reject-location-change',['/DIR='+other]);
    assert.notEqual(result.code,0);assert(!fs.existsSync(path.join(other,'BALANCE.exe')));assert(fs.existsSync(executable));
  });
  await check('same-version repair can add editor with its shortcut only',async()=>{
    const result=await setup(finalSetup,'editor-only-shortcut',['/COMPONENTS=game,editor','/TASKS=desktopeditor']);assert.equal(result.code,0);
    assert(!fs.existsSync(shortcutGame));assert(fs.existsSync(shortcutEditor));assert(fs.existsSync(path.join(install,'wwwroot/devtools.html')));
  });
  await check('uninstall removes owned files shortcuts and registration but preserves personal files',async()=>{
    const savedBefore=manifest(path.join(profile,'EBWebView/Default/Local Storage'));
    const result=await setup(path.join(install,'unins000.exe'),'uninstall-final');assert.equal(result.code,0);
    await until(()=>!fs.existsSync(path.join(install,'unins000.exe')),'self-deleting uninstaller');
    assert(!fs.existsSync(executable));assert(!fs.existsSync(path.join(install,'wwwroot/index.html')));
    assert(!fs.existsSync(shortcutGame)&&!fs.existsSync(shortcutEditor));assert.equal(registration(),null);
    assert(!fs.existsSync(path.join(menu,'开发者存档修改器.lnk')));assert(!fs.existsSync(path.join(menu,'余额 BALANCE.lnk')));
    assert(fs.existsSync(path.join(install,'personal-note.txt')));assert.deepEqual(manifest(path.join(profile,'EBWebView/Default/Local Storage')),savedBefore);
    ownsInstall=false;
  });
  await check('clean reinstall still resumes the isolated progress saved before uninstall',async()=>{
    ownsInstall=true;
    const result=await setup(finalSetup,'reinstall',['/DIR='+install,'/GROUP='+group,'/TYPE=standard','/TASKS=']);assert.equal(result.code,0);
    app=await openDesktop({root,output:session,profile,executable});
    const resumed=await app.page.evaluate(key=>JSON.parse(localStorage.getItem(key)),key);assert.equal(resumed.cash,finalCash);assert.equal(resumed.hour,10);assert.equal(resumed.stockMarket.holdings.consumer.shares,10);
    assert(!fs.existsSync(path.join(install,'wwwroot/devtools.html')));await close();
    const removed=await setup(path.join(install,'unins000.exe'),'uninstall-reinstall');assert.equal(removed.code,0);
    await until(()=>!fs.existsSync(path.join(install,'unins000.exe')),'reinstall cleanup');ownsInstall=false;
  });
  await check('production save and imported media were not changed',()=>{
    assert.deepEqual({localStorage:manifest(path.join(production,'Local Storage')),indexedDB:manifest(path.join(production,'IndexedDB'))},productionBefore);
    return {storageFiles:Object.keys(productionBefore.localStorage).length,indexedDBFiles:Object.keys(productionBefore.indexedDB).length};
  });
}catch(error){report.error=error.stack;console.error(error.stack);process.exitCode=1;}
finally{
  await app?.stop();
  if(ownsInstall){
    // Only undo a registration created by this run, and only for its exact workspace install path.
    const record=registration();if(record&&path.resolve(record.InstallLocation)===path.resolve(install)&&fs.existsSync(path.join(install,'unins000.exe')))
      report.emergencyCleanup=await setup(path.join(install,'unins000.exe'),'cleanup-after-failure');
  }
  report.installerSHA256=fs.existsSync(finalSetup)?hash(finalSetup):null;
  report.passed=report.checks.filter(c=>c.passed).length;report.failed=report.checks.filter(c=>!c.passed).length;
  report.completedAt=new Date().toISOString();report.allPassed=!report.error&&report.failed===0;
  fs.writeFileSync(path.join(output,'report.json'),JSON.stringify(report,null,2));
  console.log('INSTALLER RESULT '+report.passed+'/'+report.checks.length);
}
