import assert from 'node:assert/strict';
import fs from 'node:fs';
import {createStockMarket,syncStockMarket,validateStockMarket,quoteStockTrade,executeStockTrade,portfolio} from '../js/core/stock-market.js';
import {STOCKS} from '../js/data/stocks.js';
import {encodeBal,decodeBal} from '../js/core/bal-file.js';
const clone=x=>JSON.parse(JSON.stringify(x));
const fresh=(patch={})=>({day:1,hour:10,minute:15,cash:10000,priceIndex:1,progressPhase:'stage2',rentPending:false,ended:false,logs:[],stockMarket:createStockMarket(1,123456),...patch});
const trade=(s,id,side,n,persist=()=>true)=>executeStockTrade(s,quoteStockTrade(s,id,side,n),persist);
const tests=[];
function check(name,fn){fn();tests.push(name);console.log('STOCK PASS '+name);}
check('six fictional companies and stage/rent/ending gates',()=>{
 assert.equal(STOCKS.length,6);for(const patch of [{progressPhase:'survival'},{progressPhase:'transition'},{progressPhase:'transition_complete'},{rentPending:true},{ended:true}])assert.equal(quoteStockTrade(fresh(patch),'consumer','buy',1).ok,false);
 assert(quoteStockTrade(fresh(),'consumer','buy',1).ok);
});
check('invalid quantities unknown companies and insufficient cash or shares are rejected',()=>{
 for(const n of [0,-1,1.5,1000001,NaN,Infinity,'10'])assert.equal(quoteStockTrade(fresh(),'consumer','buy',n).ok,false);
 const giant=fresh({cash:1e13});giant.stockMarket.companies.consumer.priceCents=100000000;giant.stockMarket.companies.consumer.history[0].priceCents=100000000;const untouched=clone(giant);assert.equal(trade(giant,'consumer','buy',1000000).ok,false);assert.deepEqual(giant,untouched,'an out-of-range trade must not persist invalid holdings');
 assert.equal(quoteStockTrade(fresh(),'missing','buy',1).ok,false);assert.equal(quoteStockTrade(fresh(),'consumer','borrow',1).ok,false);
 assert.equal(quoteStockTrade(fresh({cash:0}),'consumer','buy',1).ok,false);assert.equal(quoteStockTrade(fresh(),'consumer','sell',1).ok,false);
});
check('exact cash and cost accounting, repeat confirmation blocked and same-day round-trip loses fees',()=>{
 const s=fresh(),q=quoteStockTrade(s,'consumer','buy',10);assert.equal(q.grossCents,18400);assert.equal(q.feeCents,100);assert(executeStockTrade(s,q,()=>true).ok);assert.equal(s.cash,9815);assert.deepEqual(s.stockMarket.holdings.consumer,{shares:10,costCents:18500});
 const after=clone(s);assert.equal(executeStockTrade(s,q,()=>true).ok,false);assert.deepEqual(s,after);
 assert(trade(s,'consumer','sell',10).ok);assert.equal(s.cash,9998);assert.equal(portfolio(s).unrealizedCents,0);assert.equal(portfolio(s).realizedCents,-200);assert.equal(portfolio(s).feesCents,200);
});
check('partial sales conserve total wealth and remaining cost including fees',()=>{
 const s=fresh();assert(trade(s,'technology','buy',21).ok);assert(trade(s,'technology','sell',7).ok);const p=portfolio(s);
 assert.equal(Math.round((s.cash-10000)*100)+p.valueCents,p.realizedCents+p.unrealizedCents);assert.equal(s.stockMarket.holdings.technology.shares,14);
 assert(trade(s,'technology','sell',14).ok);assert.equal(s.stockMarket.holdings.technology.costCents,0);
});
check('failed or throwing storage never changes live cash holdings or logs',()=>{
 for(const persist of [()=>false,()=>{throw Error('quota');}]){const s=fresh(),before=clone(s);const r=trade(s,'consumer','buy',10,persist);assert.equal(r.ok,false);assert.match(r.message,/保存失败/);assert.deepEqual(s,before);}
});
check('stale day price revision and insufficient balance invalidate a confirmation',()=>{
 for(const alter of [s=>{s.day++;syncStockMarket(s);},s=>{s.stockMarket.revision++;},s=>{s.cash=0;},s=>{s.stockMarket.companies.consumer.priceCents++;s.stockMarket.companies.consumer.history.at(-1).priceCents++;}]){const s=fresh(),q=quoteStockTrade(s,'consumer','buy',10);alter(s);const before=clone(s);assert.equal(executeStockTrade(s,q,()=>true).ok,false);assert.deepEqual(s,before);}
});
check('daily settlement is idempotent deterministic and consumes no gameplay RNG',()=>{
 const a=fresh(),b=clone(a),old=Math.random;Math.random=()=>{throw Error('gameplay random consumed');};
 try{for(let day=2;day<=90;day++){a.day=day;b.day=day;syncStockMarket(a);syncStockMarket(b);assert.deepEqual(a,b);const before=clone(a);syncStockMarket(a);assert.deepEqual(a,before);}}finally{Math.random=old;}
 assert.equal(a.cash,10000);assert.equal(a.hour,10);assert.equal(a.stockMarket.companies.consumer.history.length,90);
 const restored=clone(a);for(let day=91;day<=95;day++){a.day=day;restored.day=day;syncStockMarket(a);syncStockMarket(restored);}assert.deepEqual(restored,a);
});
check('holdings survive date advancement and bounded editor jumps',()=>{
 const s=fresh();trade(s,'consumer','buy',10);s.day=1000000;syncStockMarket(s);validateStockMarket(s.stockMarket,s.day);assert.equal(s.stockMarket.holdings.consumer.shares,10);assert.equal(s.stockMarket.companies.consumer.history.length,120);assert.equal(s.stockMarket.day,s.day);
});
check('malformed market fields cannot enter a portable save',()=>{
 for(const corrupt of [m=>m.holdings.consumer.shares=-1,m=>m.holdings.consumer.shares=.5,m=>m.companies.consumer.priceCents=Infinity,m=>m.seed=0,m=>m.version=99,m=>m.bulletins[0].title='<script>',m=>m.day=2,m=>m.companies.consumer.history[0].day=0]){const s=fresh();corrupt(s.stockMarket);assert.throws(()=>validateStockMarket(s.stockMarket,s.day),/证券存档/);}
});
// Real progress container with existing game rules initialized by the old smoke suite.
await import('./smoke.mjs');
const {defaultState,setState,state}=await import('../js/core/state.js');
const {todaysNews,readNews}=await import('../js/core/news.js');
const full={...defaultState(),...fresh(),health:82,energy:74,hunger:68,stress:35,difficulty:'normal',difficultyChosen:true};
trade(full,'consumer','buy',10);full.day=2;syncStockMarket(full);
const bytes=await encodeBal(full),decoded=await decodeBal(bytes);assert.deepEqual(decoded.progress.stockMarket,full.stockMarket);assert.equal(decoded.gameVersion,'1.4.9');
const malformed={...full,stockMarket:clone(full.stockMarket)};malformed.stockMarket.holdings.consumer.costCents=-1;await assert.rejects(()=>encodeBal(malformed),/证券存档/);
const legacy={...full};delete legacy.stockMarket;assert((await decodeBal(await encodeBal(legacy))).progress);
tests.push('bal round-trip preserves holdings prices history seed and trade accounting; old missing fields accepted');console.log('STOCK PASS '+tests.at(-1));
setState({...defaultState(),...fresh(),health:82,energy:74,hunger:68,stress:35,difficulty:'normal',difficultyChosen:true});const articles=todaysNews();const marketBefore=clone(state.stockMarket);readNews(articles[0].id);assert.deepEqual(state.stockMarket,marketBefore);tests.push('reading existing life news does not reroll or settle securities');console.log('STOCK PASS '+tests.at(-1));
const scenarios=[];
for(let seed=1;seed<=64;seed++){const s=fresh({stockMarket:createStockMarket(1,seed*7919)}),start=STOCKS.reduce((n,x)=>n+x.baseCents,0);for(let day=2;day<=91;day++){s.day=day;syncStockMarket(s);}const end=STOCKS.reduce((n,x)=>n+s.stockMarket.companies[x.id].priceCents,0);scenarios.push((end/start-1)*100);}
assert(scenarios.some(x=>x<0)&&scenarios.some(x=>x>0),'market must permit losses and gains');
fs.mkdirSync('artifacts/v1.4.9',{recursive:true});fs.writeFileSync('artifacts/v1.4.9/stock-logic-report.json',JSON.stringify({passed:tests.length,failed:0,tests,simulation:{description:'64 deterministic seeds, one share of each company held 90 days, no fees, priceIndex=1; diagnostic only',scenarios:64,minimumReturnPercent:Math.min(...scenarios),maximumReturnPercent:Math.max(...scenarios),meanReturnPercent:scenarios.reduce((a,b)=>a+b,0)/scenarios.length,losingScenarios:scenarios.filter(x=>x<0).length}},null,2));
console.log('STOCK RESULT '+tests.length+'/'+tests.length);
