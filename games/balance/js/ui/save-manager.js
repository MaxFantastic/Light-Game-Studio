import {state,defaultState,createSaveSnapshot} from '../core/state.js';
import {SAVE_KEY} from '../core/settings.js';
import {encodeBal,decodeBal} from '../core/bal-file.js';
import {exportBalFile,importBalFile} from './file-dialogs.js';
import {toast} from './notifications.js';
import {isActionBusy} from './presentation148.js';

export function initSaveManager(){
  const exportButton=document.getElementById('pauseExport'),importButton=document.getElementById('pauseImport');
  const message=document.getElementById('pauseSaveMessage');
  const overlay=document.createElement('div');overlay.id='balImportOverlay';overlay.className='bal-import-overlay';
  overlay.setAttribute('role','dialog');overlay.setAttribute('aria-modal','true');overlay.setAttribute('aria-labelledby','balImportTitle');overlay.setAttribute('aria-hidden','true');
  overlay.innerHTML='<div class="bal-import-panel"><span class="pause-kicker">BALANCE / SAVE MANAGEMENT</span><h2 id="balImportTitle">导入游戏进度</h2><p>应用后将替换当前进度并重新载入游戏。当前进度会先备份；音乐、壁纸和外观设置保持不变。</p><div class="bal-import-details" id="balImportDetails"></div><p id="balImportStatus" class="bal-import-status" role="status"></p><div class="bal-import-buttons"><button type="button" id="balImportCancel">取消，保留当前进度</button><button type="button" id="balImportApply">应用并重新载入</button></div></div>';
  document.body.append(overlay);
  const details=document.getElementById('balImportDetails'),status=document.getElementById('balImportStatus');
  const cancel=document.getElementById('balImportCancel'),apply=document.getElementById('balImportApply');
  let busy=false,staged=null;
  const setBusy=value=>{busy=value;exportButton.disabled=value;importButton.disabled=value;};
  const hide=()=>{overlay.classList.remove('open');overlay.setAttribute('aria-hidden','true');staged=null;importButton.focus();};
  cancel.addEventListener('click',hide);
  overlay.addEventListener('click',event=>{if(event.target===overlay)hide();});
  document.addEventListener('keydown',event=>{if(event.key==='Escape'&&overlay.classList.contains('open')){event.preventDefault();event.stopImmediatePropagation();hide();}},true);
  exportButton.addEventListener('click',async()=>{
    if(busy||isActionBusy())return;setBusy(true);
    try{
      // Capture before the asynchronous compression or the user's save dialog.
      const snapshot=JSON.parse(JSON.stringify(createSaveSnapshot()));
      const bytes=await encodeBal(snapshot);
      const result=await exportBalFile(bytes,`BALANCE_v1.4.9_Day${snapshot.day}.bal`);
      message.textContent=result.cancelled?'已取消导出。':`已导出 .bal 存档 · 第 ${snapshot.day} 天`;
      if(!result.cancelled)toast('游戏进度已导出','good');
    }catch(error){message.textContent='导出失败：'+error.message;toast('存档未能导出','bad');}
    finally{setBusy(false);}
  });
  importButton.addEventListener('click',async()=>{
    if(busy||isActionBusy())return;setBusy(true);
    try{
      const file=await importBalFile();if(!file){message.textContent='已取消导入。';return;}
      const envelope=await decodeBal(file.bytes);staged=envelope.progress;
      details.innerHTML='';
      for(const text of [file.name,`第 ${staged.day} 天 · ${String(staged.hour).padStart(2,'0')}:${String(staged.minute).padStart(2,'0')}`,`现金 ¥${Number(staged.cash).toLocaleString('zh-CN')}`,`来源版本 ${envelope.gameVersion}`]){
        const row=document.createElement('div');row.textContent=text;details.append(row);
      }
      status.textContent='';overlay.classList.add('open');overlay.setAttribute('aria-hidden','false');cancel.focus();
    }catch(error){message.textContent='导入失败：'+error.message;toast('文件未导入，当前进度保持不变','bad');}
    finally{setBusy(false);}
  });
  apply.addEventListener('click',()=>{
    if(!staged||busy)return;
    apply.disabled=true;
    try{
      const next={...defaultState(),...staged,sound:state.sound};
      const original=JSON.stringify(createSaveSnapshot());
      // Both writes are synchronous and atomic per key. If the second fails, the active save is unchanged.
      localStorage.setItem(SAVE_KEY+':import-backup',original);
      localStorage.setItem(SAVE_KEY,JSON.stringify(next));
      window.balanceImportApplying=true;
      // Unload/native-close must not save the old in-memory state over the imported snapshot.
      location.reload();
    }catch(error){window.balanceImportApplying=false;status.textContent='无法应用存档，当前进度已保留：'+error.message;apply.disabled=false;}
  });
}
