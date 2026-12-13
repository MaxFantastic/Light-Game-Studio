// 缓存游戏 DOM 引用。

export const el = id => document.getElementById(id);

  export const refs = {
    gameSubtitle:el("gameSubtitle"),cash:el("cash"), supplyInfo:el("supplyInfo"), boardBreadcrumb:el("boardBreadcrumb"), realCash:el("realCash"), economyWeek:el("economyWeek"),
    erosionInfo:el("erosionInfo"), priceIndexInfo:el("priceIndexInfo"),
    healthVal:el("healthVal"), energyVal:el("energyVal"),
    hungerVal:el("hungerVal"), stressVal:el("stressVal"),
    healthBar:el("healthBar"), energyBar:el("energyBar"),
    hungerBar:el("hungerBar"), stressBar:el("stressBar"),
    housingInfo:el("housingInfo"), rentInfo:el("rentInfo"), rentDueInfo:el("rentDueInfo"),
    jobInfo:el("jobInfo"), unpaidInfo:el("unpaidInfo"), utilityDebtInfo:el("utilityDebtInfo"), foodInfo:el("foodInfo"),
    expiringInfo:el("expiringInfo"),inventoryQuickHint:el("inventoryQuickHint"),goalBar:el("goalBar"),
    missionPhaseName:el("missionPhaseName"),missionCount:el("missionCount"),missionHint:el("missionHint"),
    newsUnread:el("newsUnread"),tasksUnclaimed:el("tasksUnclaimed"),stageOverlay:el("stageOverlay"),
    dayline:el("dayline"), locationTitle:el("locationTitle"), clock:el("clock"),
    clockHint:el("clockHint"), scene:el("scene"), actions:el("actions"),
    log:el("log"), nav:el("nav"), overlay:el("eventOverlay"),
    eventKicker:el("eventKicker"),eventTitle:el("eventTitle"),eventText:el("eventText"),
    eventChoices:el("eventChoices"),toastWrap:el("toastWrap"),logTickerList:el("logTickerList")
  };
