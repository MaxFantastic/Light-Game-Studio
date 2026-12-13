// 二手品是永久耐用品，拥有后被动产生效果。出售后效果立即移除。
export const USED_GOODS=Object.freeze([
 {id:'vacuum',name:'二手吸尘器',icon:'⌁',price:680,description:'整理房间时间 -1 小时（最低 1 小时），整理减压额外 3 点。',bonus:{tidyHours:-1,tidyStress:-3}},
 {id:'mattress',name:'旧记忆棉床垫',icon:'▤',price:920,description:'每天睡眠后额外精力 +6、健康 +1。',bonus:{sleepEnergy:6,sleepHealth:1}},
 {id:'coffeemaker',name:'二手咖啡机',icon:'☕',price:490,description:'每次喝咖啡额外精力 +8，并使压力增长少 2 点。',bonus:{coffeeEnergy:8,coffeeStress:-2}},
 {id:'glassware',name:'玻璃醒酒器',icon:'◇',price:430,description:'每次饮酒减压效果额外 -4（不减少酒精对健康的损伤）。',bonus:{wineStress:-4}},
 {id:'purifier',name:'旧空气净化器',icon:'◌',price:850,description:'每天睡眠后额外健康 +2、减压 1 点。',bonus:{sleepHealth:2,sleepStress:1}},
 {id:'lamp',name:'台灯',icon:'✺',price:230,description:'在家休息额外精力 +5、压力 -2。',bonus:{restEnergy:5,restStress:-2}},
 {id:'books',name:'旧书箱',icon:'▥',price:180,description:'整理房间时额外降低压力 2 点。',bonus:{tidyStress:-2}}
]);
export const usedById=id=>USED_GOODS.find(x=>x.id===id);
