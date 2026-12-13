import {renderStockExchange,marketBulletinHTML} from './stock-exchange.js';
import {state,save} from '../core/state.js';
import {JOBS,FOOD} from '../data/catalog.js';
import {BEVERAGES} from '../data/beverages.js';
import {HOUSES} from '../data/housing.js';
import {POLICIES} from '../data/insurance.js';
import {premiumFor,activePolicy,buyPolicy,ensureInsurance} from '../core/insurance.js';
import {USED_GOODS} from '../data/secondhand.js';
import {ensureUsedGoods,hasUsedGood,buyUsedGood,sellUsedGood,goodsCost,bonusFor} from '../core/secondhand.js';
import {currentHouse,houseCost} from '../core/housing.js';
import {openHousingConfirmation} from './housing-confirm.js';
import {performanceScore,performanceThreshold,ensurePerformance} from '../core/performance.js';
import {buyBeverage,useBeverage,useMedicine,supplyCount,canUseBeverage,beveragesUsed,dailyLimit} from '../core/shopping.js';
import {isSecondStage,stageLabel} from '../core/stage.js';
import {getDifficulty} from '../core/settings.js';
import {money,clamp,earn,priceFor,realValue,weekOf,pct,signed,nowStr} from '../core/utils.js';
import {refs} from './dom.js';
import {toast} from './notifications.js';
import {applyTheme} from './theme.js';
import {sound} from '../core/sfx.js';
import {normalize,log} from '../core/common.js';
import {countFood,countSpoiled,countExpiring,getFood,isExpired,freshDescription,selectedBatchUid,setSelectedBatchUid,eatFood,discardFood} from '../core/inventory.js';
import {canSpendTime,advance,canSleep,sleep} from '../core/time.js';
import {rest,tidy,restOptions,tidyOptions,walk} from '../core/actions.js';
import {generateListings,apply,canStartJobAction,getGigBoard,doGig,buyFood,workShift,takeLeave} from '../core/employment.js';
import {resetGame} from '../core/session.js';
import {tasksForPhase,taskProgress,isTaskMet,isTaskClaimed,claimTask,currentTaskPhase,reconcileStageProgress} from '../core/objectives.js';
import {todaysNews,readNews} from '../core/news.js';
import {enterPreparation} from '../core/objectives.js';
import {el} from './dom.js';
import {updateLogFeed} from './log-feed.js';
import {difficultyText,payScheduleText} from './rule-text.js';
import {runAction,animateNavigation} from './presentation148.js';

export function goalPercent(){
  const p=taskProgress();
  return p.total?100*p.claimed/p.total:0;
}

  export function barColor(value,inverse=false){
    if(inverse){
      if(value>75)return "var(--danger)";
      if(value>50)return "var(--warn)";
      return "#929aa4";
    }
    if(value<25)return "var(--danger)";
    if(value<50)return "var(--warn)";
    return "#929aa4";
  }

  export function renderSide(){
    const phaseTwo=isSecondStage();
    document.body.classList.toggle('phase-two',phaseTwo);
    document.body.classList.toggle('phase-one',!phaseTwo);
    refs.gameSubtitle.textContent=stageLabel()+' · '+getDifficulty(state.difficulty).name+' · v1.4.9';
    refs.cash.textContent=money(state.cash);
    if(phaseTwo){ensurePerformance();}
    const perfInfo=el('perfStatus');
    if(perfInfo){
      perfInfo.hidden=!phaseTwo;
      if(phaseTwo){
        const score=performanceScore(),required=performanceThreshold();
        perfInfo.innerHTML=`绩效预估 <strong class="${score<required?'negative':''}">${score.toFixed(1)}</strong> / 门槛 ${required} · ${Math.max(0,state.performance.nextReviewDay-state.day)} 天后考核`;
      }
    }
    refs.housingInfo.textContent=isSecondStage()?`${currentHouse().name}${state.housing?.tenure==='owned'?' · 自有':' · 租住'}`:'老旧单间';
    refs.rentInfo.textContent=money(state.rent);

    refs.realCash.textContent=`首周等值购买力：${money(realValue(state.cash))}`;
    refs.economyWeek.textContent=`第 ${weekOf(state.day)} 周`;
    refs.erosionInfo.textContent=state.lastInflationRate?`−${pct(state.lastInflationRate)}`:"尚未发生";
    refs.erosionInfo.classList.toggle("negative",state.lastInflationRate>0);
    refs.priceIndexInfo.textContent=`${(state.priceIndex*100).toFixed(1)} / 100`;
    refs.healthVal.textContent=Math.round(state.health);
    refs.energyVal.textContent=Math.round(state.energy);
    refs.hungerVal.textContent=Math.round(state.hunger);
    refs.stressVal.textContent=Math.round(state.stress);

    [
      [refs.healthBar,state.health,false],
      [refs.energyBar,state.energy,false],
      [refs.hungerBar,state.hunger,false],
      [refs.stressBar,state.stress,true]
    ].forEach(([node,val,inv])=>{
      node.style.width=clamp(val)+"%";
      node.style.background=barColor(val,inv);
    });

    refs.rentDueInfo.textContent = state.rentDueDay>=state.day
      ? `${state.rentDueDay-state.day} 天`
      : "已逾期";
    refs.jobInfo.textContent=state.employed&&state.job?state.job.name:"失业";
    refs.unpaidInfo.textContent=money(state.wageAccrued||0);
    refs.utilityDebtInfo.textContent=money(state.unpaidUtilities||0);
    refs.utilityDebtInfo.style.color=state.unpaidUtilities?"var(--danger)":"var(--text)";
    refs.foodInfo.textContent=`${countFood()} 份`;
    refs.supplyInfo.textContent=`${supplyCount()} 件`;
    const warnCount=countExpiring(), spoiledCount=countSpoiled();
    refs.expiringInfo.textContent=`${warnCount} / ${spoiledCount} 份`;
    refs.expiringInfo.style.color=spoiledCount?"var(--danger)":warnCount?"var(--warn)":"var(--text)";
    refs.inventoryQuickHint.textContent=phaseTwo?`${supplyCount()} 件生活物资 · 查看 ›`:spoiledCount?`${spoiledCount} 份变质 · 立即查看 ›`:`${countFood()} 份食物 · 查看 ›`;
    refs.goalBar.style.width=goalPercent()+"%";
    const progress=taskProgress();
    refs.missionCount.textContent=`${progress.claimed} / ${progress.total}`;
    refs.missionPhaseName.textContent=stageLabel();
    refs.missionHint.textContent=state.progressPhase==='survival_complete'?'生存已完成，请进入过渡阶段。':state.progressPhase==='transition_complete'?'过渡目标已达成，请开启第二阶段。':state.progressPhase==='stage2'?'上班族生活：目标状态实时监测。':'达成任务条件后可以领取奖励。';
    const unclaimed=tasksForPhase().filter(t=>isTaskMet(t.id)&&!isTaskClaimed(t.id)).length;
    refs.tasksUnclaimed.textContent=unclaimed?`任务 ${unclaimed} 项可领奖`:'';
    const todayNews=state.newsDay===state.day?state.dailyNews:[];
    const unread=todayNews.filter(n=>!n.read).length;
    refs.newsUnread.textContent=unread?`新闻 ${unread} 条未读`:'';
  }

  export function renderLog(){
    const entries=state.logs.map(l=>`
      <div class="log-entry">
        <div class="meta">第 ${l.day} 天 · ${l.time}</div>
        <div class="text">${l.text}</div>
      </div>`).join("");
    refs.log.innerHTML=entries;
    updateLogFeed(state.logs || []);
  }

  export function timeHint(){
    if(state.hour<6)return "深夜";
    if(state.hour<8)return "清晨";
    if(state.hour<12)return "上午";
    if(state.hour<18)return "下午";
    if(state.hour<20)return "黄昏";
    return "夜晚";
  }

  export function actionBtn(title,desc,fn,cost="",disabled=false,effect=null){
    const b=document.createElement("button");
    b.className="action";
    b.disabled=disabled;
    b.innerHTML=`<strong>${title}</strong><small>${desc}</small>${cost?`<span class="cost">${cost}</span>`:""}`;
    b.onclick=()=>{sound("click");if(effect)runAction(effect,fn);else fn();};
    return b;
  }

  export function renderHome(){
    refs.locationTitle.textContent=isSecondStage()?currentHouse().name:'出租屋';
    refs.scene.innerHTML=`
      <p>${state.day===1?"房间里仍然留着上班时的东西。工牌、半包咖啡，还有一张你本来准备周末再看的信用卡账单。":"窗帘没有完全拉开。楼下偶尔传来公交车的刹车声。"}</p>
      ${isSecondStage()?`<p class="muted">房租还有 <strong>${Math.max(0,state.rentDueDay-state.day)}</strong> 天到期。温饱已不再占据你的日程；现在要管理的是健康、精力与压力。</p><p class="quote">你开始有能力把生活从「活下去」变成「活得更好」。</p>`:`<p class="muted">房租将在 <strong>${Math.max(0,state.rentDueDay-state.day)}</strong> 天后到期。仓库里有 <strong>${countFood()}</strong> 份食物${countSpoiled()?`，其中 <strong style="color:var(--danger)">${countSpoiled()} 份已经变质</strong>`:""}。</p>${state.hunger<25?'<p class="quote">你已经很饿了。注意力开始下降。</p>':""}`}
      ${state.stress>70?'<p class="quote">你很难把注意力放在一件事上。</p>':""}`;
    refs.actions.innerHTML="";
    const restCfg=restOptions(),tidyCfg=tidyOptions();
    refs.actions.append(
      actionBtn("查看仓库",isSecondStage()?"管理咖啡、酒、药品以及二手家具。":"挑选食物，查看营养属性和保质期。",()=>switchTab("inventory"),"",!isSecondStage()&&countFood()===0),
      actionBtn(`休息${restCfg.hours}小时`,`精力 +${restCfg.energy} · 压力 ${signed(restCfg.stress)}`,rest,`${restCfg.hours}h`,!canSpendTime(restCfg.hours),'rest'),
      actionBtn("睡觉","在晚上睡觉，或精疲力竭时提前睡。",sleep,"到明天",!canSleep(),'sleep'),
      actionBtn("整理房间",`精力 +${tidyCfg.energy} · 压力 ${signed(tidyCfg.stress)}`,tidy,`${tidyCfg.hours}h`,!canSpendTime(tidyCfg.hours),'tidy')
    );
  }

  export function impactStrip(j,includeMoney=true){
    const fmt=(value,kind="")=>`<span class="impact ${kind}">${value}</span>`;
    return `<div class="impact-strip">
      ${includeMoney?fmt(`收入 ${Array.isArray(j.pay)?money(earn(j.pay[0]))+"–"+money(earn(j.pay[1])):money(earn(j.pay))}`,'money'):''}
      ${fmt(`时间 ${j.hours}h`)}
      ${fmt(`精力 -${j.energy}`,'negative')}
      ${fmt(`健康 ${signed(j.health)}`,j.health<0?'negative':j.health>0?'positive':'')}
      ${!isSecondStage()?fmt(`饱腹 -${j.hunger}`,'negative'):''}
      ${fmt(`压力 ${signed(j.stress)}`,j.stress>0?'negative':j.stress<0?'positive':'')}
    </div>`;
  }

  export function renderPhone(){
    refs.locationTitle.textContent="招聘与消息";
    const pending=state.pendingApps.length;
    refs.scene.innerHTML=`
      <p>招聘软件里滚动着最新岗位。经济危机使普通岗位的竞争变得异常激烈。</p>
      <p class="muted">待回复申请：${pending}；${difficultyText().recruitment}。每份申请消耗 1 小时与 6 精力，通常 1～2 天反馈。每天可投递最多四份申请。</p>
      <p class="quote">${[
        "财经快讯：失业人数继续上升，企业正在缩减招聘。",
        "招聘平台：客服、物流、零售行业仍有少量空缺。",
        "就业中心：请警惕收取高额培训费的招聘骗局。",
        "本地新闻：金融机构正在收紧信贷。"
      ][(state.day-1)%4]}</p>`;
    refs.actions.innerHTML="";
    refs.actions.append(
      actionBtn("查看今日六个岗位",state.listingDay===state.day?"今日岗位已刷新，列表保留到明天。":"一次刷新生成六个正式工作机会。",generateListings,"1h",state.listingDay!==state.day && !canStartJobAction(1,5)),
      actionBtn("查看账户",`可用现金 ${money(state.cash)} · 待结工资 ${money(state.wageAccrued||0)}`,()=>toast(`现金 ${money(state.cash)} / 待结工资 ${money(state.wageAccrued||0)}`),"即时")
    );
    if(state.listings.length){
      const wrap=document.createElement("div");
      wrap.style.gridColumn="1 / -1";wrap.className="panel-list";
      state.listings.forEach(job=>{
        const item=document.createElement("div");item.className="list-item";
        const applied=state.pendingApps.some(a=>a.jobId===job.id);
        const limit=state.listingAppliedDay===state.day && state.appliedToday>=4;
        item.innerHTML=`
          <div class="head"><div><h3>${job.name}</h3><div class="desc">${job.desc}</div></div><div class="price">${money(earn(job.pay))} / 班</div></div>
          ${impactStrip(job,false)}
          <div class="career-meta">${job.category} · 基础录用率 ${Math.round(job.chance*getDifficulty(state.difficulty).jobFactor*100)}%（压力与求职能力继续影响）</div>
          <div class="row-actions"><button class="small-action" ${applied||limit||!canStartJobAction(1,6)?"disabled":""}>${applied?"等待回复":limit?"今日投递已满":"申请 · 1h / 精力 -6"}</button></div>`;
        item.querySelector("button").onclick=()=>apply(job);
        wrap.append(item);
      });
      refs.actions.appendChild(wrap);
    }
  }

  export function renderCity(){
    refs.locationTitle.textContent="临时工市场";
    const board=getGigBoard();
    refs.scene.innerHTML=`
      <p>街角的日结工作公告板上，雇主留下了今日零散的任务。</p>
      <p class="muted">每天提供四种临时工作；${difficultyText().income}，每天最多接两单。完成后立即领钱，身体损耗照常发生。</p>`;
    refs.actions.innerHTML="";
    const walkBtn=actionBtn("在街区散步","不赚钱，但可以放松心情。",walk,"1h",!canSpendTime(1),'walk');
    refs.actions.append(walkBtn);
    const wrap=document.createElement("div");wrap.style.gridColumn="1 / -1";wrap.className="panel-list";
    board.forEach(g=>{
      const finished=state.completedGigs.includes(g.id);
      const unavailable=!canStartJobAction(g.hours,g.energy) || state.completedGigs.length>=2;
      const item=document.createElement("div");item.className="list-item";
      item.innerHTML=`<div class="head"><div><h3>${g.name}</h3><div class="desc">${g.text}</div></div><div class="price">${money(earn(g.pay[0]))}–${money(earn(g.pay[1]))}</div></div>
        ${impactStrip(g,false)}<div class="row-actions"><button class="small-action" ${finished||unavailable?"disabled":""}>${finished?"今日已完成":unavailable?"时间或精力不足":"接受 · 日结"}</button></div>`;
      item.querySelector("button").onclick=()=>runAction('work',()=>doGig(g.id));
      wrap.append(item);
    });
    refs.actions.append(wrap);
  }

  export function renderMarket(){
    refs.locationTitle.textContent="生活商店";
    if(isSecondStage()){
      refs.scene.innerHTML=`<div class="board-topline"><span class="board-label">SHOP / DAILY GOODS</span><span class="board-counter">第 ${weekOf(state.day)} 周</span></div>
        <p>过去你只会比较食物的价格。如今货架上出现的是生活的其他选择。</p>
        <p class="muted">咖啡与酒会存入「家 → 仓库」。使用后立即影响健康、精力与压力。所有商品价格仍随通胀上涨。</p>
        <div class="inflation-note">当前综合物价指数：<strong>${(state.priceIndex*100).toFixed(1)}</strong>。消费并不直接带来幸福，长期还要考虑身体的代价。</div>`;
      refs.actions.innerHTML='';
      const list=document.createElement('div');list.className='commerce-grid';list.style.gridColumn='1/-1';
      BEVERAGES.forEach(item=>{
        const node=document.createElement('article');node.className='commerce-item';
        node.innerHTML=`<div class="commerce-icon" aria-hidden="true">${item.icon}</div><div class="commerce-type">${item.category}</div><h3>${item.name}</h3><p>${item.description}</p>
          <div class="commerce-effects"><span>健康 ${signed(item.effect.health)}</span><span>精力 ${signed(item.effect.energy)}</span><span>压力 ${signed(item.effect.stress)}</span></div>
          <div class="commerce-buy"><strong>${money(priceFor(item))}</strong><button class="small-action" type="button" ${state.cash<priceFor(item)?'disabled':''}>购买并入库 ↗</button></div>`;
        node.querySelector('button').onclick=()=>runAction('buy',()=>buyBeverage(item.id));list.append(node);
      });refs.actions.appendChild(list);
      return;
    }
    refs.scene.innerHTML=`
      <p>促销牌比以前更多。很多人停在货架前，比对每一个价格标签。</p>
      <p class="muted">购买后食物进入仓库，并开始计算保质期。下列属性均为 <strong>食用后</strong> 的变化，购买时不会立即生效。</p>
      <div class="inflation-note">第 ${weekOf(state.day)} 周 · 超市价格受通胀影响，目前约为初始价格的 <strong>${pct(state.priceIndex)}</strong>。当前难度每周货币购买力随机下降 ${difficultyText().inflation}，普通工作报酬不会自动跟随物价上涨。</div>`;
    refs.actions.innerHTML="";
    const list=document.createElement("div");
    list.style.gridColumn="1 / -1";
    list.className="panel-list";
    FOOD.forEach(item=>{
      const node=document.createElement("div");
      node.className="list-item";
      node.innerHTML=`
        <div class="head">
          <div><h3>${item.name}</h3><div class="desc">${item.desc}</div></div>
          <div class="price">${money(priceFor(item))}</div>
        </div>
        <div class="food-tags">
          <span class="food-tag plus">饱腹 +${item.hunger}</span>
          <span class="food-tag ${item.health<0?"minus":item.health>0?"plus":""}">健康 ${signed(item.health)}</span>
          <span class="food-tag warn">保质期 ${item.shelfDays===0?"仅当天":item.shelfDays+" 天"}</span>
        </div>
        <div class="row-actions">
          <button class="small-action" ${state.cash<priceFor(item)?"disabled":""}>购买</button>
        </div>`;
      node.querySelector("button").onclick=()=>runAction('buy',()=>buyFood(item));
      list.appendChild(node);
    });
    refs.actions.appendChild(list);
  }

  export function renderHousing(){
    refs.locationTitle.textContent='房地产市场';
    if(!isSecondStage()){
      refs.scene.innerHTML='<p>房地产市场尚未向你开放。</p><p class="muted">正式进入第二阶段 · 上班族后，才可以租赁或购买房屋。</p>';
      refs.actions.innerHTML='';return;
    }
    const active=currentHouse();
    refs.scene.innerHTML=`<div class="board-topline"><span class="board-label">HOUSING / CITY LISTINGS</span><span class="board-counter">${HOUSES.length} 处房源</span></div>
      <p>房地产市场持续发布租赁与出售消息。你同一时间只能拥有一套住房，新房会自动替换旧房。</p>
      <p class="muted">当前：<strong>${active.name}</strong>（${state.housing?.tenure==='owned'?'已购':'租赁'}） · ${state.housing?.tenure==='owned'?'维护费':'租金'} ${money(state.rent)} / 30天 · 下次缴费 ${Math.max(0,state.rentDueDay-state.day)} 天后。</p>
      <p class="muted">租赁提前支付首期 30 天租金；购房支付房款，后续仍需维护费。出售旧自有住房只能回收原购入价 75%，租房提前搬走不退租金。初始价格随通胀上涨。</p>
      ${state.housingGraceUsed?'<div class="inflation-note">你已使用住房应急宽限：在重新付清房租前，不会再次赠送免费一周。</div>':''}`;
    refs.actions.innerHTML='';
    const wrap=document.createElement('div');wrap.className='property-grid';wrap.style.gridColumn='1/-1';
    HOUSES.forEach(h=>{
      const node=document.createElement('article');node.className='property-card'+(active.id===h.id?' current':'');
      const isHere=state.housing?.id===h.id;
      const deposit=state.housing?.tenure==='owned'?Math.round((state.housing.costPaid||0)*.75):0;
      node.innerHTML=`<div class="property-header"><div><span class="property-kicker">${isHere?'CURRENT HOME':'REAL ESTATE'} / ${h.id.toUpperCase()}</span><h3>${h.name}</h3></div><span class="badge ${isHere?'good':''}">${isHere?'当前住所':'可迁入'}</span></div>
        <p>${h.description}</p><div class="property-effects"><span>睡眠精力 +${h.sleep.energy}</span><span>睡眠健康 +${h.sleep.health}</span><span>睡眠额外减压 ${h.sleep.stress}</span><span>休息 ${h.rest.hours}h / 精力 +${h.rest.energy}</span><span>整理 ${h.tidy.hours}h / 压力 ${h.tidy.stress}</span></div>
        <div class="property-cost"><span>租金 <strong>${money(houseCost(h,'rent'))}/30天</strong></span>${h.buy?`<span>售价 <strong>${money(houseCost(h,'buy'))}</strong></span><span>购房后维护费 ${money(houseCost(h,'fee'))}/30天</span>`:''}</div>
        <div class="property-buttons"><button data-mode="rent" class="small-action" ${isHere&&state.housing.tenure==='rent'||state.cash+deposit<houseCost(h,'rent')?'disabled':''}>租赁入住</button>${h.buy?`<button data-mode="owned" class="small-action" ${isHere&&state.housing.tenure==='owned'||state.cash+deposit<houseCost(h,'buy')?'disabled':''}>购买产权</button>`:''}</div>`;
      node.querySelectorAll('[data-mode]').forEach(btn=>btn.onclick=()=>openHousingConfirmation(h.id,btn.dataset.mode));wrap.append(node);
    });refs.actions.append(wrap);
  }

  export function renderInsurance(){
    refs.locationTitle.textContent='保险公司';refs.actions.innerHTML='';
    if(!isSecondStage()){
      refs.scene.innerHTML='<p>保险公司在第二阶段 · 上班族开放。</p>';return;
    }
    ensureInsurance();
    refs.scene.innerHTML=`<div class="board-topline"><span class="board-label">MARKET / INSURANCE</span><span class="board-counter">保障管理</span></div>
    <p>极端情况下的安全网。保单有效期为 30 天，购买次日起生效；每张保单只能理赔一次。</p>
    <p class="muted">理赔后可以重新投保，但同险种下一次保费上涨 20%。价格同时受通胀影响。没有触发理赔时保费不退。</p>`;
    const list=document.createElement('div');list.className='commerce-grid';list.style.gridColumn='1/-1';
    POLICIES.forEach(plan=>{
      const policy=activePolicy(plan.id);
      const status=policy?(policy.claimed?'本期已理赔':'保障中 · 剩余 '+(policy.expiresDay-state.day)+' 天'):'未投保';
      const canBuy=!policy||policy.claimed;
      const item=document.createElement('article');item.className='commerce-item';
      item.innerHTML=`<div class="commerce-type">INSURANCE / ${plan.id.toUpperCase()}</div><h3>${plan.name}</h3>
        <p>${plan.description}</p><div class="commerce-effects"><span>一次理赔 ${money(plan.payout)}</span><span>保期 30 天</span><span>${status}</span></div>
        <div class="commerce-buy"><strong>保费 ${money(premiumFor(plan.id))}</strong><button type="button" class="small-action" ${(!canBuy||state.cash<premiumFor(plan.id))?'disabled':''}>${policy&&!policy.claimed?'已投保':'购买保单'}</button></div>
        <div class="career-meta">累计理赔 ${state.insurance.claimCounts[plan.id]||0} 次 · 生效需等待 1 天</div>`;
      item.querySelector('button').onclick=()=>{if(buyPolicy(plan.id))render();};list.append(item);
    });refs.actions.append(list);
  }

  export function renderSecondhand(){
    refs.locationTitle.textContent='二手交易平台';refs.actions.innerHTML='';
    if(!isSecondStage()){refs.scene.innerHTML='<p>二手交易平台将在第二阶段开放。</p>';return;}
    ensureUsedGoods();
    refs.scene.innerHTML=`<div class="board-topline"><span class="board-label">MARKET / SECOND HAND</span><span class="board-counter">已拥有 ${state.ownedGoods.length} / ${USED_GOODS.length}</span></div>
    <p>旧物也可以改善生活。购买后成为家里的耐用品，增益立即生效；卖出则会失去增益。</p>
    <p class="muted">每种物品同时只能拥有一件。回收价不高于购入价格的 55%，无法通过倒买倒卖无限赚钱。</p>`;
    const list=document.createElement('div');list.className='commerce-grid';list.style.gridColumn='1/-1';
    USED_GOODS.forEach(g=>{
      const owned=hasUsedGood(g.id),item=document.createElement('article');item.className='commerce-item';
      item.innerHTML=`<div class="commerce-icon">${g.icon}</div><div class="commerce-type">${owned?'家中已拥有':'待售旧物'}</div><h3>${g.name}</h3><p>${g.description}</p>
        <div class="commerce-buy"><strong>${owned?'可回收 '+money(Math.round(Math.min(state.usedPurchasePrices?.[g.id]||goodsCost(g.id),goodsCost(g.id))*.55)):money(goodsCost(g.id))}</strong>
        <button class="small-action" ${!owned&&state.cash<goodsCost(g.id)?'disabled':''}>${owned?'出售':'购入'}</button></div>`;
      item.querySelector('button').onclick=()=>{const ok=owned?sellUsedGood(g.id):buyUsedGood(g.id);if(ok)render();};list.append(item);
    });refs.actions.append(list);
  }

  export function renderWork(){
    refs.locationTitle.textContent=state.employed&&state.job?state.job.name:"工位";
    if(!state.employed||!state.job){
      refs.scene.innerHTML=`<p>你目前处于失业状态，仍需要靠临工和有限存款维持生活。</p>
       <p class="muted">${difficultyText().recruitment}；${difficultyText().income}。高薪内推每次尝试独立计算 ${difficultyText().referral} 的录用概率。</p>`;
      refs.actions.innerHTML="";
      refs.actions.append(
        actionBtn("查看临时工市场","寻找当天现金结算的工作。",()=>switchTab("city")),
        actionBtn("浏览招聘职位","投递正式岗位申请。",()=>switchTab("phone"))
      );return;
    }
    const j=state.job;
    const weekend=(state.day-1)%7>=5;
    const worked=state.lastShiftDay===state.day;
    const onLeave=state.lastLeaveDay===state.day;
    refs.scene.innerHTML=`
      <p>你目前担任 <strong>${j.name}</strong>。${j.desc}</p>
      <p class="muted">${weekend?"今天是休息日。":worked?"今天的正式班次已经完成。":onLeave?"今天已请假，不可再出勤。":"工作日可以完成一次正式班次。"}每次出勤累计 ${money(earn(j.pay))}，${payScheduleText()}。</p>
      ${isSecondStage()?`<div class="performance-panel"><strong>本周绩效预估</strong><div class="performance-score">${performanceScore().toFixed(1)} <small>/ 本周门槛 ${performanceThreshold()}</small></div><div class="career-meta">已记录 ${state.performance?.samples?.length||0}/7 天 · 累计均分 ${state.performance?.samples?.length?(state.performance.samples.reduce((a,b)=>a+b,0)/state.performance.samples.length).toFixed(1):'暂无'}。计算方式：健康 30% + 精力 30% +（100 − 压力）40%。每天睡前记录一次，绩效周期结束时按平均表现考核。绩效不足会被解雇；超过门槛可提高工资。</div>${state.performance?.last?`<div class="career-meta">上次考核：${state.performance.last.score} / ${state.performance.last.threshold} · 实发 ${money(state.performance.last.paid)}</div>`:''}</div>`:''}
      <div class="job-detail"><strong>一个完整班次的身体影响</strong>
        ${impactStrip(j,false)}
        <div class="career-meta">待结算工资：${money(state.wageAccrued||0)} · 已出勤 ${state.totalShifts||0} 次${worked?" · 今日已上班":onLeave?" · 今日已请假":""}</div>
      </div>`;
    refs.actions.innerHTML="";
    refs.actions.append(
      actionBtn("完成今天的正式班次",`实际出勤才累计 ${money(earn(j.pay))}；健康 ${signed(j.health)}，精力 -${j.energy}${isSecondStage()?"，":`，饱腹 -${j.hunger}，`}压力 ${signed(j.stress)}。`,workShift,`${j.hours}h`,weekend||worked||onLeave||!canStartJobAction(j.hours,j.energy),'work'),
      actionBtn("请假休息","工作日限一次；请假后当天无法再上正式班次。",takeLeave,"6h",weekend||worked||onLeave||!canSpendTime(6),'rest')
    );
  }

  export function renderInventory(){
    refs.locationTitle.textContent=isSecondStage()?'生活仓库':'食物仓库';
    if(isSecondStage()){renderSupplies();return;}
    const total=countFood(),spoiled=countSpoiled(),soon=countExpiring();
    refs.scene.innerHTML=`
      <p>冰箱和橱柜里的东西不多。但至少你知道每一份食物还能保存多久。</p>
      <p class="inventory-summary">库存 ${total} 份 · 临期 ${soon} 份 · 已变质 ${spoiled} 份<br>食物在<strong>到期日当天仍可正常食用</strong>，从下一天开始变质。不同日期购买的同种食物会分别记录。</p>
      ${spoiled?'<p class="quote">变质食物仍会留在仓库。可以丢弃；如果冒险吃下，会损失大量健康。</p>':""}`;
    refs.actions.innerHTML="";
    if(!total){
      const empty=document.createElement("div");
      empty.className="warehouse-empty";
      empty.textContent="仓库空了。你可以去超市补充食物。";
      refs.actions.appendChild(empty);
      refs.actions.append(actionBtn("前往超市","挑选物资。",()=>switchTab("market")));
      return;
    }
    if(!state.inventory.some(b=>b.uid===selectedBatchUid)) setSelectedBatchUid([...state.inventory].sort((a,b)=>a.expiresDay-b.expiresDay)[0].uid);
    const selected=state.inventory.find(b=>b.uid===selectedBatchUid);
    const selectedFood=getFood(selected.foodId);
    const expired=isExpired(selected);
    const satietyDelta=expired?Math.max(4,Math.floor(selectedFood.hunger*.35)):selectedFood.hunger;
    const healthDelta=expired?Math.min(-10,selectedFood.health-10):selectedFood.health;
    const satietyActual=clamp(state.hunger+satietyDelta)-state.hunger;
    const healthActual=clamp(state.health+healthDelta)-state.health;
    const preview=document.createElement("div");
    preview.className="preview-panel fade";
    preview.innerHTML=`
      <div class="preview-title"><strong>食用效果 · ${selectedFood.name}</strong><span class="badge ${expired?"danger":""}">${expired?"⚠ 已变质":"新鲜"}</span></div>
      <div class="effect-grid">
        <div class="effect-stat"><div class="effect-label">饱腹感 · 当前 → 食用后</div><span class="effect-value">${Math.round(state.hunger)} → ${Math.round(clamp(state.hunger+satietyDelta))}</span><span class="effect-delta">${signed(satietyActual)}</span></div>
        <div class="effect-stat"><div class="effect-label">健康值 · 当前 → 食用后</div><span class="effect-value">${Math.round(state.health)} → ${Math.round(clamp(state.health+healthDelta))}</span><span class="effect-delta ${healthActual<0?"minus":""}">${signed(healthActual)}</span></div>
      </div>
      <div class="inventory-line"><span class="food-tag ${expired?"danger":selected.expiresDay-state.day<=1?"warn":""}">${freshDescription(selected)}</span><span class="food-tag">剩余 ${selected.qty} 份</span></div>`;
    refs.actions.appendChild(preview);
    const wrap=document.createElement("div");
    wrap.style.gridColumn="1 / -1";
    wrap.className="panel-list";
    const batches=[...state.inventory].sort((a,b)=>a.expiresDay-b.expiresDay||a.uid-b.uid);
    batches.forEach(b=>{
      const food=getFood(b.foodId);
      if(!food) return;
      const bad=isExpired(b),left=b.expiresDay-state.day;
      const item=document.createElement("div");
      item.className="list-item food-item"+(b.uid===selectedBatchUid?" selected":"");
      item.innerHTML=`
        <div class="head"><div><h3>${food.name} × ${b.qty}</h3><div class="desc">${food.desc}</div></div><span class="badge ${bad?"danger":left<=1?"warn":""}">${bad?"已变质":left===0?"今日到期":left===1?"即将到期":"未过期"}</span></div>
        <div class="food-tags"><span class="food-tag plus">饱腹 +${food.hunger}</span><span class="food-tag ${food.health<0?"minus":food.health>0?"plus":""}">健康 ${signed(food.health)}</span></div>
        <div class="food-expiry ${bad?"expired":left<=1?"soon":""}">${freshDescription(b)}</div>
        <div class="row-actions"><button class="small-action" data-action="preview">查看效果</button><button class="small-action" data-action="eat">${bad?"冒险食用":"食用 1 份"}</button><button class="small-action" data-action="discard">丢弃 1 份</button></div>`;
      item.querySelector('[data-action="preview"]').onclick=()=>{setSelectedBatchUid(b.uid);renderMain();};
      item.querySelector('[data-action="eat"]').onclick=()=>runAction('eat',()=>eatFood(b.uid));
      item.querySelector('[data-action="discard"]').onclick=()=>discardFood(b.uid);
      wrap.appendChild(item);
    });
    refs.actions.appendChild(wrap);
  }

  export function renderSupplies(){
    const total=supplyCount();
    refs.scene.innerHTML=`<div class="board-topline"><span class="board-label">HOME / STORAGE</span><span class="board-counter">${total} 件生活物资</span></div>
      <p>这里放着咖啡、酒以及保险赔付的药品；耐用旧物在家中自动提供生活增益，可在二手交易平台卖出。</p>
      <p class="muted">旧阶段食物已归档；仓库物资使用上限按游戏日计算。</p>`;
    refs.actions.innerHTML='';
    if(!total){
      const empty=document.createElement('div');empty.className='warehouse-empty';
      empty.textContent=state.ownedGoods?.length?'目前没有消耗品。已拥有的耐用品仍在家中发挥效果。':'仓库里还没有新的生活物资。可以先去购物。';
      refs.actions.append(empty,actionBtn('去购物','购买咖啡或酒。',()=>switchTab('market')));
      return;
    }
    const list=document.createElement('div');list.className='commerce-grid';list.style.gridColumn='1/-1';
    state.supplies.forEach(line=>{
      if(line.id==='medicine'){
        const node=document.createElement('article');node.className='commerce-item';
        node.innerHTML=`<div class="commerce-icon">✚</div><div class="commerce-type">医疗保险理赔物资</div><h3>急救药品</h3>
          <p>健康 +22 · 精力 +8 · 压力 -4。每天最多使用一次。</p>
          <div class="commerce-buy"><strong>库存 ×${line.qty}</strong><button class="small-action" ${state.medicineUsageDay===state.day?'disabled':''}>${state.medicineUsageDay===state.day?'今日已使用':'使用药品'}</button></div>`;
        node.querySelector('button').onclick=()=>useMedicine();list.append(node);return;
      }
      const item=BEVERAGES.find(g=>g.id===line.id);if(!item)return;
      const effects={...item.effect};
      if(item.id==='coffee'){effects.energy+=bonusFor('coffeeEnergy');effects.stress+=bonusFor('coffeeStress');}
      if(item.id==='wine')effects.stress+=bonusFor('wineStress');
      const node=document.createElement('article');node.className='commerce-item';
      node.innerHTML=`<div class="commerce-icon">${item.icon}</div><div class="commerce-type">已购买 · ${line.qty} 件</div><h3>${item.name}</h3>
        <p>${item.description}</p><div class="commerce-effects"><span>健康 ${signed(effects.health)}</span><span>精力 ${signed(effects.energy)}</span><span>压力 ${signed(effects.stress)}</span></div>
        <div class="commerce-buy"><strong>库存 ×${line.qty}</strong><button class="small-action" type="button" ${canUseBeverage(item.id)?'':'disabled'}>${canUseBeverage(item.id)?'使用 1 件 →':'今日已达上限'}</button></div><div class="career-meta">今日使用 ${beveragesUsed(item.id)} / ${dailyLimit(item.id)} 次</div>`;
      node.querySelector('button').onclick=()=>runAction('drink',()=>useBeverage(item.id));
      list.append(node);
    });refs.actions.append(list);
    if(state.ownedGoods?.length){
      const summary=document.createElement('div');summary.className='mission-footnote';summary.style.gridColumn='1/-1';
      summary.textContent='家中耐用品：'+state.ownedGoods.map(id=>USED_GOODS.find(x=>x.id===id)?.name).filter(Boolean).join('、');
      refs.actions.append(summary);
    }
  }

  export function renderNews(){
    refs.locationTitle.textContent='今日新闻';
    const issues=todaysNews();
    const unread=issues.filter(i=>!i.read).length;
    refs.scene.innerHTML=`
      <div class="board-topline"><span class="board-label">CITY DAILY / 第 ${state.day} 天</span><span class="board-counter">未读 ${unread} / ${issues.length}</span></div>
      <p>你打开了新闻客户端。今天有几条推送；标题只露出一角，剩下的内容尚未揭晓。</p>
      <p class="muted">点击阅读才会揭晓内容。好消息可能让人稍稍放松，坏消息可能增加压力。新闻不改变市场、就业和物价。</p>`;
    refs.actions.innerHTML='';
    const list=document.createElement('div');list.className='panel-list';list.style.gridColumn='1/-1';
    issues.forEach((item,idx)=>{
      const article=item.article;
      const node=document.createElement('article');
      node.className='news-item'+(item.read?' read reveal':'');
      node.innerHTML=`<div class="news-meta"><span>城市简报 · ${article.source}</span><span>${item.read?'已读':'未解锁 · '+String(idx+1).padStart(2,'0')}</span></div>
        <div class="news-headline">${item.read?article.title:article.excerpt}</div>
        ${item.read?`<p class="news-body">${article.body}</p><div class="news-result ${article.tone==='positive'?'good':'bad'}">${article.tone==='positive'?'好消息 · 压力 −4':'坏消息 · 压力 +5'}</div>`:
        `<div class="news-peek">…… 点击揭晓这条消息</div><button type="button" class="news-read-btn">阅读新闻 →</button>`}`;
      if(!item.read){node.querySelector('button').onclick=()=>readNews(article.id);}
      list.appendChild(node);
    });
    refs.actions.appendChild(list);
    const note=document.createElement('div');note.className='mission-footnote';note.textContent='每日推送仅生成一次，每条新闻只会影响一次压力。明天会更新今天的三条新闻。';
    refs.actions.appendChild(note);
    const bulletin=document.createElement('div');bulletin.className='stock-news-brief';bulletin.innerHTML=marketBulletinHTML();refs.actions.appendChild(bulletin);
  }

  export function renderTasks(){
    const phase=currentTaskPhase();
    const tasks=tasksForPhase(phase);
    const progress=taskProgress(phase);
    refs.locationTitle.textContent=phase==='survival'?'生存任务':state.progressPhase==='stage2'?'上班族 · 成长记录':'过渡阶段任务';
    refs.scene.innerHTML=`<div class="board-topline"><span class="board-label">${phase==='survival'?'CHAPTER I · SURVIVAL':state.progressPhase==='stage2'?'CHAPTER II · SALARIED LIFE':'TRANSITION · SECURITY'}</span><span class="board-counter">${progress.claimed} / ${progress.total} 已领奖</span></div>
      <p>${phase==='survival'?'每一份稳定，都从一个可以完成的目标开始。领取奖励后，这一步才算真正记录在你的旅程里。':'你已经度过了最艰难的开局。接下来你需要积累资产，并重新照顾好自己的身体和精神。'}</p>
      <p class="muted">${phase==='survival'?'完成全部三项、领取所有奖励并维持达标状态，即可解锁章节过渡动画。':'过渡期需同时保持固定工作、¥20,000 现金以及良好的身心状态；领奖记录不等于当前达标。'}</p>`;
    refs.actions.innerHTML='';
    const list=document.createElement('div');list.className='panel-list';list.style.gridColumn='1/-1';
    tasks.forEach((task,i)=>{
      const claimed=isTaskClaimed(task.id),met=isTaskMet(task.id);
      const rew=task.reward.cash?money(task.reward.cash):`${FOOD.find(f=>f.id===task.reward.food)?.name||'食物'} × ${task.reward.qty||1}`;
      const node=document.createElement('article');node.className='mission-item '+(met?(claimed?'done':'ready'):'');
      node.innerHTML=`<div class="mission-item-header"><span class="mission-check">${met?'✓':claimed?'×':String(i+1).padStart(2,'0')}</span>
          <div><h3>${task.title}</h3><p>${task.description}</p></div></div>
          <div class="mission-reward-row"><span class="mission-reward">任务奖励 · <strong>${rew}</strong></span>
          <button class="mission-claim ${met&&!claimed?'claimable':''}" type="button" ${claimed||!met?'disabled':''}>${claimed?'✓ 已领取':met?'领取奖励':'尚未达成'}</button></div>
          <div class="career-meta ${met?'':'mission-unmet'}">当前状态：${met?'✓ 已达成':'× 未达成'} · 奖励：${claimed?'已领取（不可重复领取）':'尚未领取'}</div>`;
      if(met&&!claimed)node.querySelector('button').onclick=()=>claimTask(task.id);
      list.append(node);
    });
    refs.actions.appendChild(list);
    const note=document.createElement('div');note.className='mission-footnote';
    if(state.progressPhase==='survival_complete'){
      note.textContent='第一阶段已完成。请在祝贺页面进入过渡阶段。';
    }else if(state.progressPhase==='transition_complete'){
      note.textContent='过渡目标全部达成，请在祝贺页面正式进入第二阶段。';
    }else if(state.progressPhase==='stage2'){
      note.textContent='第二阶段正在进行中。职业和身体条件继续实时更新；已领取的奖励不会再次发放。';
    }else{
      note.textContent='奖励只可领取一次。已经领取的任务不会因为存档重载再次发放。';
    }
    refs.actions.appendChild(note);
  }

  export function renderHistory(){
    refs.locationTitle.textContent='生存记录';
    renderLog();
    refs.scene.innerHTML=`<p>城市继续运转，你做过的选择也留在这里。</p><p class="muted">最近 ${state.logs.length} 条记录 · 由新到旧</p><div class="journal-page-log">${refs.log.innerHTML}</div>`;
    refs.actions.innerHTML='';
  }

  export function syncStageOverlay(){
    const intro=el('introOverlay');
    const visible=['survival_complete','transition_complete'].includes(state.progressPhase) && intro?.style.display==='none' && !state.ended;
    const stageTwo=state.progressPhase==='transition_complete';
    const panel=refs.stageOverlay;
    panel.querySelector('.stage-eyebrow').textContent=stageTwo?'TRANSITION · COMPLETED':'CHAPTER I · COMPLETED';
    panel.querySelector('#stageTitle').textContent=stageTwo?'你终于站稳了脚跟。':'你走过了最冷的日子。';
    panel.querySelector('.stage-panel > p').textContent=stageTwo?'你有了储蓄，仍然保有工作，也找回了健康。现在，真正的上班族生活即将开始。':'你保住了住处，重新建立稳定收入，也终于为意外留下一点余地。';
    panel.querySelector('.stage-quote').textContent=stageTwo?'从生存，到稳定。你开始有能力为明天作决定。':'这不是终点。过渡阶段还需要你积累更充足的储蓄。';
    panel.querySelector('#stageContinue').textContent=stageTwo?'正式进入第二阶段 →':'进入过渡阶段 →';
    panel.querySelector('.stage-foot').textContent=stageTwo?'第二阶段 · 上班族':'过渡阶段 · 稳定生活';
    refs.stageOverlay.classList.toggle('show',visible);
    refs.stageOverlay.setAttribute('aria-hidden',visible?'false':'true');
  }

  // Five persistent top tabs; each has its own secondary page memory.
  export const SECTIONS={
    home:[['home','房间'],['inventory','仓库']],
    city:[['city','临时工市场'],['work','工位'],['stocks','证券交易所']],
    social:[['phone','手机'],['news','新闻']],
    shop:[['market','商店'],['housing','房地产市场'],['insurance','保险公司'],['secondhand','二手交易平台']],
    journal:[['tasks','任务'],['history','生存记录']]
  };
  export const MAIN_LABELS={home:'家',city:'城市',social:'社交',shop:'市场',journal:'任务与记录'};
  const TAB_LABELS=Object.fromEntries(Object.values(SECTIONS).flat());
  const PARENT=Object.fromEntries(Object.entries(SECTIONS).flatMap(([parent,subs])=>subs.map(([tab])=>[tab,parent])));

  export function syncNavigation(){
    const main=PARENT[state.currentTab]||'home';
    state.mainTab=main;
    el('primaryNav').querySelectorAll('.primary-tab').forEach(btn=>{
      const active=btn.dataset.main===main;
      btn.classList.toggle('active',active);btn.setAttribute('aria-current',active?'page':'false');
    });
    refs.nav.innerHTML='';
    for(const [tab,label] of SECTIONS[main]){
      const button=document.createElement('button');
      button.type='button';button.className='sub-tab'+(state.currentTab===tab?' active':'');
      button.dataset.tab=tab;button.textContent=label;
      if(tab==='news' && state.newsDay===state.day && state.dailyNews.some(n=>!n.read))button.textContent+=' ·';
      if(tab==='tasks' && tasksForPhase().some(x=>isTaskMet(x.id)&&!isTaskClaimed(x.id)))button.textContent+=' ●';
      button.onclick=()=>switchTab(tab);
      refs.nav.append(button);
    }
    refs.boardBreadcrumb.textContent=`${MAIN_LABELS[main]} / ${TAB_LABELS[state.currentTab]||'房间'}`;
  }

  export function switchMain(main){
    if(!SECTIONS[main])return;
    const tabs=SECTIONS[main].map(x=>x[0]);
    const dest=tabs.includes(state.sectionTabs?.[main])?state.sectionTabs[main]:tabs[0];
    switchTab(dest);
  }

  export function switchTab(tab){
    if(!PARENT[tab])return;
    if(state.rentPending || refs.overlay.classList.contains('show')){
      toast('请先处理当前事件。','bad');return;
    }
    if(state.currentTab!==tab)sound('tab');
    const changing=state.currentTab!==tab,changingMain=PARENT[state.currentTab]!==PARENT[tab];
    state.currentTab=tab;
    state.mainTab=PARENT[tab];
    state.sectionTabs ||= {};
    state.sectionTabs[state.mainTab]=tab;
    renderMain();
    if(changing)animateNavigation(changingMain,`${MAIN_LABELS[PARENT[tab]]} / ${TAB_LABELS[tab]}`);
    save();
  }

  export function renderMain(){
    refs.dayline.textContent=`第 ${state.day} 天 · 经济危机第 ${3+Math.floor(state.day/7)} 周`;
    refs.clock.textContent=nowStr();
    applyTheme();
    refs.scene.style.minHeight=["inventory","market","housing","insurance","secondhand"].includes(state.currentTab)?"145px":"";
    syncNavigation();

    if(state.ended){
      const success=state.endingKind==="success";
      const evicted=state.endingKind==="evicted";
      refs.locationTitle.textContent=success?"阶段结语":"阶段终止";
      refs.scene.innerHTML=success?`
        <div class="ending"><span class="badge good">第一阶段完成</span><h2>你暂时活下来了。</h2>
        <p>房租已经付过。<br>手机里的招聘页面终于不再是每天必须打开的第一件事。<br><br>
        你还没有富裕，也谈不上安全。<br>但第一次，你开始有余力思考下一步。</p></div>`:
        `<div class="ending"><span class="badge danger">生存失败</span><h2>${evicted?"你失去了住所。":"身体先撑不住了。"}</h2>
        <p>${evicted?"房租宽限已经耗尽。你需要重新开始。":"经济危机仍在继续，但你的旅程在这里暂时停止。"}</p></div>`;
      refs.actions.innerHTML="";
      refs.actions.append(success?
        actionBtn("继续生存","从完成阶段目标的这一刻继续游戏。",()=>{state.ended=false;state.endingKind=null;render();save();}):
        actionBtn("重新开始","重新挑战第一阶段。",resetGame));
      return;
    }
    const fns={stocks:()=>renderStockExchange(refs,render),home:renderHome,phone:renderPhone,city:renderCity,market:renderMarket,housing:renderHousing,insurance:renderInsurance,secondhand:renderSecondhand,work:renderWork,inventory:renderInventory,news:renderNews,tasks:renderTasks,history:renderHistory};
    (fns[state.currentTab]||renderHome)();
  }

  export function render(){
    normalize();
    reconcileStageProgress();
    renderSide();
    renderLog();
    renderMain();
    syncNavigation();
    syncStageOverlay();
  }
