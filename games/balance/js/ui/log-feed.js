// v1.4.5.2 - small, non-card "kill feed" for the latest five survival records.
// Only changes to the underlying log activate the transient peek; ordinary renders do not.
const feed=document.getElementById('logTicker');
const list=document.getElementById('logTickerList');
let initialized=false;
let lastSignature='';
let retractTimer=null;

function buildRow(entry,index){
  const row=document.createElement('span');
  row.className='log-feed-row'+(index===0?' newest':'');
  const context=document.createElement('span');
  context.className='log-feed-context';
  context.textContent=`第 ${entry.day ?? '—'} 天`;
  const message=document.createElement('span');
  message.className='log-feed-message';
  message.textContent=String(entry.text ?? '');
  message.title=String(entry.text ?? '');
  row.append(context,message);
  return row;
}

export function updateLogFeed(logs){
  if(!feed||!list)return;
  const newest=Array.isArray(logs)?logs.slice(0,5):[];
  const signature=newest.map(item=>`${item.day}|${item.time}|${item.text}`).join('\u241e');
  if(initialized&&signature===lastSignature)return;
  const shouldPeek=initialized&&signature!==lastSignature&&newest.length>0;
  initialized=true;
  lastSignature=signature;
  if(typeof list.replaceChildren === 'function') list.replaceChildren(...newest.map(buildRow));
  else { list.innerHTML=''; list.append(...newest.map(buildRow)); }
  if(!newest.length){
    const empty=document.createElement('span');
    empty.className='log-feed-empty';
    empty.textContent='暂无生存记录';
    list.append(empty);
  }
  if(retractTimer!==null){clearTimeout(retractTimer);retractTimer=null;}
  if(shouldPeek){
    feed.classList.add('is-live');
    retractTimer=setTimeout(()=>{
      feed.classList.remove('is-live');
      retractTimer=null;
    },5500);
  }
}
