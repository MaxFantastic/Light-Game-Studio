import {SONGS} from "../data/tracks.js";
import {listAssets,putAsset,removeAsset} from "../ui/local-assets.js";
import {MUSIC_SAVE_KEY} from "../core/settings.js";


  "use strict";
  const songs=SONGS.map(x=>({...x}));

  const KEY=MUSIC_SAVE_KEY;
  const $=id=>document.getElementById(id);
  const audio=$("musicAudio"), panel=$("musicBox"), trigger=$("musicBoxBtn"), quick=$("musicQuickBtn"),
    title=$("musicCurrentTitle"),artist=$("musicCurrentArtist"),list=$("musicTracklist"),
    progress=$("musicProgress"),elapsed=$("musicElapsed"),duration=$("musicDuration"),
    toggle=$("musicToggle"),status=$("musicStatus"),vol=$("musicVolume"),volText=$("musicVolumeText");
  let preferences={track:0,volume:45};
  try{
    const v=JSON.parse(localStorage.getItem(KEY)||"null");
    if(v&&Number.isInteger(v.track)&&v.track>=0&&v.track<songs.length) preferences.track=v.track;
    if(v&&Number.isFinite(v.volume))preferences.volume=Math.max(0,Math.min(100,Math.round(v.volume)));
  }catch(e){}
  let current=preferences.track, started=false;
  // Seeking is a two-phase operation: preview the target, then confirm that the
  // media element actually arrived there. Never overwrite the preview with the
  // old playback position while a seek is pending.
  let dragging=false, queuedFraction=null, seekRequest=null, seekRetryTimer=null;
  audio.volume=preferences.volume/100;
  vol.value=String(preferences.volume);
  volText.textContent=preferences.volume+"%";
  const persist=()=>{try{localStorage.setItem(KEY,JSON.stringify({track:current,trackId:songs[current]?.id,volume:Math.round(audio.volume*100)}));}catch(e){}};
  const fmt=x=>{if(!Number.isFinite(x)||x<0)return "0:00";const n=Math.floor(x);return Math.floor(n/60)+":"+String(n%60).padStart(2,"0");};
  function refresh(){
    const song=songs[current];
    title.textContent=song.title; artist.textContent=song.artist;
    const playing=started&&!audio.paused&&!audio.ended;
    toggle.textContent=playing?"Ⅱ 暂停":"▶ 播放";
    quick.textContent=playing?"Ⅱ 暂停音乐":"▶ 继续音乐";
    quick.title=playing?"暂停音乐":"继续播放音乐";
    trigger.classList.toggle("playing",playing);
    for(const node of (list.querySelectorAll?.(".music-track")||list.children)){
      const active=Number(node.dataset.index)===current;
      node.classList.toggle("active",active);
      node.setAttribute("aria-current",active?"true":"false");
      const mark=node.querySelector(".music-playing-mark");if(mark)mark.textContent=active?(playing?"♫":"♪"):"";
    }
  }
  function setStatus(str){status.textContent=str;}
  function sourceForCurrent(){
    if(audio.dataset.track===String(current)&&audio.src)return;
    audio.src=songs[current].src;
    audio.dataset.track=String(current);
    if(seekRetryTimer!==null){clearTimeout(seekRetryTimer);seekRetryTimer=null;}
    progress.value="0";dragging=false;queuedFraction=null;seekRequest=null;
    elapsed.textContent="0:00";duration.textContent="0:00";
    audio.load();
  }
  function tryPlay(){
    started=true;
    sourceForCurrent();
    setStatus("播放中 · 播放结束将自动切换到下一首");
    try{
      const pending=audio.play();
      if(pending&&typeof pending.catch==="function") pending.catch(err=>{
        if(err?.name!=="AbortError")setStatus("浏览器尚未允许音频播放，请点击 ▶ 继续。");
        refresh();
      });
    }catch(e){setStatus("音乐未能启动，请点击 ▶ 重试。");}
    refresh();
  }
  function choose(i,autoPlay=true){
    current=(i+songs.length)%songs.length;
    audio.pause();
    audio.removeAttribute("src");audio.dataset.track="";
    audio.load();
    persist();
    refresh();
    if(autoPlay)tryPlay();
    else setStatus("已选择歌曲，等待播放。");
  }
  function previous(){choose(current-1);}
  function next(){choose(current+1);}
  function flip(){
    if(audio.paused||!started)tryPlay();
    else{audio.pause();setStatus("音乐已暂停，游戏内时间不受影响。");refresh();}
  }
  function showPanel(show){
    panel.classList.toggle("open",show);
    panel.setAttribute("aria-hidden",show?"false":"true");
    trigger.classList.toggle("on",show);
    trigger.setAttribute("aria-expanded",show?"true":"false");
  }
  function rebuildPlaylist(){
    list.innerHTML="";
    songs.forEach((s,i)=>{
    const b=document.createElement("button");b.type="button";b.className="music-track";b.dataset.index=String(i);
    const num=document.createElement("span");num.className="music-track-index";num.textContent=String(i+1).padStart(2,"0");
    const body=document.createElement("span");body.className="music-track-body";
    const name=document.createElement("span");name.className="music-track-name";name.textContent=s.title;
    const composer=document.createElement("span");composer.className="music-track-artist";composer.textContent=s.artist;
    const mark=document.createElement("span");mark.className="music-playing-mark";
    body.append(name,composer);b.append(num,body,mark);
    b.addEventListener("click",()=>choose(i));
    if(s.custom){
      const remove=document.createElement('button');remove.type='button';remove.className='custom-remove';
      remove.textContent='移除';remove.title='删除这首本地曲目';
      // Button inside button is invalid HTML. Use separate sibling outside track button.
      const outer=document.createElement('div');outer.className='music-custom-row';outer.append(b,remove);
      remove.addEventListener('click',async()=>{
        const playing=songs[current]?.id===s.id;
        try{await removeAsset(s.id);if(playing)choose(0,false);
          const i=songs.findIndex(x=>x.id===s.id);if(i>=0){const removed=songs.splice(i,1)[0];if(removed.objectUrl)URL.revokeObjectURL(removed.objectUrl);if(i<current){current--;audio.dataset.track=String(current);}}
          if(current>=songs.length)current=0;
          refreshLibraryInfo();rebuildPlaylist();refresh();persist();
        }catch(err){setStatus('无法删除本地音乐：'+err.message);}
      });list.appendChild(outer);
    }else list.appendChild(b);
    });refresh();
  }
  function refreshLibraryInfo(){
    const total=songs.filter(x=>x.custom).length;
    const info=$('musicLibraryInfo');if(info)info.textContent=`内置 Lullaby · 自选曲目 ${total}/15 首 · 音乐保存在当前浏览器，不会上传。`;
    const label=panel.querySelector('.music-list-label');if(label)label.textContent=`播放列表 · ${songs.length} 首`;
  }
  rebuildPlaylist();refreshLibraryInfo();
  // IndexedDB stores original file Blobs; object URLs are recreated every launch.
  async function restoreCustomSongs(){
    try{
      const records=await listAssets('track:');
      for(const row of records.sort((a,b)=>a.created-b.created)){
        if(!row.blob)continue;
        songs.push({id:row.id,title:row.title,artist:'本地音乐',src:URL.createObjectURL(row.blob),custom:true,objectUrl:null});
        songs[songs.length-1].objectUrl=songs[songs.length-1].src;
      }
      const prefs=JSON.parse(localStorage.getItem(KEY)||'null');
      const wanted=songs.findIndex(x=>x.id===prefs?.trackId);
      if(wanted>=0 && !started){current=wanted;audio.dataset.track='';}
      refreshLibraryInfo();rebuildPlaylist();refresh();
    }catch(err){setStatus('本地音乐读取失败：'+err.message);}
  }
  restoreCustomSongs();
  $('musicImportFile')?.addEventListener('change',async e=>{
    const files=[...e.target.files];e.target.value='';
    let count=0;
    for(const file of files){
      if(songs.filter(s=>s.custom).length>=15){setStatus('最多保存 15 首自选歌曲。');break;}
      if(file.size>25*1024*1024 || !file.size){setStatus('音乐文件需小于 25 MB。');continue;}
      if(!file.type.startsWith('audio/') && !/\.(mp3|m4a|ogg|wav|flac)$/i.test(file.name)){setStatus('请选择音频文件。');continue;}
      const id='track:'+Date.now()+'-'+Math.random().toString(36).slice(2);
      try{
        await putAsset({id,title:file.name.replace(/\.[^.]+$/,''),created:Date.now(),blob:file});
        const src=URL.createObjectURL(file);
        songs.push({id,title:file.name.replace(/\.[^.]+$/,''),artist:'本地音乐',src,objectUrl:src,custom:true});
        count++;
      }catch(err){setStatus('无法保存音乐（可能是浏览器空间不足）：'+err.message);}
    }
    refreshLibraryInfo();rebuildPlaylist();refresh();
    if(count)setStatus(`已添加 ${count} 首本地音乐。点击曲目即可播放。`);
  });
  $('musicClearCustom')?.addEventListener('click',async()=>{
    try{
      const records=await listAssets('track:');for(const x of records)await removeAsset(x.id);
      if(songs[current]?.custom)choose(0,false);
      for(const s of songs.filter(x=>x.custom)){if(s.objectUrl)URL.revokeObjectURL(s.objectUrl);}
      songs.splice(1);current=0;refreshLibraryInfo();rebuildPlaylist();refresh();persist();
      setStatus('已清空自选音乐，保留内置 Lullaby。');
    }catch(err){setStatus('清理失败：'+err.message);}
  });
  trigger.addEventListener("click",()=>showPanel(!panel.classList.contains("open")));
  $("musicCloseBtn").addEventListener("click",()=>showPanel(false));
  $("musicPrev").addEventListener("click",previous);
  $("musicNext").addEventListener("click",next);
  toggle.addEventListener("click",flip);
  quick.addEventListener("click",flip);
  document.addEventListener("pointerdown",e=>{if(panel.classList.contains("open")&&!panel.contains(e.target)&&!trigger.contains(e.target))showPanel(false);});
  document.addEventListener("keydown",e=>{if(e.key==="Escape"&&panel.classList.contains("open"))showPanel(false);});
  vol.addEventListener("input",()=>{audio.volume=Number(vol.value)/100;volText.textContent=vol.value+"%";persist();});
  function mediaDuration(){
    if(Number.isFinite(audio.duration)&&audio.duration>0)return audio.duration;
    if(audio.seekable?.length){
      const end=audio.seekable.end(audio.seekable.length-1);
      if(Number.isFinite(end)&&end>0)return end;
    }
    return 0;
  }
  function clampTime(seconds){
    const total=mediaDuration();
    return total>0?Math.max(0,Math.min(Math.max(0,total-.05),seconds)):Math.max(0,seconds);
  }
  function paintTime(seconds){
    const total=mediaDuration();
    if(total>0)progress.value=String(Math.round(1000*clampTime(seconds)/total));
    elapsed.textContent=fmt(seconds);
    duration.textContent=fmt(total);
  }
  function updateProgress(){
    const total=mediaDuration();
    duration.textContent=fmt(total);
    if(dragging){
      if(total>0)elapsed.textContent=fmt(total*Number(progress.value)/1000);
      return;
    }
    if(seekRequest){paintTime(seekRequest.target);return;}
    if(queuedFraction!==null){
      progress.value=String(Math.round(queuedFraction*1000));
      elapsed.textContent=total?fmt(total*queuedFraction):"0:00";
      return;
    }
    paintTime(audio.currentTime||0);
  }
  function stopRetry(){
    if(seekRetryTimer!==null){clearTimeout(seekRetryTimer);seekRetryTimer=null;}
  }
  function confirmSeek(){
    if(!seekRequest)return;
    const distance=Math.abs(audio.currentTime-seekRequest.target);
    if(!Number.isFinite(audio.currentTime)||distance>1.4)return;
    // The seeked/timeupdate event is proof that the media state advanced.
    seekRequest=null;stopRetry();
    setStatus("跳转成功 · " + fmt(audio.currentTime));
    updateProgress();
  }
  function attemptSeek(){
    if(!seekRequest)return;
    if(mediaDuration()<=0){setStatus("正在读取歌曲信息，稍后跳转…");return;}
    const request=seekRequest;
    request.target=clampTime(request.target);
    request.attempts++;
    paintTime(request.target);
    try{
      audio.currentTime=request.target;
      setStatus("正在跳转到 " + fmt(request.target) + " …");
    }catch(err){
      setStatus("跳转尚不可用，等待音乐加载…");
    }
    stopRetry();
    seekRetryTimer=setTimeout(()=>{
      seekRetryTimer=null;
      if(seekRequest!==request)return;
      if(request.attempts<3){attemptSeek();return;}
      seekRequest=null;
      setStatus("跳转失败：请等待歌曲加载后重试，或使用离线完整音频版。");
      updateProgress();
    },3000);
  }
  function seekToSeconds(seconds){
    const total=mediaDuration();
    if(!total){
      queuedFraction=null;
      setStatus("尚未获取歌曲时长，请等待音乐加载后重试。");
      return;
    }
    stopRetry();
    queuedFraction=null;
    seekRequest={target:clampTime(seconds),attempts:0};
    attemptSeek();
  }
  function seekToFraction(frac){
    frac=Math.max(0,Math.min(1,Number(frac)||0));
    const total=mediaDuration();
    if(!total){
      queuedFraction=frac;
      progress.value=String(Math.round(frac*1000));
      setStatus("读取歌曲时长后将跳转到指定位置…");
      return;
    }
    seekToSeconds(frac*total);
  }
  function previewSeek(){
    dragging=true;
    const total=mediaDuration();
    if(total>0)elapsed.textContent=fmt(total*Number(progress.value)/1000);
  }
  function commitSeek(){
    if(!dragging)return;
    const value=Number(progress.value)/1000;
    dragging=false;
    seekToFraction(value);
  }
  function seekBySeconds(delta){
    const base=seekRequest?seekRequest.target:(Number.isFinite(audio.currentTime)?audio.currentTime:0);
    seekToSeconds(base+delta);
  }
  progress.addEventListener("pointerdown",()=>{dragging=true;});
  progress.addEventListener("input",previewSeek);
  progress.addEventListener("change",commitSeek);
  progress.addEventListener("pointerup",commitSeek);
  progress.addEventListener("pointercancel",()=>{dragging=false;updateProgress();});
  progress.addEventListener("keyup",e=>{
    if(["ArrowLeft","ArrowRight","Home","End","PageUp","PageDown"].includes(e.key))commitSeek();
  });
  $("musicBack15").addEventListener("click",()=>seekBySeconds(-15));
  $("musicForward15").addEventListener("click",()=>seekBySeconds(15));
  audio.addEventListener("timeupdate",()=>{confirmSeek();updateProgress();});
  audio.addEventListener("seeked",()=>{confirmSeek();updateProgress();});
  audio.addEventListener("durationchange",()=>{
    if(queuedFraction!==null && mediaDuration()>0){const f=queuedFraction;queuedFraction=null;seekToFraction(f);}
    updateProgress();
  });
  audio.addEventListener("loadedmetadata",()=>{
    if(queuedFraction!==null && mediaDuration()>0){const f=queuedFraction;queuedFraction=null;seekToFraction(f);}
    else if(seekRequest&&seekRequest.attempts===0)attemptSeek();
    updateProgress();
  });
  audio.addEventListener("canplay",()=>{
    if(queuedFraction!==null && mediaDuration()>0){const f=queuedFraction;queuedFraction=null;seekToFraction(f);}
    updateProgress();
  });
  audio.addEventListener("progress",()=>{
    if(queuedFraction!==null&&mediaDuration()>0){const f=queuedFraction;queuedFraction=null;seekToFraction(f);}
  });
  audio.addEventListener("play",refresh);
  audio.addEventListener("pause",refresh);
  audio.addEventListener("ended",()=>{setStatus("正在播放下一首…");next();});
  audio.addEventListener("error",()=>{if(started)setStatus("当前曲目播放失败，可选择其他歌曲重试。");refresh();});
  window.balanceMusic={
    startFromGameGesture(){if(!started||audio.paused)tryPlay();},
    hidePanel(){showPanel(false);},
    returnToIntro(){stopRetry();dragging=false;queuedFraction=null;seekRequest=null;audio.pause();audio.currentTime=0;started=false;showPanel(false);setStatus("点击「开始」后播放音乐。");refresh();},
    debug(){return {index:current,track:songs[current].title,started,paused:audio.paused,volume:audio.volume,sourceLoaded:Boolean(audio.src),currentTime:audio.currentTime,duration:mediaDuration(),seekPending:seekRequest?.target??null,queuedFraction}}
  };
  refresh();
