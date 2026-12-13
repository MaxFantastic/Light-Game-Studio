// 一次购买即一个30日保单；每期最多理赔一次，理赔后可重新投保。
export const POLICIES=Object.freeze([
 {id:'housing',name:'住房保障险',premium:380,payout:4200,description:'无法支付租金，被迫搬回老旧单间时提供一次住房安置金。'},
 {id:'unemployment',name:'失业收入险',premium:440,payout:3400,description:'绩效考核导致失去固定工作时提供一次过渡收入。'},
 {id:'medical',name:'紧急医疗险',premium:320,payout:2400,description:'健康降到35及以下时提供医疗应急金与两份药品。'}
]);
export const policyById=id=>POLICIES.find(p=>p.id===id);
