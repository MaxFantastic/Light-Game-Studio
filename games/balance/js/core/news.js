import {state,save} from './state.js';
import {NEWS} from '../data/news.js';
import {getDifficulty} from './settings.js';
import {clamp} from './utils.js';
import {log} from './common.js';
import {sound} from './sfx.js';
import {render} from '../ui/view.js';

// Three deterministic-to-the-day items, selected once and persisted.
export function todaysNews(){
  if(state.newsDay!==state.day || !Array.isArray(state.dailyNews) || !state.dailyNews.length){
    const chosen=[];
    for(let i=0;i<3;i++){
      const tone=Math.random()<getDifficulty(state.difficulty).positiveNewsChance?'positive':'negative';
      let candidates=NEWS.filter(n=>n.tone===tone && !chosen.some(c=>c.id===n.id));
      if(!candidates.length)candidates=NEWS.filter(n=>!chosen.some(c=>c.id===n.id));
      if(!candidates.length)break;
      const news=candidates[Math.floor(Math.random()*candidates.length)];
      chosen.push({id:news.id,read:false});
    }
    state.newsDay=state.day;
    state.dailyNews=chosen;
    save();
  }
  return state.dailyNews.map(entry=>({...entry, article:NEWS.find(n=>n.id===entry.id)})).filter(x=>x.article);
}
export function readNews(id){
  if(state.ended || state.rentPending)return false;
  const item=todaysNews().find(n=>n.id===id);
  if(!item || item.read)return false;
  const raw=state.dailyNews.find(n=>n.id===id);
  if(!raw || raw.read)return false;
  raw.read=true; // persistent idempotence; prevent repeat farming
  const change=item.article.tone==='positive'?-4:5;
  state.stress=clamp(state.stress+change);
  log(`你阅读了新闻「${item.article.title}」：压力 ${change>0?'+':''}${change}。`);
  sound(change>0?'error':'notice');
  render();save();return true;
}
