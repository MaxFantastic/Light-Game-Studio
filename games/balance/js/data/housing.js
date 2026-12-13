// Second-stage housing: one active home at a time, no rental/property portfolio.
export const HOUSES = Object.freeze([
 {id:'old_room',name:'老旧单间',description:'墙皮剥落的旧房间。便宜，但恢复效率有限。',rent:1800,buy:0,fee:0,sleep:{energy:0,health:0,stress:0},rest:{hours:2,energy:16,stress:-7},tidy:{hours:2,energy:3,stress:-5}},
 {id:'studio',name:'整洁小套间',description:'有阳光的窗台和安静的独立空间。',rent:3200,buy:120000,fee:360,sleep:{energy:6,health:1,stress:3},rest:{hours:2,energy:22,stress:-9},tidy:{hours:1,energy:4,stress:-7}},
 {id:'transit',name:'交通便利公寓',description:'通勤方便，睡眠也更加踏实。',rent:4900,buy:280000,fee:620,sleep:{energy:10,health:2,stress:5},rest:{hours:1,energy:23,stress:-11},tidy:{hours:1,energy:6,stress:-9}},
 {id:'garden',name:'庭院住宅',description:'远离噪音的私人居所，心情平静不少。',rent:7300,buy:620000,fee:1250,sleep:{energy:15,health:3,stress:8},rest:{hours:1,energy:29,stress:-14},tidy:{hours:1,energy:7,stress:-12}},
 {id:'skyline',name:'观景高层',description:'城市灯光尽在脚下，但昂贵的生活同样需要承担。',rent:11500,buy:1450000,fee:2800,sleep:{energy:20,health:4,stress:10},rest:{hours:1,energy:35,stress:-17},tidy:{hours:1,energy:9,stress:-15}}
]);
export const houseById=id=>HOUSES.find(h=>h.id===id)||HOUSES[0];
