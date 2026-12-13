import {EVENTS} from '../data/events.js';
import {state,save} from './state.js';
import {money,clamp,pick} from './utils.js';
import {refs} from '../ui/dom.js';
import {toast} from '../ui/notifications.js';
import {sound} from './sfx.js';
import {changeCash,log,normalize} from './common.js';
import {isSecondStage} from './stage.js';
import {housePayment} from './housing.js';
import {buildOffer,showJobOffer} from './employment.js';
import {checkGoal,checkFail} from './session.js';
import {render} from '../ui/view.js';

export const eventQueue=[];

  export function rentEvent(){
    if(state.ended) return;
    state.rentPending=true;
    const maxExtensions=2;
    const choices=[{
      label:`支付${isSecondStage()&&state.housing?.tenure==='owned'?'维护费':'房租'} · ${money(state.rent)}`,
      can:s=>s.cash>=s.rent,
      effect:s=>{
        changeCash(-s.rent);
        s.rentPaidCount++;
        s.rentDueDay+=30;
        if(isSecondStage()){s.rent=housePayment();s.housingGraceUsed=false;}
        s.rentDeferrals=0;
        s.rentPending=false;
        s.stress=clamp(s.stress-12);
        log(isSecondStage()&&s.housing?.tenure==='owned'?'房屋维护费已支付。':'房租已支付。下一次租期已重新计算。');
        checkGoal();
      }
    }];
    if(state.rentDeferrals<maxExtensions){
      choices.push({
        label:`与房东协商延期 7 天（剩余 ${maxExtensions-state.rentDeferrals} 次） · 压力 +14`,
        effect:s=>{
          s.rentDueDay+=7;
          s.rentDeferrals++;
          s.rentPending=false;
          s.stress+=14;
          log(`房租获准延期 7 天；这个月已延期 ${s.rentDeferrals} 次。`);
        }
      });
    }else{
      choices.push({
        label:"无力支付，失去住所 · 本局结束",
        effect:s=>{
          s.rentPending=false;
          s.ended=true;
          s.endingKind="evicted";
          eventQueue.length=0;
          log("你已用完两次宽限，最终因为无法支付房租而失去住所。");
        }
      });
    }
    showEvent({
      saveRef:{kind:"rent"},
      kicker:"重要账单 · 必须处理",
      title:isSecondStage()&&state.housing?.tenure==='owned'?'住房维护费到期':'房租到期',
      text:`今天需要支付${isSecondStage()&&state.housing?.tenure==='owned'?'房屋维护费':'房租'} ${money(state.rent)}。${state.rentDeferrals?`本轮租金已延期 ${state.rentDeferrals} 次。`:"房东希望你按时交租。"}未解决之前不能跳过这笔账单。`,
      choices
    });
  }

  export function showResult(title, body, kicker="结果"){
    showEvent({kicker,title,text:body,choices:[{label:"继续",effect:()=>{}}]});
  }

  export function maybeEvent(){
    if(state.ended || state.rentPending || refs.overlay.classList.contains("show"))return;
    if(state.hour<10 || state.hour>21)return;
    if(state.ambientCheckedDay===state.day)return;
    state.ambientCheckedDay=state.day;

    // 事件发生后至少安排一个平静日；旧版存档的 lastEventDay 同样有效。
    if(state.lastEventDay>0 && state.day-state.lastEventDay<2)return;

    // 固定每日 25%，不是每次点击行动都重复抽取。
    if(Math.random()>=.25)return;
    const eligible=EVENTS.filter(e=>{
      const last=state.eventHistory[e.id] ?? -999;
      return (!e.when || e.when(state)) && state.day-last>=(e.cooldown||5);
    });
    if(!eligible.length)return;
    const bag=eligible.flatMap(e=>Array(Math.max(1,e.weight||1)).fill(e));
    const evt=pick(bag);
    evt.saveRef={kind:"random",id:evt.id};
    state.eventHistory[evt.id]=state.day;
    state.lastEventDay=state.day;
    showEvent(evt);
  }

  export function flushEventQueue(){
    if(!refs.overlay.classList.contains("show") && eventQueue.length){
      const next=eventQueue.shift();showEvent(next);
    }
  }

  export function showEvent(evt){
    if(refs.overlay.classList.contains("show")){
      eventQueue.push(evt);return;
    }
    state.pendingChoice=evt.saveRef||null;
    sound(evt.kicker && (evt.kicker.includes("账单") || evt.kicker.includes("房租"))?"error":"notice");
    refs.eventKicker.textContent=evt.kicker||evt.category||"事件";
    refs.eventTitle.textContent=evt.title;
    refs.eventText.textContent=typeof evt.text==="function"?evt.text(state):evt.text;
    refs.eventChoices.innerHTML="";
    evt.choices.forEach(c=>{
      const b=document.createElement("button");
      b.className="action";
      const strong=document.createElement("strong");
      strong.textContent=typeof c.label==="function"?c.label(state):c.label;
      b.append(strong);
      b.disabled=c.can ? !c.can(state) : false;
      b.onclick=()=>{
        sound("click");
        refs.overlay.classList.remove("show");
        state.pendingChoice=null;
        c.effect(state);
        normalize();checkGoal();checkFail();render();save();
        flushEventQueue();
      };
      refs.eventChoices.appendChild(b);
    });
    refs.overlay.classList.add("show");
    save();
  }
