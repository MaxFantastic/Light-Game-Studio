import {getAsset,putAsset} from './local-assets.js';

// Appearance settings deliberately live outside the game's save JSON so media cannot bloat saves.
const MODE_KEY='balance-wallpaper-mode-v1';
const SETTINGS_KEY='balance-wallpaper-controls-v145';
const MAX_BYTES=12*1024*1024;
let currentUrl=null;
let settings={visibility:55,frost:65};
let restoringFullscreen=false;

const $=id=>document.getElementById(id);
const clamp=n=>Math.min(100,Math.max(0,Number(n)||0));
const validImage=file=>file && file.size>0 && file.size<=MAX_BYTES &&
  (['image/png','image/jpeg','image/webp'].includes(file.type)||/\.(png|jpe?g|webp)$/i.test(file.name||''));
const setStatus=msg=>{if($('wallpaperStatus'))$('wallpaperStatus').textContent=msg;};
function clearUrl(){if(currentUrl){URL.revokeObjectURL(currentUrl);currentUrl=null;}}
function remember(){try{localStorage.setItem(SETTINGS_KEY,JSON.stringify(settings));}catch(_){}}
function applySettings(){
  const visibility=clamp(settings.visibility),frost=clamp(settings.frost);
  document.body.style.setProperty('--wallpaper-image-opacity',(visibility/100).toFixed(2));
  document.body.style.setProperty('--wallpaper-cover-alpha',(0.18+(100-visibility)/100*.56).toFixed(3));
  document.body.style.setProperty('--wallpaper-frost-blur',`${Math.round(8+frost*.34)}px`);
  document.body.style.setProperty('--wallpaper-panel-opacity',`${Math.round(66+frost*.22)}%`);
  $('wallpaperVisibility').value=String(visibility);
  $('wallpaperFrost').value=String(frost);
  $('wallpaperVisibilityValue').textContent=`${visibility}%`;
  $('wallpaperFrostValue').textContent=`${frost}%`;
}
export function solidWallpaper(){
  clearUrl();
  document.body.classList.remove('wallpaper-enabled');
  document.body.style.removeProperty('--balance-wallpaper');
  try{localStorage.setItem(MODE_KEY,'solid');}catch(_){}
  setStatus('当前：原始纯色动态昼夜背景');
}
async function loadImage(blob){
  clearUrl();currentUrl=URL.createObjectURL(blob);
  document.body.style.setProperty('--balance-wallpaper',`url("${currentUrl}")`);
  document.body.classList.add('wallpaper-enabled');
  try{localStorage.setItem(MODE_KEY,'image');}catch(_){}
  setStatus('当前：自定义壁纸。可实时调整壁纸可见度与毛玻璃强度。');
}
export function initWallpaper(){
  const panel=$('wallpaperOverlay'),fileInput=$('wallpaperFile'),drop=$('wallpaperDrop');
  const restore=$('wallpaperFullscreen');
  const isOpen=()=>panel.classList.contains('open');
  const updateFullscreen=()=>{
    restore.hidden=!(restoringFullscreen && document.fullscreenEnabled && !document.fullscreenElement);
    if(document.fullscreenElement)restoringFullscreen=false;
  };
  const close=()=>{panel.classList.remove('open');document.body.classList.remove('wallpaper-open');panel.setAttribute('aria-hidden','true');restoringFullscreen=false;updateFullscreen();};
  const open=()=>{
    // Pause menu is closed by the first, synchronous click handler registered in main.js.
    panel.classList.add('open');document.body.classList.add('wallpaper-open');panel.setAttribute('aria-hidden','false');
    restoringFullscreen=Boolean(document.fullscreenElement);
    updateFullscreen();$('wallpaperClose').focus();
  };
  $('pauseWallpaper').addEventListener('click',open);
  $('wallpaperClose').addEventListener('click',close);
  $('wallpaperSolid').addEventListener('click',solidWallpaper);
  restore.addEventListener('click',()=>{
    if(!document.fullscreenEnabled){setStatus('当前浏览器无法进入全屏，可尝试 F11。');return;}
    document.documentElement.requestFullscreen().then(()=>{
      restoringFullscreen=false;updateFullscreen();
      setStatus('已恢复全屏。');
    }).catch(()=>setStatus('浏览器拒绝恢复全屏，请在游戏内点击全屏按钮或尝试 F11。'));
  });
  document.addEventListener('fullscreenchange',updateFullscreen);

  async function importFile(file){
    if(!file)return;
    if(!validImage(file)){setStatus('格式或大小不符合要求：仅 JPG / PNG / WebP，且不超过 12 MB。');return;}
    setStatus('正在保存本地壁纸…');
    try{
      await putAsset({id:'wallpaper:current',blob:file,title:file.name||'本地图片'});
      await loadImage(file);
      if(restoringFullscreen && !document.fullscreenElement){
        updateFullscreen();setStatus('壁纸已保存。系统文件选择器退出了全屏，请点击「恢复全屏」。');
      }
    }catch(err){setStatus('壁纸保存失败：'+(err?.message||String(err)));}
  }
  $('wallpaperChoose').addEventListener('click',()=>{
    restoringFullscreen=Boolean(document.fullscreenEnabled);
    fileInput.click();
  });
  fileInput.addEventListener('change',async e=>{
    const file=e.target.files?.[0];e.target.value='';
    // File selection can dismiss the browser's document fullscreen. Try recovering
    // immediately while a trusted change event may still have transient activation.
    // If disallowed, the dedicated in-game Restore fullscreen button remains available.
    if(file && restoringFullscreen && !document.fullscreenElement && document.fullscreenEnabled){
      try{await document.documentElement.requestFullscreen();}catch(_){}
    }
    await importFile(file);updateFullscreen();
  });
  // Drag-and-drop and clipboard avoid native OS file chooser in fullscreen where supported.
  ['dragenter','dragover'].forEach(name=>drop.addEventListener(name,e=>{
    e.preventDefault();if(isOpen())drop.classList.add('drag-over');
  }));
  ['dragleave','drop'].forEach(name=>drop.addEventListener(name,e=>{
    e.preventDefault();drop.classList.remove('drag-over');
  }));
  drop.addEventListener('drop',e=>{if(isOpen())importFile(e.dataTransfer?.files?.[0]);});
  drop.addEventListener('keydown',e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();$('wallpaperChoose').click();}});
  document.addEventListener('paste',e=>{
    if(!isOpen())return;
    const file=Array.from(e.clipboardData?.items||[]).find(item=>item.kind==='file'&&item.type.startsWith('image/'))?.getAsFile();
    if(file){e.preventDefault();importFile(file);}
  });
  for(const [id,key] of [['wallpaperVisibility','visibility'],['wallpaperFrost','frost']]){
    $(id).addEventListener('input',e=>{settings[key]=clamp(e.target.value);applySettings();remember();});
  }
  document.addEventListener('keydown',e=>{
    if(e.key==='Escape'&&isOpen()){e.stopPropagation();close();}
  });
  try{
    const remembered=JSON.parse(localStorage.getItem(SETTINGS_KEY)||'null');
    if(remembered){settings.visibility=clamp(remembered.visibility);settings.frost=clamp(remembered.frost);}
  }catch(_){/* Corrupt appearance preferences use defaults. */}
  applySettings();
  try{
    if(localStorage.getItem(MODE_KEY)==='image')getAsset('wallpaper:current').then(row=>{
      if(row?.blob)loadImage(row.blob);else solidWallpaper();
    }).catch(()=>solidWallpaper());
    else solidWallpaper();
  }catch(_){solidWallpaper();}
}
