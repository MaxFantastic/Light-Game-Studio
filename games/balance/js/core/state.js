import {syncStockMarket} from './stock-market.js';
import {JOBS} from '../data/catalog.js';
import {eventQueue} from './events.js';
import {SAVE_KEY} from './settings.js';

export const defaultState = () => ({
    day:1,
    difficulty:"normal",
    difficultyChosen:false,
    hour:8,
    minute:17,
    cash:4860,
    priceIndex:1,
    stockMarket:null,
    lastInflationRate:0,
    inflationHistory:[],
    health:82,
    energy:74,
    hunger:68,
    stress:35,
    nextBatchId:3,
    inventory:[
      {uid:1,foodId:"noodle",qty:2,boughtDay:1,expiresDay:61},
      {uid:2,foodId:"bread",qty:1,boughtDay:1,expiresDay:2}
    ],
    rent:1800,
    housing:{id:"old_room",tenure:"rent",costPaid:0},
    housingGraceUsed:false,
    insurance:{active:{},claimCounts:{},history:[]},
    ownedGoods:[], usedPurchasePrices:{},
    medicineUsageDay:0,
    performance:null,
    rentDueDay:12,
    rentPaidCount:0,
    rentDeferrals:0,
    rentPending:false,
    unpaidUtilities:0,
    oldItemsSold:false,
    hasLaptop:false,
    hasThickBlanket:false,
    pendingChoice:null,
    employed:false,
    job:null,
    pendingApps:[],
    listings:[],
    currentGig:null,
    currentTab:"home",
    mainTab:"home",
    sectionTabs:{home:"home",city:"city",social:"phone",shop:"market",journal:"tasks"},
    supplies:[],
    nextSupplyId:1,
    beverageUsage:{day:1,coffee:0,wine:0},
    ended:false,
    sound:true,
    lastEventDay:0,
    ambientCheckedDay:0,
    networkFavor:0,
    jobBonus:0,
    referralAttempts:0,
    wageAccrued:0,
    totalShifts:0,
    lastShiftDay:0,
    lastLeaveDay:0,
    gigBoardDay:0,
    gigIds:[],
    completedGigs:[],
    totalGigs:0,
    eventHistory:{},
    stageClear:false,
    saveSchemaVersion:1440,
    progressPhase:"survival", // survival -> survival_complete -> transition -> transition_complete -> stage2
    claimedTasks:{}, // persisted, keyed by task id
    newsDay:0,
    dailyNews:[],
    logs:[
      {day:1,time:"08:17",text:"公司宣布裁员。你的劳动合同从今天起终止。"},
      {day:1,time:"08:18",text:"最后一笔工资到账。可用现金：¥4,860。"}
    ]
  });

  export const HAS_V123_SAVE = (()=>{try{return Boolean(localStorage.getItem(SAVE_KEY))}catch(e){return false}})();
  export let state = load() || defaultState();
  // v1.2.3 使用独立存档；不覆盖 v1.2.2 的存档。
  if(!Array.isArray(state.inventory)){
    const existing = Math.max(0, Math.floor(Number(state.food)||0));
    state.inventory = existing ? [{uid:1,foodId:"noodle",qty:existing,boughtDay:state.day,expiresDay:state.day+60}] : [];
    state.nextBatchId = 2;
    delete state.food;
  }
  if(!Number.isFinite(state.nextBatchId)){
    state.nextBatchId=Math.max(0,...state.inventory.map(i=>Number(i.uid)||0))+1;
  }
  if(!["home","phone","city","market","housing","insurance","secondhand","stocks","work","inventory","news","tasks","history"].includes(state.currentTab)) state.currentTab="home";
  // Existing saves predate difficulty selection: do not silently rebalance them.
  if(!Object.hasOwn(state,"difficulty")){state.difficulty="legacy";state.difficultyChosen=true;}
  if(!["rookie","normal","elite","legacy"].includes(state.difficulty))state.difficulty="legacy";
  if(typeof state.difficultyChosen!=="boolean")state.difficultyChosen=true;
  // v1.4.0 migration: retain old page while projecting it into the new 4-tab navigation.
  const parents={home:'home',inventory:'home',city:'city',work:'city',stocks:'city',phone:'social',news:'social',tasks:'journal',history:'journal',market:'shop',housing:'shop',insurance:'shop',secondhand:'shop'};
  state.mainTab=parents[state.currentTab]||'home';
  if(!state.sectionTabs || typeof state.sectionTabs!=='object')state.sectionTabs={};
  for(const [main,tab] of Object.entries({home:'home',city:'city',social:'phone',shop:'market',journal:'tasks'})){
    if(parents[state.sectionTabs[main]]!==main)state.sectionTabs[main]=tab;
  }
  state.sectionTabs[state.mainTab]=state.currentTab;
  if(!Array.isArray(state.supplies))state.supplies=[];
  if(!state.beverageUsage || typeof state.beverageUsage!=='object')state.beverageUsage={day:state.day,coffee:0,wine:0};
  if(!Number.isFinite(state.nextSupplyId))state.nextSupplyId=Math.max(0,...state.supplies.map(s=>Number(s.uid)||0))+1;
  // v1.3.0 save migration: old automatic stageClear does not bypass reward collection.
  if(!Number.isInteger(state.saveSchemaVersion)){
    const oldPhase=state.progressPhase;
    state.progressPhase=({transition:'survival_complete',preparation:'transition',ready:'stage2'})[oldPhase]||oldPhase;
    state.saveSchemaVersion=141;
  }
  // v1.4.1 migration: old `transition` was only the chapter-I congratulations overlay.
  // Old `preparation` held the second set of goals; old `ready` meant all were claimed.
  if(!["survival","survival_complete","transition","transition_complete","stage2"].includes(state.progressPhase))state.progressPhase="survival";
  if(state.endingKind==='success' && state.progressPhase==='survival'){
    state.ended=false;state.endingKind=null;state.stageClear=false;
  }
  if(!state.claimedTasks || typeof state.claimedTasks!=="object" || Array.isArray(state.claimedTasks))state.claimedTasks={};
  if(!Number.isFinite(state.newsDay))state.newsDay=0;
  if(!Array.isArray(state.dailyNews))state.dailyNews=[];
  if(!Number.isFinite(state.priceIndex)||state.priceIndex<1)state.priceIndex=1;
  if(!Number.isFinite(state.lastInflationRate))state.lastInflationRate=0;
  state.inflationHistory ||= [];
  state.eventHistory ||= {};
  state.completedGigs ||= [];
  state.gigIds ||= [];
  if(!Number.isFinite(state.ambientCheckedDay))state.ambientCheckedDay=0;
  state.referralAttempts ||= 0;
  state.wageAccrued ||= 0;
  state.lastShiftDay ||= 0;
  state.lastLeaveDay ||= 0;
  state.rentDeferrals ||= 0;
  state.unpaidUtilities ||= 0;
  state.rentPending = Boolean(state.rentPending || state.day>=state.rentDueDay);
  if(!state.housing || !state.housing.id || !['owned','rent'].includes(state.housing.tenure)){
    state.housing={id:'old_room',tenure:'rent',costPaid:0};
  }
  // Guard older and developer-edited saves against unsupported housing and corrupted numbers.
  if(!['old_room','studio','transit','garden','skyline'].includes(state.housing.id)){
    state.housing={id:'old_room',tenure:'rent',costPaid:0};
  }
  if(state.housing.id==='old_room' && state.housing.tenure==='owned'){
    state.housing={id:'old_room',tenure:'rent',costPaid:0};
  }
  state.housing.costPaid=Number.isFinite(Number(state.housing.costPaid))?Math.max(0,Number(state.housing.costPaid)):0;
  if(!Number.isFinite(state.rentDueDay))state.rentDueDay=state.day+30;
  state.housingGraceUsed=Boolean(state.housingGraceUsed);
  if(state.progressPhase==='stage2' && (!state.performance||!Number.isFinite(state.performance.nextReviewDay))){
    state.performance={week:1,nextReviewDay:state.day+7,samples:[],history:[],last:null};
  }
  if(!state.insurance||typeof state.insurance!=='object')state.insurance={active:{},claimCounts:{},history:[]};
  state.insurance.active ||= {};state.insurance.claimCounts ||= {};state.insurance.history ||= [];
  state.insurance.medicalEpisodeActive=Boolean(state.insurance.medicalEpisodeActive);
  if(!Array.isArray(state.ownedGoods))state.ownedGoods=[];
  state.ownedGoods=[...new Set(state.ownedGoods.filter(id=>['vacuum','mattress','coffeemaker','glassware','purifier','lamp','books'].includes(id)))];
  state.usedPurchasePrices ||= {};
  if(!Number.isFinite(state.medicineUsageDay))state.medicineUsageDay=0;
  state.saveSchemaVersion=1440;
  state.oldItemsSold ||= false;
  state.hasLaptop ||= false;
  state.hasThickBlanket ||= false;
  state.pendingChoice ||= null;
  state.totalShifts ||= 0;
  state.totalGigs ||= 0;
  if(state.employed && state.job){ state.job=JOBS.find(j=>j.id===state.job.id) || state.job; }
  state.listings=(state.listings||[]).map(j=>JOBS.find(x=>x.id===j.id)).filter(Boolean);
  if(!Number.isFinite(state.gigBoardDay))state.gigBoardDay=0;

  syncStockMarket(state);

  // Storage status is runtime-only: do not add it to the save schema.
  let lastSaveResult=null;
  const saveListeners=new Set();
  export const getLastSaveResult=()=>lastSaveResult;
  export function onSaveResult(listener){
    saveListeners.add(listener);
    return ()=>saveListeners.delete(listener);
  }
  export function createSaveSnapshot(next=state,queue=eventQueue){
    return {...next,savedQueue:queue.map(e=>e.saveRef).filter(Boolean)};
  }
  export function persistState(next,queue=[]){
    let result;
    try {
      const snapshot=createSaveSnapshot(next,queue),savedQueue=snapshot.savedQueue;
      localStorage.setItem(SAVE_KEY,JSON.stringify(snapshot));
      next.savedQueue=savedQueue;
      result={ok:true};
    } catch(error) {
      result={ok:false,error};
    }
    lastSaveResult=result;
    // A feedback failure must never turn a successful storage write into a failure.
    for(const listener of saveListeners){try{listener(result);}catch(_) {}}
    return result.ok;
  }
  export function save(){return persistState(state,eventQueue);}
  export function load(){
    try{
      const raw = localStorage.getItem(SAVE_KEY);
      return raw ? JSON.parse(raw) : null;
    }catch(e){return null}
  }

// 重新开始时重设状态；模块中的 state 是实时绑定。
export function setState(next){ state=next; }
