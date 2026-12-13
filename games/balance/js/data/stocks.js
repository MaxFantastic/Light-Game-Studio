// Fictional companies. No live quotes or external services.
export const STOCKS=Object.freeze([
 {id:'consumer',code:'BL001',name:'禾丰生活',sector:'必需消费',baseCents:1840,pe:15,volatility:.009,beta:.55,description:'社区超市与日用供应链。需求相对稳定，原料涨价仍会挤压利润。',risk:'较低波动'},
 {id:'logistics',code:'BL002',name:'远途物流',sector:'运输物流',baseCents:2630,pe:18,volatility:.017,beta:1.1,description:'为本地工厂提供运输和仓储。订单与工业景气、能源成本紧密相关。',risk:'中等波动'},
 {id:'health',code:'BL003',name:'澄川医药',sector:'医疗健康',baseCents:3680,pe:22,volatility:.014,beta:.65,description:'生产常用药与基础医疗耗材。需求具有韧性，也面临研发与采购政策风险。',risk:'中等波动'},
 {id:'energy',code:'BL004',name:'北辰能源',sector:'能源公用',baseCents:2250,pe:14,volatility:.019,beta:.85,description:'供应城市用电与工业燃料。能源价格和生产成本会影响经营表现。',risk:'中等波动'},
 {id:'technology',code:'BL005',name:'启明科技',sector:'技术服务',baseCents:5260,pe:28,volatility:.032,beta:1.45,description:'为企业提供自动化与软件服务。复苏带来订单，紧缩时也容易遭遇预算削减。',risk:'较高波动'},
 {id:'property',code:'BL006',name:'安居置业',sector:'地产运营',baseCents:1490,pe:12,volatility:.026,beta:1.35,description:'运营出租物业与商业园区。空置率、融资压力和城市需求共同影响估值。',risk:'较高波动'}
]);
export const STOCK_IDS=STOCKS.map(x=>x.id);
export const STOCK_RULES=Object.freeze({feeRate:.002,minFeeCents:100,maxShares:1000000,maxPriceCents:100000000,historyDays:120,tradeHistory:40});
export const MARKET_NEWS=Object.freeze([
 {title:'社区消费订单回暖',text:'连锁门店补货增加，但消费复苏仍不均衡。',id:'consumer',tone:1},
 {title:'食品采购成本上升',text:'供应商上调报价，零售企业需要重新控制成本。',id:'consumer',tone:-1},
 {title:'工业园新增运输订单',text:'园区恢复部分生产，仓储与运输需求有所改善。',id:'logistics',tone:1},
 {title:'物流企业面对空载压力',text:'部分客户延后出货，运力利用率下滑。',id:'logistics',tone:-1},
 {title:'基层医疗采购扩容',text:'基础药品需求增加，相关企业获得新的供货机会。',id:'health',tone:1},
 {title:'药品采购议价趋严',text:'集中采购压低部分品类的利润空间。',id:'health',tone:-1},
 {title:'工业用能需求改善',text:'生产恢复带动用能需求，但持续性仍待观察。',id:'energy',tone:1},
 {title:'能源供应成本抬升',text:'设备维护与燃料支出增加，经营利润受到挤压。',id:'energy',tone:-1},
 {title:'企业加快自动化采购',text:'部分企业增加数字化投入，技术服务商订单改善。',id:'technology',tone:1},
 {title:'企业推迟软件预算',text:'现金流紧张使客户延后采购，技术企业承压。',id:'technology',tone:-1},
 {title:'园区租赁询价增加',text:'新企业开始寻找办公场地，空置率出现改善迹象。',id:'property',tone:1},
 {title:'商业物业空置上升',text:'部分租户缩减面积，物业运营收入面临压力。',id:'property',tone:-1}
]);
