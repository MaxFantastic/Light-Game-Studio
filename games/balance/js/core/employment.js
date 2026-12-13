import {JOBS,TEMP_GIGS} from '../data/catalog.js';
import {state,save} from './state.js';
import {isSecondStage} from './stage.js';
import {getDifficulty} from './settings.js';
import {money,clamp,pick,earn,priceFor,signed} from './utils.js';
import {canSpendTime,advance} from './time.js';
import {changeCash,log,normalize} from './common.js';
import {toast} from '../ui/notifications.js';
import {sound} from './sfx.js';
import {addFood} from './inventory.js';
import {showEvent,maybeEvent} from './events.js';
import {checkFail} from './session.js';
import {render} from '../ui/view.js';
import {payScheduleText} from '../ui/rule-text.js';

export function buildOffer(job,source="招聘网站"){
    return {
      saveRef:{kind:"offer",jobId:job.id,source},
      kicker:source,
      title:"收到录用意向",
      text:`${job.name} 愿意录用你。日薪 ${money(earn(job.pay))}，每班 ${job.hours} 小时；精力 -${job.energy}、健康 ${signed(job.health)}${isSecondStage()?"":`、饱腹 -${job.hunger}`}、压力 ${signed(job.stress)}。实际出勤才累计工资，${payScheduleText()}。${state.employed?"接受后将替换原有职业，未发工资不会丢失。":""}`,
      choices:[
        {label:`接受：${job.name} · ${money(earn(job.pay))}/班`,effect:s=>{
          s.employed=true;s.job=job;s.stress-=9;
          log(`你接受了${job.name}的录用。`);toast("获得稳定工作","good");
        }},
        {label:"婉拒这份工作",effect:s=>{log(`你拒绝了${job.name}的工作邀请。`);}}
      ]
    };
  }

  export function showJobOffer(job,source="招聘网站"){
    showEvent(buildOffer(job,source));
  }

  export function resolveApplications(){
    if(!state.pendingApps.length)return;
    const remain=[];
    for(const app of state.pendingApps){
      if(app.resolveDay>state.day){remain.push(app);continue;}
      const job=JOBS.find(j=>j.id===app.jobId);
      if(!job || job.referralOnly)continue;
      const chance=clamp((job.chance+(state.jobBonus||0)-(state.stress/800))*getDifficulty(state.difficulty).jobFactor,.025,.8);
      if(Math.random()<chance){
        log(`${job.name}的求职申请获得了回复：邀请录用。`);
        showJobOffer(job,"招聘网站 · 录用结果");
      } else log(`${job.name}的申请没有通过。`);
    }
    state.pendingApps=remain;
  }

  export function generateListings(){
    if(!canStartJobAction(1,5)){
      toast("现在太晚或精力不足，无法刷新职位。","bad");return;
    }
    if(state.listingDay===state.day && state.listings.length){
      toast("今天已经刷新过岗位，请直接投递。", "");return;
    }
    state.listings=JOBS.filter(j=>!j.referralOnly).sort(()=>Math.random()-.5).slice(0,6);
    state.listingDay=state.day;
    log("你刷新了招聘网站。出现了六个不同岗位。");
    advance(1,{energy:5,hunger:2,stress:1});
  }

  export function apply(job){
    if(state.pendingApps.some(a=>a.jobId===job.id)){
      toast("这份申请还在处理中。");return;
    }
    if(state.listingAppliedDay===state.day && state.appliedToday>=4){
      toast("今天最多只能提交 4 份申请，明天再试。","bad");return;
    }
    if(!canStartJobAction(1,6)){toast("现在太晚或太疲惫，明天再投递。","bad");return;}
    if(state.listingAppliedDay!==state.day){state.appliedToday=0;state.listingAppliedDay=state.day;}
    state.appliedToday++;
    state.pendingApps.push({jobId:job.id,resolveDay:state.day+1+Math.floor(Math.random()*2)});
    sound("click");
    log(`你申请了${job.name}。预计 1～2 天收到结果。`);
    advance(1,{energy:6,hunger:2,stress:1});
  }

  export function canStartJobAction(hours,energy){
    return canSpendTime(hours) && state.energy>=energy+5;
  }

  export function getGigBoard(){
    if(state.gigBoardDay!==state.day || !state.gigIds.length){
      state.gigBoardDay=state.day;
      state.gigIds=[...TEMP_GIGS].sort(()=>Math.random()-.5).slice(0,4).map(g=>g.id);
      state.completedGigs=[];
    }
    return state.gigIds.map(id=>TEMP_GIGS.find(g=>g.id===id)).filter(Boolean);
  }

  export function doGig(id){
    if(state.rentPending)return;
    const gig=getGigBoard().find(g=>g.id===id);
    if(!gig)return;
    if(state.completedGigs.includes(id)){toast("这项临时工作今天已经做过了。");return;}
    if(state.completedGigs.length>=2){toast("今天已经接过两份临时活，不能再接了。","bad");return;}
    if(!canStartJobAction(gig.hours,gig.energy)){
      toast("当前时间或精力不足，接不了这份工作。","bad");return;
    }
    const basePay=gig.pay[0]+Math.floor(Math.random()*(gig.pay[1]-gig.pay[0]+1));
    const pay=earn(basePay);
    changeCash(pay);
    state.energy-=gig.energy;
    state.health+=gig.health;
    if(!isSecondStage())state.hunger-=gig.hunger;
    state.stress+=gig.stress;
    state.hour+=gig.hours;
    state.completedGigs.push(id);
    sound("cash");
    state.totalGigs++;
    log(`${gig.name} 完成，日结 ${money(pay)}；身体变化：健康 ${signed(gig.health)}、精力 -${gig.energy}${isSecondStage()?"":`、饱腹 -${gig.hunger}`}、压力 ${signed(gig.stress)}。`);
    normalize();maybeEvent();checkFail();render();save();
  }

  export function buyFood(item){
    if(isSecondStage())return;
    if(state.rentPending)return;
    const finalPrice=priceFor(item);
    if(state.cash<finalPrice){toast("现金不足，物价正在上涨。","bad");return}
    changeCash(-finalPrice);
    addFood(item);
    sound("buy");
    log(`你支付 ${money(finalPrice)} 买了 ${item.name}，已入库；保质期 ${item.shelfDays===0?"当天":item.shelfDays+" 天"}。`);
    render();save();
  }

  export function workShift(){
    if(state.rentPending)return;
    if(!state.employed || !state.job){toast("你还没有稳定工作。", "bad");return;}
    const j=state.job;
    if(state.lastShiftDay===state.day){toast("今天的正式班次已经完成。");return;}
    if(state.lastLeaveDay===state.day){toast("你今天已经请假，不能再上正式班次。","bad");return;}
    if(!canStartJobAction(j.hours,j.energy)){
      toast("时间或精力不足，无法完成完整班次。", "bad");return;
    }
    if((state.day-1)%7>=5){toast("今天是休息日。你可以选择日结临时工。", "");return;}
    state.energy-=j.energy;
    state.health+=j.health;
    if(!isSecondStage())state.hunger-=j.hunger;
    state.stress+=j.stress;
    state.hour+=j.hours;
    state.lastShiftDay=state.day;
    sound("click");
    state.totalShifts++;
    state.wageAccrued+=earn(j.pay);
    log(`${j.name}：今天累计应发工资 ${money(earn(j.pay))}（未到账）；健康 ${signed(j.health)}、精力 -${j.energy}${isSecondStage()?"":`、饱腹 -${j.hunger}`}、压力 ${signed(j.stress)}。`);
    normalize();maybeEvent();checkFail();render();save();
  }

  export function takeLeave(){
    if(!state.employed || !state.job){toast("当前没有可以请假的正式工作。","bad");return;}
    if((state.day-1)%7>=5){toast("今天本来就是休息日，无须请假。");return;}
    if(state.lastShiftDay===state.day || state.lastLeaveDay===state.day){
      toast("今天的出勤安排已经确定，无法再请假或上正式班次。","bad");return;
    }
    if(!canSpendTime(6)){
      toast("今天剩余时间不足以安排请假休息。","bad");return;
    }
    // Mark leave BEFORE time advances; advancing can draw a random event.
    // Otherwise an overtime event may be offered on a day that is already on leave.
    const previousLeaveDay=state.lastLeaveDay;
    state.lastLeaveDay=state.day;
    if(advance(6,{energy:-24,hunger:10,stress:-10})){
      log("今天已请假，不产生任何正式工作工资；你休息了六小时。");
      render();save();
    }else{
      state.lastLeaveDay=previousLeaveDay;
      save();
    }
  }
