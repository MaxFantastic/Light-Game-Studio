// 静态游戏内容：添加岗位、临工、食品在这里修改，不需要碰引擎。

export const JOBS = [
    {id:"warehouse", name:"仓库分拣员", pay:235, hours:8, energy:34, health:-2, hunger:25, stress:8, chance:.62, category:"体力", desc:"稳定的基础岗位，长时间搬运对身体有明显负担。"},
    {id:"clerk", name:"便利店店员", pay:210, hours:8, energy:27, health:-1, hunger:22, stress:6, chance:.68, category:"服务", desc:"轮班和久站，录用相对容易。"},
    {id:"support", name:"客服专员", pay:285, hours:8, energy:25, health:0, hunger:21, stress:11, chance:.42, category:"服务", desc:"不太累身体，但接连不断的投诉令人疲惫。"},
    {id:"dispatcher", name:"配送站调度员", pay:320, hours:9, energy:31, health:-1, hunger:27, stress:9, chance:.36, category:"物流", desc:"处理配送路线和临时故障，工时偏长。"},
    {id:"security", name:"社区保安", pay:245, hours:8, energy:23, health:0, hunger:21, stress:5, chance:.57, category:"服务", desc:"巡逻和门岗轮换，收入一般但工作稳定。"},
    {id:"cleaner", name:"写字楼保洁", pay:220, hours:7, energy:30, health:-1, hunger:22, stress:4, chance:.70, category:"体力", desc:"清晨打扫，规律但消耗体力。"},
    {id:"cook", name:"后厨帮工", pay:275, hours:9, energy:37, health:-2, hunger:28, stress:9, chance:.52, category:"餐饮", desc:"高温、久站，午晚餐最为忙碌。"},
    {id:"driver", name:"货车跟车员", pay:340, hours:10, energy:36, health:-2, hunger:31, stress:10, chance:.39, category:"物流", desc:"长途装卸交替，现金收入较高但负担很重。"},
    {id:"barista", name:"咖啡店店员", pay:265, hours:8, energy:26, health:0, hunger:22, stress:7, chance:.46, category:"餐饮", desc:"需要培训和服务意识，上手后节奏较固定。"},
    {id:"office", name:"行政助理", pay:360, hours:8, energy:18, health:0, hunger:19, stress:10, chance:.27, category:"文职", desc:"体力负担低，但岗位竞争激烈。"},
    {id:"sales", name:"电话销售", pay:400, hours:9, energy:21, health:0, hunger:21, stress:17, chance:.33, category:"销售", desc:"高压指标与拒绝频繁，报酬较高。"},
    {id:"ithelp", name:"IT运维助理", pay:460, hours:8, energy:23, health:-1, hunger:20, stress:12, chance:.18, category:"技术", desc:"处理设备与工单，入职门槛较高。"},
    {id:"data", name:"数据录入员", pay:315, hours:8, energy:17, health:-1, hunger:18, stress:8, chance:.42, category:"文职", desc:"重复办公任务，久坐会略微影响健康。"},
    {id:"operator", name:"设备操作员", pay:390, hours:9, energy:35, health:-2, hunger:28, stress:9, chance:.30, category:"技术", desc:"生产线工作，有设备风险与加班压力。"},
    {id:"referral_finance", name:"金融科技业务分析师", pay:880, hours:8, energy:21, health:0, hunger:21, stress:13, chance:0, category:"稀有内推", referralOnly:true, desc:"前同事内部推荐的稀缺高薪岗位。"},
    {id:"referral_product", name:"互联网产品运营主管", pay:960, hours:9, energy:25, health:-1, hunger:23, stress:15, chance:0, category:"稀有内推", referralOnly:true, desc:"高薪同时意味着密集会议与较高责任。"},
    {id:"referral_consult", name:"企业解决方案顾问", pay:1080, hours:10, energy:27, health:-1, hunger:25, stress:19, chance:0, category:"稀有内推", referralOnly:true, desc:"薪水诱人，但压力和工时同样惊人。"}
  ];

  export const FOOD = [
    {id:"noodle", name:"方便面", price:5, hunger:18, health:-1, shelfDays:60, desc:"廉价耐存，但长期依赖不利于健康。"},
    {id:"bread", name:"临期面包", price:8, hunger:22, health:0, shelfDays:1, desc:"保质期很短。最好今天就吃。"},
    {id:"meal", name:"盒饭", price:18, hunger:36, health:1, shelfDays:0, desc:"熟食不耐存放，购买当天食用。"},
    {id:"healthy", name:"健康餐", price:36, hunger:42, health:3, shelfDays:0, desc:"一顿均衡的热餐，购买当天食用。"},
    {id:"can", name:"罐头", price:22, hunger:30, health:0, shelfDays:90, desc:"耐储存的应急物资。"}
  ];

  export const TEMP_GIGS = [
    {id:"carry",name:"搬运临工",pay:[130,210],hours:4,energy:28,health:-2,hunger:15,stress:5,text:"物流仓库缺人，现金日结。"},
    {id:"flyer",name:"传单派发",pay:[90,150],hours:3,energy:18,health:0,hunger:10,stress:3,text:"在商场门口派发促销单。"},
    {id:"stock",name:"夜间理货",pay:[180,260],hours:5,energy:34,health:-2,hunger:19,stress:7,text:"整理超市货架与后仓。"},
    {id:"exhibit",name:"活动撤场",pay:[150,230],hours:4,energy:26,health:-1,hunger:15,stress:4,text:"帮助会展中心撤下展架。"},
    {id:"clean",name:"临时保洁",pay:[100,170],hours:3,energy:20,health:-1,hunger:10,stress:3,text:"清理办公室与公共区域。"},
    {id:"pet",name:"代遛宠物",pay:[65,115],hours:2,energy:10,health:1,hunger:6,stress:-3,text:"帮住户照看宠物，空气还不错。"},
    {id:"delivery",name:"同城急送",pay:[140,250],hours:5,energy:32,health:-2,hunger:19,stress:9,text:"订单零散，但路上一直奔波。"},
    {id:"typing",name:"录音整理",pay:[90,145],hours:3,energy:9,health:0,hunger:8,stress:6,text:"将会议录音转为文字。"},
    {id:"wash",name:"汽车清洗",pay:[120,190],hours:4,energy:24,health:-1,hunger:13,stress:4,text:"洗车场临时增加了人手。"},
    {id:"inventory",name:"商超盘点",pay:[160,235],hours:4,energy:21,health:0,hunger:13,stress:8,text:"统计库存，一点不能数错。"},
    {id:"tutor",name:"课后辅导",pay:[140,260],hours:3,energy:12,health:0,hunger:7,stress:8,text:"为附近学生辅导作业。"},
    {id:"queue",name:"活动引导员",pay:[105,175],hours:4,energy:17,health:0,hunger:11,stress:5,text:"维持人流、解答现场问题。"},
    {id:"garden",name:"绿化养护",pay:[130,200],hours:4,energy:25,health:1,hunger:16,stress:1,text:"整理社区花园，劳动辛苦却稍稍舒心。"},
    {id:"tester",name:"产品试用测试",pay:[95,180],hours:3,energy:13,health:0,hunger:8,stress:6,text:"记录一款新软件的使用问题。"},
    {id:"sort",name:"快递分拨",pay:[170,260],hours:5,energy:33,health:-2,hunger:20,stress:7,text:"分拣流水线上节奏极快。"},
    {id:"photo",name:"商品拍照",pay:[110,190],hours:3,energy:12,health:0,hunger:8,stress:4,text:"为二手商品拍摄图片。"}
  ];
