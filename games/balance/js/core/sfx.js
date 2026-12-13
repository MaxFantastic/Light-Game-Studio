import {state} from './state.js';

let audioContext=null;
  export function sound(kind="click"){
    if(!state.sound)return;
    try{
      const A=window.AudioContext||window.webkitAudioContext;
      if(!A)return;
      audioContext ||= new A();
      if(audioContext.state==="suspended")audioContext.resume().catch(()=>{});
      const ctx=audioContext;
      const now=ctx.currentTime+.006;
      const tone=(frequency,duration=0.09,volume=.018,type="sine",delay=0,to=frequency)=>{
        const osc=ctx.createOscillator(),gain=ctx.createGain(),filter=ctx.createBiquadFilter();
        filter.type="lowpass";filter.frequency.value=3800;
        osc.type=type;osc.frequency.setValueAtTime(Math.max(40,frequency),now+delay);
        osc.frequency.exponentialRampToValueAtTime(Math.max(40,to),now+delay+duration);
        gain.gain.setValueAtTime(.0001,now+delay);
        gain.gain.exponentialRampToValueAtTime(volume,now+delay+.008);
        gain.gain.exponentialRampToValueAtTime(.0001,now+delay+duration);
        osc.connect(filter);filter.connect(gain);gain.connect(ctx.destination);
        osc.start(now+delay);osc.stop(now+delay+duration+.01);
      };
      switch(kind){
        case "click":tone(360,.042,.011,"sine",0,245);break;
        case "tab":tone(470,.05,.014,"triangle",0,560);break;
        case "buy":tone(350,.06,.02,"sine",0,300);tone(290,.09,.017,"triangle",.06,220);break;
        case "cash":tone(550,.07,.018,"sine",0,720);tone(760,.13,.019,"sine",.055,890);break;
        case "error":tone(240,.09,.022,"triangle",0,160);tone(170,.11,.014,"sine",.065,120);break;
        case "notice":tone(560,.13,.018,"sine",0,590);tone(740,.14,.019,"sine",.13,790);break;
        case "sleep":tone(430,.19,.013,"sine",0,250);tone(260,.27,.009,"sine",.16,120);break;
        case "day":tone(320,.15,.012,"sine",0,435);tone(490,.22,.012,"sine",.13,620);break;
        case "inflation":tone(400,.14,.019,"triangle",0,275);tone(270,.17,.018,"triangle",.12,165);break;
        case "start":tone(280,.17,.018,"sine",0,430);tone(440,.24,.018,"sine",.14,650);break;
        case "eat":tone(420,.05,.008,"triangle",0,300);tone(520,.055,.008,"triangle",.075,370);break;
        default:tone(300,.065,.014,"sine",0,260);
      }
    }catch(e){ /* 浏览器拒绝播放音效时不影响游戏 */ }
  }
  export function beep(kind="soft"){sound(kind==="good"?"cash":kind==="bad"?"error":"click");}
