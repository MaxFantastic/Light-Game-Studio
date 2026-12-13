import {state,persistState} from '../core/state.js';
import {eventQueue} from '../core/events.js';
import {STOCKS,STOCK_RULES} from '../data/stocks.js';
import {syncStockMarket,marketPhase,portfolio,quoteStockTrade,executeStockTrade} from '../core/stock-market.js';
import {sound} from '../core/sfx.js';
let selected='consumer',pending=null,returnFocus=null,afterTrade=null;
const byId=id=>document.getElementById(id);
const yen=cents=>'¥'+(cents/100).toLocaleString('zh-CN',{minimumFractionDigits:2,maximumFractionDigits:2});
const signedYen=cents=>(cents>0?'+':cents<0?'−':'')+yen(Math.abs(cents));
const tone=n=>n>0?'stock-up':n<0?'stock-down':'stock-flat';
function chart(company,large=false){
 const history=company.history.slice(large?-60:-20),values=history.map(x=>x.priceCents),min=Math.min(...values)*.995,max=Math.max(...values)*1.005;
 const w=large?640:160,h=large?170:40,p=large?12:3;
 const points=values.map((v,i)=>((i/(values.length-1||1))*(w-p*2)+p).toFixed(2)+','+(h-p-(v-min)/(max-min||1)*(h-p*2)).toFixed(2)).join(' ');
 const only=values.length===1?'<circle cx="'+p+'" cy="'+(h/2)+'" r="3" fill="currentColor"/>':'';
 return '<svg class="stock-chart '+(large?'stock-chart-large':'')+'" viewBox="0 0 '+w+' '+h+'" role="img" aria-label="'+(large?'最近六十个':'最近二十个')+'游戏日报价走势"><path d="M0 '+(h/2)+'H'+w+'" stroke="currentColor" opacity=".12"/><polyline points="'+points+'" fill="none" stroke="currentColor" stroke-width="'+(large?'2':'1.8')+'" stroke-linejoin="round"/>'+only+'</svg>';
}
function closeDialog(){const overlay=byId('stockTradeOverlay');overlay?.classList.remove('open');overlay?.setAttribute('aria-hidden','true');pending=null;const target=returnFocus;returnFocus=null;if(target?.isConnected)target.focus();}
function dialog(){
 if(byId('stockTradeOverlay'))return byId('stockTradeOverlay');
 const overlay=document.createElement('div');overlay.id='stockTradeOverlay';overlay.className='stock-trade-overlay';overlay.setAttribute('aria-hidden','true');
 overlay.innerHTML='<section class="stock-trade-panel" role="dialog" aria-modal="true" aria-labelledby="stockTradeTitle"><span class="board-label">BALANCE / TRADE CONFIRMATION</span><h2 id="stockTradeTitle">确认证券交易</h2><div id="stockTradeLedger" class="stock-trade-ledger"></div><p class="stock-rule-note">确认后立即按今日报价成交。手续费计入成本，投资可能亏损。</p><p id="stockTradeStatus" role="status" aria-live="polite"></p><div class="stock-trade-actions"><button type="button" id="stockTradeCancel">取消，保留现金与持仓</button><button type="button" id="stockTradeConfirm">确认成交</button></div></section>';
 document.body.append(overlay);
 byId('stockTradeCancel').onclick=closeDialog;
 overlay.addEventListener('click',e=>{if(e.target===overlay)closeDialog();});
 overlay.addEventListener('keydown',e=>{if(e.key==='Tab'){const first=byId('stockTradeCancel'),last=byId('stockTradeConfirm');if(e.shiftKey&&document.activeElement===first){e.preventDefault();last.focus();}else if(!e.shiftKey&&document.activeElement===last){e.preventDefault();first.focus();}}});
 document.addEventListener('keydown',e=>{if(e.key==='Escape'&&overlay.classList.contains('open')){e.preventDefault();e.stopImmediatePropagation();closeDialog();}},true);
 byId('stockTradeConfirm').onclick=()=>{
  if(!pending)return;const button=byId('stockTradeConfirm');button.disabled=true;
  const result=executeStockTrade(state,pending,next=>persistState(next,eventQueue));
  if(!result.ok){byId('stockTradeStatus').textContent=result.message;button.disabled=false;sound('error');return;}
  const render=afterTrade;closeDialog();render?.();sound('buy');
 };
 return overlay;
}
function openTrade(side,rerender){
 const q=quoteStockTrade(state,selected,side,Number(byId('stockQuantity').value));
 if(!q.ok){byId('stockOrderStatus').textContent=q.message;return;}
 const overlay=dialog(),s=STOCKS.find(s=>s.id===selected);pending=q;afterTrade=rerender;returnFocus=document.activeElement;
 byId('stockTradeTitle').textContent='确认'+(side==='buy'?'买入':'卖出')+'「'+s.name+'」';
 byId('stockTradeLedger').innerHTML='<dl><div><dt>成交数量</dt><dd>'+q.shares.toLocaleString()+' 股</dd></div><div><dt>每股报价</dt><dd>'+yen(q.priceCents)+'</dd></div><div><dt>成交金额</dt><dd>'+yen(q.grossCents)+'</dd></div><div><dt>手续费</dt><dd>'+yen(q.feeCents)+'</dd></div><div><dt>'+(side==='buy'?'合计支付':'实际到账')+'</dt><dd>'+yen(Math.abs(q.cashDeltaCents))+'</dd></div><div><dt>成交后现金</dt><dd>'+yen(Math.round(state.cash*100)+q.cashDeltaCents)+'</dd></div></dl>';
 byId('stockTradeStatus').textContent='';byId('stockTradeConfirm').disabled=false;overlay.classList.add('open');overlay.setAttribute('aria-hidden','false');byId('stockTradeCancel').focus();
}
export function marketBulletinHTML(){const m=syncStockMarket(state),b=m.bulletins[0];return '<div class="stock-bulletin"><span class="board-label">证券快讯 · 第 '+b.day+' 天 · 已发布</span><strong>'+b.title+'</strong><p>'+b.text+'</p><small>快讯发布时已纳入今日行情；阅读不会重新结算股价或改变压力。</small></div>';}
export function renderStockExchange(refs,rerender){
 const m=syncStockMarket(state),p=portfolio(state),unlocked=state.progressPhase==='stage2';
 const s=STOCKS.find(s=>s.id===selected)||STOCKS[0];selected=s.id;const c=m.companies[s.id],h=m.holdings[s.id],change=(c.priceCents/c.previousCents-1)*100;
 refs.locationTitle.textContent='证券交易所';
 refs.scene.innerHTML='<div class="board-topline"><span class="board-label">CITY EXCHANGE / 危机与复苏</span><span class="board-counter">第 '+m.day+' 天 · '+marketPhase(m.day)+'</span></div><p>从工资到资产，每一次选择都需要承担代价。</p><p class="muted">每日固定报价；睡眠跨日后更新。现金交易 · 双向手续费 0.2%，最低 ¥1 · 1 股起买。</p>'+(unlocked?'':'<div class="stock-lock">市场观察已开放。完成过渡阶段、进入第二阶段后可以交易。</div>')+(m.recovered?'<div class="stock-lock">证券数据损坏，已重置行情与持仓；现金未变。可从备份恢复原进度。</div>':'');
 refs.actions.innerHTML='';
 const root=document.createElement('div');root.className='stock-exchange';
 root.innerHTML='<section class="stock-portfolio" aria-label="证券资产概览"><div><span>证券市值</span><strong id="stockMarketValue">'+yen(p.valueCents)+'</strong></div><div><span>持仓浮动盈亏</span><strong id="stockUnrealized" class="'+tone(p.unrealizedCents)+'">'+signedYen(p.unrealizedCents)+'</strong></div><div><span>累计已实现</span><strong id="stockRealized" class="'+tone(p.realizedCents)+'">'+signedYen(p.realizedCents)+'</strong></div><div><span>累计手续费</span><strong>'+yen(p.feesCents)+'</strong></div></section><div class="stock-workspace"><section class="stock-list" aria-label="上市公司">'+STOCKS.map(x=>{const co=m.companies[x.id],dayChange=(co.priceCents/co.previousCents-1)*100;return '<button type="button" class="stock-card '+(selected===x.id?'selected':'')+'" data-stock="'+x.id+'" aria-pressed="'+(selected===x.id)+'"><span class="stock-card-heading"><strong>'+x.name+'</strong><small>'+x.code+' · '+x.sector+'</small></span><span class="stock-card-price">'+yen(co.priceCents)+'<small class="'+tone(dayChange)+'">'+(dayChange>=0?'+':'')+dayChange.toFixed(2)+'%</small></span>'+chart(co)+'<span class="stock-card-position">持仓 '+m.holdings[x.id].shares.toLocaleString()+' 股</span></button>';}).join('')+'</section><section class="stock-detail" aria-label="公司详情与交易"><div class="stock-detail-heading"><div><span class="board-label">'+s.code+' / '+s.sector+'</span><h3>'+s.name+'</h3></div><div><strong>'+yen(c.priceCents)+'</strong><small class="'+tone(change)+'">今日 '+(change>=0?'+':'')+change.toFixed(2)+'%</small></div></div>'+chart(c,true)+'<div class="stock-chart-range"><span>第 '+c.history.slice(-60)[0].day+' 天</span><span>第 '+m.day+' 天 · 收盘报价</span></div><p class="stock-company-copy">'+s.description+'</p><dl class="stock-fundamentals"><div><dt>经营景气</dt><dd>'+(c.health>=1.04?'改善':c.health<.96?'承压':'平稳')+'</dd></div><div><dt>每股经营收益 / 模拟季度</dt><dd>'+yen(Math.max(1,Math.round(c.fairCents/s.pe/4)))+'</dd></div><div><dt>报价 / 模拟年化收益</dt><dd>'+(c.priceCents/(c.fairCents/s.pe)).toFixed(1)+' 倍</dd></div><div><dt>风险特征</dt><dd>'+s.risk+'</dd></div><div><dt>当前持仓</dt><dd id="stockHeldShares">'+h.shares.toLocaleString()+' 股</dd></div><div><dt>每股成本（含买入费）</dt><dd>'+(h.shares?yen(h.costCents/h.shares):'—')+'</dd></div></dl><div class="stock-order"><label for="stockQuantity">交易股数</label><input id="stockQuantity" type="number" min="1" max="1000000" step="1" value="10" inputmode="numeric" '+(unlocked?'':'disabled')+'><div class="stock-order-actions"><button id="stockBuy" type="button" '+(unlocked?'':'disabled')+'>买入</button><button id="stockSell" type="button" '+(unlocked?'':'disabled')+'>卖出</button></div><p id="stockOrderEstimate" class="stock-rule-note"></p><p id="stockOrderStatus" role="status" aria-live="polite"></p></div></section></div>'+marketBulletinHTML()+'<section class="stock-trades"><h3>最近成交</h3>'+(m.trades.length?'<div class="stock-table-scroll"><table><thead><tr><th>日期</th><th>公司</th><th>方向 / 股数</th><th>每股价格</th><th>手续费</th></tr></thead><tbody>'+m.trades.slice(0,10).map(t=>'<tr><td>第 '+t.day+' 天</td><td>'+STOCKS.find(x=>x.id===t.id).name+'</td><td>'+(t.side==='buy'?'买入':'卖出')+' / '+t.shares+'</td><td>'+yen(t.priceCents)+'</td><td>'+yen(t.feeCents)+'</td></tr>').join('')+'</tbody></table></div>':'<p class="muted">还没有成交记录。你可以先观察公司的经营与行情。</p>')+'<p class="stock-rule-note">报价受经营、行业消息与市场波动共同影响，不保证盈利。股票市值属于投资资产，不会自动用于支付房租；卖出后才成为可用现金。请提前预留生活费，账单待处理时无法交易。</p></section>';
 refs.actions.append(root);
 root.querySelectorAll('[data-stock]').forEach(button=>{button.onclick=()=>{selected=button.dataset.stock;renderStockExchange(refs,rerender);};});
 const quantity=byId('stockQuantity');
 const estimate=()=>{const count=Number(quantity.value),valid=Number.isSafeInteger(count)&&count>0&&count<=STOCK_RULES.maxShares;byId('stockOrderEstimate').textContent=valid?'预计成交额 '+yen(c.priceCents*count)+' · 手续费 '+yen(Math.max(100,Math.round(c.priceCents*count*.002))):'请输入有效的整数股数。';byId('stockOrderStatus').textContent='';};
 quantity.addEventListener('input',estimate);estimate();
 byId('stockBuy').onclick=()=>openTrade('buy',rerender);byId('stockSell').onclick=()=>openTrade('sell',rerender);
}
