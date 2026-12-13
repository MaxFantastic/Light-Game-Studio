/** v1.3.1 任务定义；奖励由领取行为发放且只能领取一次。 */
export const OBJECTIVES = Object.freeze({
  survival:[
    {id:"s_job",title:"重新获得稳定收入",description:"找到并接受一份固定工作。",reward:{cash:160}},
    {id:"s_rent",title:"保住这一间屋子",description:"至少成功支付一次完整房租。",reward:{food:"meal",qty:2}},
    {id:"s_buffer",title:"准备应急现金",description:"先完成首笔房租缴纳，再持有扣除水电欠费后、按首周物价计算至少 ¥3,000 的应急现金。",reward:{cash:220}}
  ],
  preparation:[
    {id:"p_cash",title:"建立一笔真正的储备",description:"持有不少于 ¥20,000 名义现金。",reward:{cash:350}},
    {id:"p_job",title:"维持固定工作",description:"实时监测：目前必须有一份固定工作。失业后立即变为未达成；已经领取的奖励不会重领。",reward:{cash:200}},
    {id:"p_wellbeing",title:"把生活状态调整好",description:"健康必须高于 95，且压力低于 15（均严格比较）。",reward:{cash:300}}
  ]
});
