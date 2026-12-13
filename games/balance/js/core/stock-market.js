// Pure, state-parameterized market: never consumes the gameplay Math.random stream.
import {STOCKS,STOCK_IDS,STOCK_RULES,MARKET_NEWS} from '../data/stocks.js';
const clone=value=>JSON.parse(JSON.stringify(value));
const clamp=(n,min,max)=>Math.min(max,Math.max(min,n));
const whole=(n,min,max)=>Number.isSafeInteger(n)&&n>=min&&n<=max;
const fail=()=>{throw new Error('证券存档数据格式错误。');};
function freshSeed(){const a=new Uint32Array(1);globalThis.crypto?.getRandomValues?.(a);return a[0]||((Date.now()^0x6d2b79f5)>>>0)||1;}
function random(m){let x=m.seed;x^=x<<13;x^=x>>>17;x^=x<<5;m.seed=(x>>>0)||1;return m.seed/4294967296;}
export function marketPhase(day){return ['危机余波','需求筑底','温和复苏','增长分化'][Math.floor((day-1)/21)%4];}
export function createStockMarket(day=1,seed=freshSeed()){
 const m={version:1,day,seed:(seed>>>0)||1,revision:0,companies:{},holdings:{},realizedCents:0,feesCents:0,trades:[],bulletins:[]};
 for(const s of STOCKS){m.companies[s.id]={priceCents:s.baseCents,previousCents:s.baseCents,fairCents:s.baseCents,health:1,history:[{day,priceCents:s.baseCents}]};m.holdings[s.id]={shares:0,costCents:0};}
 m.bulletins=[{day,title:'危机中的资本市场',text:'公司仍在经营，市场仍有分歧。报价每日结算，投资可能亏损。',id:'consumer',tone:0}];return m;
}
export function validateStockMarket(m,gameDay){
 if(!m||typeof m!=='object'||Array.isArray(m)||m.version!==1||!whole(m.day,1,10000000)||m.day>gameDay||!whole(m.seed,1,4294967295)||!whole(m.revision,0,Number.MAX_SAFE_INTEGER))fail();
 if(!m.companies||!m.holdings||Object.keys(m.companies).length!==6||Object.keys(m.holdings).length!==6)fail();
 for(const id of STOCK_IDS){const c=m.companies[id],h=m.holdings[id];if(!c||!h||!whole(c.priceCents,1,STOCK_RULES.maxPriceCents)||!whole(c.previousCents,1,STOCK_RULES.maxPriceCents)||!whole(c.fairCents,1,STOCK_RULES.maxPriceCents)||!Number.isFinite(c.health)||c.health<.4||c.health>1.8||!whole(h.shares,0,STOCK_RULES.maxShares)||!whole(h.costCents,0,100000000000000)||(h.shares===0&&h.costCents!==0))fail();
  if(!Array.isArray(c.history)||!c.history.length||c.history.length>STOCK_RULES.historyDays)fail();let last=0;
  for(const row of c.history){if(!row||!whole(row.day,last+1,m.day)||!whole(row.priceCents,1,STOCK_RULES.maxPriceCents))fail();last=row.day;}
  if(last!==m.day||c.history.at(-1).priceCents!==c.priceCents)fail();
 }
 if(!Number.isSafeInteger(m.realizedCents)||Math.abs(m.realizedCents)>100000000000000||!whole(m.feesCents,0,100000000000000)||!Array.isArray(m.trades)||m.trades.length>40||!Array.isArray(m.bulletins)||!m.bulletins.length||m.bulletins.length>12)fail();
 for(const b of m.bulletins)if(!b||!whole(b.day,1,m.day)||!STOCK_IDS.includes(b.id)||![-1,0,1].includes(b.tone)||typeof b.title!=='string'||b.title.length>100||typeof b.text!=='string'||b.text.length>300||/[<>]/.test(b.title+b.text))fail();
 for(const t of m.trades)if(!t||!whole(t.day,1,m.day)||!STOCK_IDS.includes(t.id)||!['buy','sell'].includes(t.side)||!whole(t.shares,1,STOCK_RULES.maxShares)||!whole(t.priceCents,1,STOCK_RULES.maxPriceCents)||!whole(t.feeCents,0,100000000000000))fail();
 return m;
}
export function ensureStockMarket(state){
 if(state.stockMarket==null)state.stockMarket=createStockMarket(state.day);
 else {try{validateStockMarket(state.stockMarket,state.day);}catch{state.stockMarket={...createStockMarket(state.day),recovered:true};}}
 return state.stockMarket;
}
export function syncStockMarket(state){
 const m=ensureStockMarket(state),target=state.day;if(m.day===target)return m;
 // Date jumps from the editor are bounded; ordinary play advances exactly one day.
 if(target-m.day>STOCK_RULES.historyDays){m.day=target-STOCK_RULES.historyDays;for(const c of Object.values(m.companies))c.history=[{day:m.day,priceCents:c.priceCents}];}
 while(m.day<target){m.day++;m.revision++;
  const news=MARKET_NEWS[Math.floor(random(m)*MARKET_NEWS.length)];
  const phase=Math.floor((m.day-1)/21)%4,drift=[-.0012,-.0004,.001,.0001][phase];
  const common=(random(m)-.5)*.014+drift;
  for(const s of STOCKS){const c=m.companies[s.id];const shock=news.id===s.id?news.tone:0;
   c.health=clamp(c.health*.985+.015+(random(m)-.5)*.009+shock*.004,.4,1.8);
   const inflation=Math.min(.28,Math.max(0,Math.log(Math.max(1,state.priceIndex||1))*.035));
   c.fairCents=clamp(Math.round(s.baseCents*c.health*(1+inflation)),1,STOCK_RULES.maxPriceCents);
   const pull=clamp((c.fairCents/c.priceCents-1)*.02,-.006,.006);
   const move=clamp(common*s.beta+(random(m)-.5)*2*s.volatility+pull+shock*.007,-.07,.07);
   c.previousCents=c.priceCents;c.priceCents=clamp(Math.round(c.priceCents*(1+move)),1,STOCK_RULES.maxPriceCents);
   c.history.push({day:m.day,priceCents:c.priceCents});c.history=c.history.slice(-STOCK_RULES.historyDays);
  }
  m.bulletins.unshift({day:m.day,...news});m.bulletins=m.bulletins.slice(0,12);
 }
 return m;
}
export function portfolio(state){
 const m=state.stockMarket;let valueCents=0,costCents=0;
 for(const id of STOCK_IDS){valueCents+=m.companies[id].priceCents*m.holdings[id].shares;costCents+=m.holdings[id].costCents;}
 return {valueCents,costCents,unrealizedCents:valueCents-costCents,realizedCents:m.realizedCents,feesCents:m.feesCents};
}
export function quoteStockTrade(state,id,side,shares){
 const bad=message=>({ok:false,message});
 if(state.progressPhase!=='stage2')return bad('进入第二阶段后开放证券交易。');
 if(state.ended||state.rentPending)return bad('请先处理当前生存状态或到期账单。');
 if(!STOCK_IDS.includes(id)||!['buy','sell'].includes(side)||!whole(shares,1,STOCK_RULES.maxShares))return bad('请输入 1 至 1,000,000 的整数股数。');
 const m=state.stockMarket;try{validateStockMarket(m,state.day);}catch{return bad('行情数据无效，请重新载入。');}
 if(m.day!==state.day)return bad('行情尚未结算，请重新打开证券交易所。');
 const c=m.companies[id],h=m.holdings[id],grossCents=c.priceCents*shares;
 const feeCents=Math.max(STOCK_RULES.minFeeCents,Math.round(grossCents*STOCK_RULES.feeRate));
 const cashCents=Math.round(state.cash*100);
 if(!Number.isSafeInteger(cashCents)||!Number.isSafeInteger(grossCents)||!Number.isSafeInteger(cashCents+grossCents))return bad('金额超出可交易范围。');
 if(side==='buy'&&(cashCents<grossCents+feeCents||h.shares+shares>STOCK_RULES.maxShares))return bad('可用现金不足，或持仓超过上限。');
 if(m.feesCents+feeCents>100000000000000||(side==='buy'&&h.costCents+grossCents+feeCents>100000000000000))return bad('金额超出可交易范围。');
 if(side==='sell'&&(h.shares<shares||grossCents<=feeCents))return bad(h.shares<shares?'持仓不足，不能卖出未持有的股票。':'成交金额不足以支付手续费。');
 return Object.freeze({ok:true,id,side,shares,day:m.day,revision:m.revision,priceCents:c.priceCents,grossCents,feeCents,cashDeltaCents:side==='buy'?-(grossCents+feeCents):grossCents-feeCents});
}
export function executeStockTrade(state,quote,persist){
 const current=quoteStockTrade(state,quote?.id,quote?.side,quote?.shares);
 if(!current.ok)return current;
 for(const key of ['day','revision','priceCents','grossCents','feeCents','cashDeltaCents'])if(quote[key]!==current[key])return {ok:false,message:'报价已变化，请关闭确认框后重新下单。'};
 const m=clone(state.stockMarket),h=m.holdings[quote.id];
 if(quote.side==='buy'){h.shares+=quote.shares;h.costCents+=quote.grossCents+quote.feeCents;}
 else{const removed=quote.shares===h.shares?h.costCents:Math.round(h.costCents*quote.shares/h.shares);h.shares-=quote.shares;h.costCents-=removed;m.realizedCents+=quote.grossCents-quote.feeCents-removed;}
 m.feesCents+=quote.feeCents;m.revision++;
 try{validateStockMarket(m,state.day);}catch{return {ok:false,message:'交易超过证券账户的数值范围，现金和持仓已保留。'};}
 m.trades.unshift({day:quote.day,id:quote.id,side:quote.side,shares:quote.shares,priceCents:quote.priceCents,feeCents:quote.feeCents});m.trades=m.trades.slice(0,40);
 const company=STOCKS.find(x=>x.id===quote.id),cash=(Math.round(state.cash*100)+quote.cashDeltaCents)/100;
 const logs=[{day:state.day,time:String(state.hour).padStart(2,'0')+':'+String(state.minute).padStart(2,'0'),text:'证券交易：'+(quote.side==='buy'?'买入':'卖出')+company.name+' '+quote.shares+' 股，成交价 ¥'+(quote.priceCents/100).toFixed(2)+'，手续费 ¥'+(quote.feeCents/100).toFixed(2)+'。'},...state.logs].slice(0,40);
 let saved=false;try{saved=typeof persist==='function'&&persist({...state,cash,stockMarket:m,logs})===true;}catch{}
 if(!saved)return {ok:false,message:'保存失败，本次交易未生效，现金和持仓已保留。'};
 state.cash=cash;state.stockMarket=m;state.logs=logs;return {ok:true,message:'交易已成交并保存。'};
}
