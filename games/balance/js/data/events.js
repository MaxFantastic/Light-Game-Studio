import {money,pick,earn,priceFor} from '../core/utils.js';
import {getDifficulty} from '../core/settings.js';
import {JOBS} from './catalog.js';
import {changeCash,log} from '../core/common.js';
import {addFood,getFood} from '../core/inventory.js';
import {showJobOffer} from '../core/employment.js';
import {showResult} from '../core/events.js';
import {canStartJobAction} from '../core/employment.js';
import {advance} from '../core/time.js';

export const EVENTS = [
    {id:"phone_cracked",category:"生活意外",cooldown:15,title:"手机屏幕裂了",text:"手机从床边滑落，屏幕上多了一条裂纹。暂时还能使用。",
      choices:[{label:"继续凑合用 · 压力 +3",effect:s=>{s.stress+=3;log("你决定先不修手机。");}},
        {label:"维修 · ¥380 / 压力 -4",can:s=>s.cash>=380,effect:s=>{changeCash(-380);s.stress-=4;log("手机维修完成。");}}]},
    {id:"rain",category:"天气",cooldown:7,title:"突如其来的暴雨",text:"下班时暴雨倾盆，公交站已经排起长队。",
      choices:[{label:"打车 · ¥46 / 压力 -2",can:s=>s.cash>=46,effect:s=>{changeCash(-46);s.stress-=2;log("你打车回到了住处。");}},
        {label:"冒雨走回去 · 健康 -3 / 精力 -8",effect:s=>{s.health-=3;s.energy-=8;log("衣服全湿了。你感到很冷。")}}]},
    {id:"colleague",category:"职场机会",cooldown:4,weight:4,title:"前同事的消息",when:s=>!s.employed || !s.job || s.job.pay<750,
      text:s=>`一名前同事说，他所在的公司还有少量高级岗位，或许愿意为你内部推荐。每次尝试的录用概率为 ${Math.round(getDifficulty(s.difficulty).referralChance*1000)/10}%，每次独立判定。`,
      choices:[{label:s=>`请求内推 · ${Math.round(getDifficulty(s.difficulty).referralChance*1000)/10}% 概率获得高薪职位`,effect:s=>{
        s.referralAttempts=(s.referralAttempts||0)+1;
        if(Math.random()<getDifficulty(s.difficulty).referralChance){
          const j=pick(JOBS.filter(x=>x.referralOnly));
          log(`第 ${s.referralAttempts} 次内推：成功！${j.name} 发来了录用意向。`);
          showJobOffer(j,"前同事内推 · 录用成功");
        }else{
          s.stress+=2;log(`第 ${s.referralAttempts} 次内推：没有获得录用。此次录用概率为 ${Math.round(getDifficulty(s.difficulty).referralChance*1000)/10}%，下次仍按同一概率独立判定。`);
          showResult("内推未通过","人事部门没有向你发出录用通知。下次内推仍按当前难度独立抽取。", "职场机会");
        }
      }}, {label:"暂时不麻烦他",effect:s=>{log("你没有申请这一次内推。");}}]},
    {id:"fever",category:"健康",cooldown:14,title:"低烧",text:"你醒来时喉咙发紧，额头有些发烫。",
      choices:[{label:"去社区门诊 · ¥95 / 健康 +6",can:s=>s.cash>=95,effect:s=>{changeCash(-95);s.health+=6;s.energy-=4;log("医生开了药，建议你多休息。")}},
        {label:"买非处方药 · ¥28 / 健康 +2",can:s=>s.cash>=28,effect:s=>{changeCash(-28);s.health+=2;s.energy-=8;log("你先用药缓解了症状。")}},
        {label:"硬扛 · 健康 -8 / 精力 -12",effect:s=>{s.health-=8;s.energy-=12;s.stress+=5;log("发烧让这一整天变得很难熬。")}}]},
    {id:"laptop",category:"物品",cooldown:30,when:s=>!s.hasLaptop,title:"一台旧笔记本",text:"二手平台推给你一台速度更快的旧电脑，或许会让在线申请工作更方便。",
      choices:[{label:"买下 · ¥1,200 / 普通岗位录用率 +8%",can:s=>s.cash>=1200,effect:s=>{changeCash(-1200);s.jobBonus=Math.min(.16,(s.jobBonus||0)+.08);s.hasLaptop=true;log("更快的电脑提高了求职效率。")}},
        {label:"先不买",effect:s=>{log("你关闭了二手平台。")}}]},
    {id:"community_meal",category:"社区",cooldown:9,title:"社区的免费热餐",text:"社区志愿者今天发放了一批热餐。还剩几份。",
      choices:[{label:"领一份盒饭 · 免费",effect:s=>{addFood(getFood("meal"));log("你领到一份当天到期的热盒饭。")}},
        {label:"留给更需要的人 · 压力 -2",effect:s=>{s.stress-=2;log("你把名额让给了排在后面的人。")}}]},
    {id:"utilities",category:"生活账单",cooldown:18,title:"水电费账单",
      text:s=>`供电公司的缴费短信如期而至。本次账单 126 元。${s.unpaidUtilities?`之前还欠费 ${money(s.unpaidUtilities)}；当前合计应付 ${money(s.unpaidUtilities+126)}。`:""}`,
      choices:[{label:s=>`缴清全部账单 · ${money(s.unpaidUtilities+126)}`,can:s=>s.cash>=s.unpaidUtilities+126,effect:s=>{const n=s.unpaidUtilities+126;changeCash(-n);s.unpaidUtilities=0;log(`水电费及历史欠费 ${money(n)} 已结清。`)}},
        {label:"暂时欠费 · 本期 +¥126 / 压力 +9",effect:s=>{s.unpaidUtilities+=126;s.stress+=9;log(`你拖欠了本期水电费，目前累计欠费 ${money(s.unpaidUtilities)}。`)} } ]},
    {id:"street_price",category:"经济危机",cooldown:10,title:"物价又涨了",text:"超市门口贴了新价签。有人抱怨工资不涨，便宜食物却越来越贵。",
      choices:[{label:s=>`先买一份罐头 · ${money(priceFor(getFood("can")))}`,can:s=>s.cash>=priceFor(getFood("can")),effect:s=>{changeCash(-priceFor(getFood("can")));addFood(getFood("can"));log("你提前买了一份罐头。")}},
        {label:"先维持现状 · 压力 +2",effect:s=>{s.stress+=2;log("你暂时没有增加支出。")}}]},
    {id:"job_scam",category:"求职",cooldown:17,title:"保证录用的岗位",text:"陌生人发消息称只要交 600 元“培训费”，就能保证进入一家知名公司。",
      choices:[{label:"拒绝并举报 · 压力 -2",effect:s=>{s.stress-=2;log("你意识到这可能是招聘骗局，没有转账。")}},
        {label:"支付所谓培训费 · ¥600",can:s=>s.cash>=600,effect:s=>{changeCash(-600);s.stress+=12;log("转账之后对方就把你拉黑了。")}}]},
    {id:"recycler",category:"兼职机会",cooldown:10,when:s=>!s.oldItemsSold,title:"清理旧纸箱",text:"邻居说回收站正在收购纸箱和旧书。他愿意帮你把东西送过去。",
      choices:[{label:"卖掉闲置物 · 获得约 ¥46～104",effect:s=>{const n=earn(70+Math.floor(Math.random()*91));changeCash(n);s.energy-=5;s.oldItemsSold=true;log(`你处理了一批旧物，拿到 ${money(n)}。`)}},
        {label:"暂时留着",effect:s=>{log("你没有整理这些东西。")}}]},
    {id:"neighbor_noise",category:"邻里",cooldown:12,title:"隔壁装修",text:"隔壁从清晨就传来刺耳的钻墙声，几乎无法休息。",
      choices:[{label:"去沟通 · 压力 -3 / 精力 -5",effect:s=>{s.stress-=3;s.energy-=5;log("隔壁同意缩短施工时间。")}},
        {label:"戴上耳塞忍一忍 · 压力 +6",effect:s=>{s.stress+=6;log("你还是没有睡好。")}}]},
    {id:"bus_fare",category:"交通",cooldown:12,title:"公交临时停运",text:"线路调整导致公交不再到你家门口。",
      choices:[{label:"换乘 · ¥8 / 精力 -4",can:s=>s.cash>=8,effect:s=>{changeCash(-8);s.energy-=4;log("你换乘两趟车才到家。")}},
        {label:"步行 · 精力 -12 / 压力 -1",effect:s=>{s.energy-=12;s.stress-=1;log("你走了很长一段路。")}}]},
    {id:"clinic",category:"健康",cooldown:20,title:"社区体检名额",text:"社区医院开放少量免费的基础体检名额。",
      choices:[{label:"去体检 · 健康 +3 / 精力 -6",effect:s=>{s.health+=3;s.energy-=6;log("医生提醒你不要长时间透支身体。")}},
        {label:"这次先算了",effect:s=>{log("你跳过了体检。")}}]},
    {id:"rent_notice",category:"住房",cooldown:10,when:s=>s.rentDueDay-s.day<=6,title:"房东的提醒",text:"房东问你能否按时交租，并强调最近空置房很难找到新租客。",
      choices:[{label:"告诉他会尽力按时支付 · 压力 -2",effect:s=>{s.stress-=2;log("房东让你到期前再确认一次。")}},
        {label:"不回复 · 压力 +4",effect:s=>{s.stress+=4;log("消息一直停留在屏幕顶端。")}}]},
    {id:"friend_meal",category:"人情往来",cooldown:13,when:s=>s.progressPhase==="survival",title:"老朋友约饭",text:"老朋友约你在街边吃饭。你知道自己最近需要省钱。",
      choices:[{label:"去吃一顿 · ¥65 / 饱腹 +35 / 压力 -9",can:s=>s.cash>=65,effect:s=>{changeCash(-65);s.hunger+=35;s.stress-=9;log("这顿饭让你短暂忘记了失业和账单。")}},
        {label:"婉拒邀请 · 压力 +2",effect:s=>{s.stress+=2;log("你决定继续省钱。")}}]},
    {id:"cold_wave",category:"天气",cooldown:14,when:s=>!s.hasThickBlanket,title:"寒潮",text:"气温骤降，屋里的暖气却不算好。",
      choices:[{label:"买厚被子 · ¥160 / 健康 +2",can:s=>s.cash>=160,effect:s=>{changeCash(-160);s.health+=2;s.hasThickBlanket=true;log("夜里终于不那么冷了。")}},
        {label:"将就一下 · 健康 -4",effect:s=>{s.health-=4;log("你冻得没睡好。")}}]},
    {id:"contract",category:"职场",cooldown:15,when:s=>s.employed && s.lastLeaveDay!==s.day,title:"加班请求",text:"主管说今天有一批急单，希望你帮忙处理，但并没有承诺额外补贴。",
      choices:[{label:"帮忙 · 2小时 / 精力 -16 / 压力 +8",can:s=>canStartJobAction(2,16),effect:s=>{if(advance(2,{energy:16,hunger:6,stress:8}))log("无偿加班两小时。没有额外工资。")}},
        {label:"拒绝加班 · 压力 -2",effect:s=>{s.stress-=2;log("你拒绝了不合理的加班安排。")}}]},
    {id:"coworker_layoff",category:"经济危机",cooldown:14,when:s=>s.employed,title:"裁员传闻",text:"同事在茶水间低声说，公司可能又要缩减预算。",
      choices:[{label:"主动整理工作成果 · 精力 -9 / 压力 -4",effect:s=>{s.energy-=9;s.stress-=4;log("你整理了自己的工作记录。")}},
        {label:"任由消息传播 · 压力 +9",effect:s=>{s.stress+=9;log("整天都有人在讨论裁员。")}}]},
    {id:"boss_bonus",category:"职场",cooldown:15,when:s=>s.employed,title:"临时绩效奖励",text:"主管告诉你，上周一次紧急处理得到了客户肯定。",
      choices:[{label:"领取奖励 · ¥78",effect:s=>{changeCash(earn(120));log("你收到一笔临时绩效奖励。")}},
        {label:"请同事喝饮料 · ¥40 / 压力 -7",can:s=>s.cash>=40,effect:s=>{changeCash(-40);s.stress-=7;log("大家短暂地聊了些工作之外的事。")}}]},
    {id:"gig_tip",category:"兼职",cooldown:10,when:s=>(s.totalGigs||0)>0,title:"客户的感谢",text:"之前合作过的临时客户给你发来一条感谢消息。",
      choices:[{label:"收下额外报酬 · ¥52",effect:s=>{changeCash(earn(80));log("客户补给你一笔小费。")}},
        {label:"谢谢对方 · 压力 -4",effect:s=>{s.stress-=4;log("一次顺利的合作让你心情好了些。")}}]},
    {id:"market_leftovers",category:"物资",cooldown:12,title:"超市清仓",text:"超市准备打烊，货架上剩下一些临期面包。",
      choices:[{label:s=>`清仓面包两份 · ${money(Math.max(2,Math.round(10*s.priceIndex)))}`,can:s=>s.cash>=Math.max(2,Math.round(10*s.priceIndex)),effect:s=>{changeCash(-Math.max(2,Math.round(10*s.priceIndex)));addFood(getFood("bread"));addFood(getFood("bread"));log("你买了两份临期面包。")}},
        {label:"不购买",effect:s=>{log("你没有拿那些面包。")}}]},
    {id:"bank_delay",category:"经济危机",cooldown:17,title:"银行窗口排起长队",text:"附近银行网点缩短营业时间，柜台前排了很长的队。",
      choices:[{label:"离开，不浪费时间 · 压力 -2",effect:s=>{s.stress-=2;log("你没有继续排队。")}},
        {label:"留下了解情况 · 精力 -8",effect:s=>{s.energy-=8;log("你听说最近贷款审批更严格了。")}}]},
    {id:"unexpected_bill",category:"支出",cooldown:14,title:"意外的维修费",text:"出租屋的水龙头漏水。房东表示小额维修需要住户自己承担。",
      choices:[{label:"直接修好 · ¥90",can:s=>s.cash>=90,effect:s=>{changeCash(-90);log("水龙头不再漏水。")}},
        {label:"暂时接个盆 · 压力 +5",effect:s=>{s.stress+=5;log("滴答声一夜未停。")}}]},
    {id:"park_walk",category:"生活片段",cooldown:9,title:"久违的晴天",text:"连续数天阴雨后，公园里终于有些阳光。",
      choices:[{label:"晒会太阳 · 健康 +2 / 压力 -5",effect:s=>{s.health+=2;s.stress-=5;log("你在长椅上坐了一会儿。")}},
        {label:"回屋继续处理事情",effect:s=>{log("你匆匆路过了公园。")}}]},
    {id:"interview_advice",category:"求职",cooldown:10,when:s=>!s.employed,title:"免费的求职辅导",text:"社区就业站提供免费的简历修改指导。",
      choices:[{label:"请工作人员改简历 · 普通岗位录用率 +3%",effect:s=>{s.jobBonus=Math.min(.16,(s.jobBonus||0)+.03);log("你的简历更有针对性了。")}},
        {label:"自己再琢磨一下",effect:s=>{log("你准备自行修改简历。")}}]},
    {id:"emergency_shift",category:"临时工作",cooldown:10,title:"餐厅临时缺人",text:"餐厅老板急着找一个人帮忙处理当天的订单。",
      choices:[{label:"立即帮忙 · 3小时 / 收入 ¥104 / 精力 -23 / 健康 -1",can:s=>canStartJobAction(3,23),effect:s=>{if(!advance(3,{energy:23,hunger:12,stress:5}))return;s.health-=1;changeCash(earn(160));log("你帮忙三小时，老板当场结算了报酬。")}},
        {label:"拒绝 · 压力 -2",effect:s=>{s.stress-=2;log("今天你决定不再加班。")}}]}
  ];
