import {syncStockMarket} from './stock-market.js';
import {state,save} from './state.js';
import {isSecondStage} from './stage.js';
import {getDifficulty} from './settings.js';
import {money,clamp,weekOf,pct,realValue} from './utils.js';
import {toast} from '../ui/notifications.js';
import {sound} from './sfx.js';
import {log,changeCash,normalize} from './common.js';
import {updateFoodFreshness} from './inventory.js';
import {currentHouse,housePayment,emergencyHousingFallback} from './housing.js';
import {bonusFor} from './secondhand.js';
import {recordPerformanceDay,reviewPerformance} from './performance.js';
import {maybeEvent,rentEvent} from './events.js';
import {resolveApplications} from './employment.js';
import {checkGoal,checkFail} from './session.js';
import {render} from '../ui/view.js';

export function canSpendTime(hours){
    return !state.ended && !state.rentPending && Number.isFinite(hours) &&
      hours>0 && state.hour+hours<=23;
  }

  export function advance(hours, opts={}){
    if(!canSpendTime(hours)){
      toast(state.rentPending?"请先处理到期房租。":"时间不足以完成这项行动，请先睡觉。","bad");
      return false;
    }
    state.hour+=hours;
    state.energy-=(opts.energy ?? Math.round(hours*2));
    if(!isSecondStage())state.hunger-=(opts.hunger ?? Math.round(hours*2.4));
    state.stress+=(opts.stress ?? 0);

    if(!isSecondStage() && state.hunger<20){
      state.stress+=2;
      if(state.hunger<8)state.health-=2;
    }
    if(state.energy<15)state.stress+=2;
    normalize();
    maybeEvent();checkFail();render();save();
    return true;
  }

  export function canSleep(){
    return !state.ended && !state.rentPending && (state.hour>=18 || state.energy<=18);
  }

  export function endDay(fromSleep=true){
    if(!canSleep()){
      toast("现在还太早，除非已经精疲力竭，否则请等到 18:00 后入睡。","bad");
      return false;
    }
    const phaseTwo=isSecondStage();
    if(phaseTwo)recordPerformanceDay();
    const homeBonus=phaseTwo?{...currentHouse().sleep,energy:currentHouse().sleep.energy+bonusFor('sleepEnergy'),health:currentHouse().sleep.health+bonusFor('sleepHealth'),stress:currentHouse().sleep.stress+bonusFor('sleepStress')}:{health:0,energy:0,stress:0};
    const sleepQuality=phaseTwo ? (state.stress>75?58:76) : (state.hunger<20?52:state.stress>75?58:76);
    state.energy=clamp(state.energy+sleepQuality+homeBonus.energy);
    if(!phaseTwo)state.hunger=clamp(state.hunger-13);
    state.stress=clamp(state.stress-(phaseTwo?10:state.hunger<20?3:10)-homeBonus.stress);
    if(phaseTwo || state.hunger>45)state.health+=1+homeBonus.health;
    else if(state.hunger<10)state.health-=4;

    state.day++;
    state.hour=8;
    state.minute=10+Math.floor(Math.random()*20);
    if((state.day-1)%7===0){
      // 同一次通胀既推高物价，也减少现金的实际购买力；不能再扣掉名义余额。
      const difficulty=getDifficulty(state.difficulty);
      const erosion=difficulty.weeklyMin + Math.random()*(difficulty.weeklyMax-difficulty.weeklyMin);
      state.priceIndex /= (1-erosion);
      state.lastInflationRate=erosion;
      state.inflationHistory.push({week:weekOf(state.day),day:state.day,erosion,priceIndex:state.priceIndex});
      log(`第 ${weekOf(state.day)} 周：购买力缩水 ${pct(erosion)}。超市标价上涨，现金 ${money(state.cash)} 的首周购买力约 ${money(realValue(state.cash))}。`);
      toast(`通胀警报：本周购买力 -${pct(erosion)}`,"bad");
      sound("inflation");
    }else sound("day");
    if(!isSecondStage())updateFoodFreshness();
    // First settle earned wages for the week, then check whether housing bills are affordable.
    if(phaseTwo)reviewPerformance();
    // Housing payment is due before elective events, and emergency fallback must not generate a rent dialog.
    if(phaseTwo && state.day>=state.rentDueDay){
      state.rent=housePayment();
      if(state.housing?.tenure==='owned' && state.cash<state.rent){
        state.unpaidUtilities=(state.unpaidUtilities||0)+state.rent;
        state.rentDueDay+=30;
        state.stress=clamp(state.stress+8);
        log(`房屋维护费 ${money(state.rent)} 无法支付，已记入欠费；你仍保有房屋产权。`);
        toast('房屋维护费不足：转入欠费','bad');
      }else emergencyHousingFallback();
    }
    resolveApplications();
    if(!phaseTwo && state.day%7===0 && state.wageAccrued>0){
      const pay=state.wageAccrued;
      state.wageAccrued=0;
      changeCash(pay);
      log(`工资结算：实际出勤产生的 ${money(pay)} 已到账。`);
    }
    if(state.day>=state.rentDueDay){
      if(phaseTwo)state.rent=housePayment();
      state.rentPending=true;
      rentEvent();
    }
    syncStockMarket(state); // One daily market settlement; independent from gameplay randomness.
    state.listings=[];
    state.gigIds=[];
    state.gigBoardDay=0;
    state.completedGigs=[];
    normalize();checkGoal();checkFail();
    return true;
  }

  export function sleep(){
    if(!canSleep()){
      toast("请在 18:00 后入睡；精力低于 19 时可提前睡。","bad");return;
    }
    log("你关掉了灯。");
    sound("sleep");
    if(!endDay(true))return;
    // 睡觉只负责跨日结算；不在早上 08:00 抽取普通随机事件。
    // 房租、求职回复和此前未处理的通知仍通过各自的机制正常展示。
    checkGoal();checkFail();render();save();
  }

  // 每个游戏日最多一次独立的普通事件抽取，只能在白天实际行动结束后进行。
  // 将抽取限制在这里，而非与睡觉/每日结算绑定，避免起床时高概率连续弹窗。
