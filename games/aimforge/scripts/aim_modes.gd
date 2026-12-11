class_name AimModes
extends RefCounted
## Static catalogue for the six drills, the rank ladder and small shared helpers.

const ORANGE := Color("#ff6a1a")
const CYAN := Color("#38e8ff")
const MAGENTA := Color("#ff3f86")
const LIME := Color("#b8ff4a")
const WHITE := Color("#f4f7fb")
const DIM := Color("#7d8998")
const PANEL := Color("#0b1119")

## The three mouse-to-view curves exposed in the settings panel.
## "fixed" is the classic linear mapping; the other two add speed- or
## distance-based gain on top of the sensitivity slider.
const SENSITIVITY_MODES := [
	{
		"id": "fixed",
		"zh": "固定加速度",
		"en": "FIXED",
		"hint": "固定加速度：鼠标位移与视角 1:1，无额外加速。",
	},
	{
		"id": "velocity",
		"zh": "速度加速度",
		"en": "VELOCITY",
		"hint": "速度加速度：甩动越快，转角倍率越高；慢速微调保持稳定。",
	},
	{
		"id": "distance",
		"zh": "距离加速度",
		"en": "DISTANCE",
		"hint": "距离加速度：连续滑动越远，转角倍率越高；停手后自动归零。",
	},
]

## par = the score that maps to roughly "Gold". Ranks are computed relative to it.
const MODES := [
	{
		"id": "gridshot",
		"code": "GRIDSHOT",
		"zh": "网格速射",
		"tag": "点击 / 切换",
		"duration": 60.0,
		"spawn": "grid",
		"active": 3,
		"radius": 0.33,
		"color": Color("#ff6a1a"),
		"base": 100,
		"bonus": 140,
		"par": 13500,
		"difficulty": "标准",
		"desc": "九宫格内始终保持三颗能量靶。命中即爆，新靶立刻补位。",
		"tip": "眼睛先到，准星后到。不要等准星停稳才开火。",
		"stats": ["3 活跃目标", "9 刷新点", "60 秒"],
	},
	{
		"id": "microshot",
		"code": "MICROSHOT",
		"zh": "微点精准",
		"tag": "精准 / 微调",
		"duration": 60.0,
		"spawn": "micro",
		"active": 1,
		"radius": 0.115,
		"color": Color("#38e8ff"),
		"base": 150,
		"bonus": 170,
		"par": 10000,
		"difficulty": "困难",
		"desc": "一次只出现一颗微型靶，距离更远、体积更小。打磨你的微调。",
		"tip": "用前臂做小幅移动，手腕只负责最后几像素的修正。",
		"stats": ["1 微型目标", "远距离", "60 秒"],
	},
	{
		"id": "flickshot",
		"code": "FLICKSHOT",
		"zh": "甩枪挑战",
		"tag": "甩枪 / 大角度",
		"duration": 45.0,
		"spawn": "flick",
		"active": 1,
		"radius": 0.29,
		"color": Color("#ff3f86"),
		"base": 120,
		"bonus": 160,
		"par": 9500,
		"difficulty": "困难",
		"desc": "目标在视野左右大范围随机跳转，逼你做出干净的甩枪。",
		"tip": "甩过去时别减速。让准星在目标中心自然停住。",
		"stats": ["±32° 甩枪", "1 目标", "45 秒"],
	},
	{
		"id": "motionshot",
		"code": "MOTIONSHOT",
		"zh": "移动目标",
		"tag": "预判 / 追踪",
		"duration": 60.0,
		"spawn": "motion",
		"active": 3,
		"radius": 0.30,
		"color": Color("#b8ff4a"),
		"base": 110,
		"bonus": 140,
		"par": 10500,
		"difficulty": "标准",
		"desc": "三颗能量靶在场地中持续漂移、反弹。学会提前量，而不是追尾巴。",
		"tip": "让准星走在目标前面一点，等目标撞进你的准星。",
		"stats": ["3 移动目标", "碰撞反弹", "60 秒"],
	},
	{
		"id": "trackshot",
		"code": "TRACKSHOT",
		"zh": "持续跟枪",
		"tag": "追踪 / 平滑",
		"duration": 30.0,
		"spawn": "track",
		"active": 1,
		"radius": 0.36,
		"color": Color("#38e8ff"),
		"base": 120,
		"bonus": 0,
		"par": 3600,
		"difficulty": "标准",
		"desc": "一颗目标沿空间曲线游走。按住左键，把光束锁在它身上。",
		"tip": "平滑跟随，不要和目标的每次抖动对抗。",
		"stats": ["持续光束", "按住左键", "30 秒"],
	},
	{
		"id": "reactshot",
		"code": "REACTSHOT",
		"zh": "反应闪现",
		"tag": "反应 / 极限",
		"duration": 45.0,
		"spawn": "react",
		"active": 1,
		"radius": 0.31,
		"color": Color("#ff4a4a"),
		"base": 140,
		"bonus": 180,
		"par": 9000,
		"difficulty": "极限",
		"desc": "目标只停留 1.35 秒。看准、甩到、开火，超时它会消失并判定失误。",
		"tip": "别猜位置。让视线保持放松，目标亮起的瞬间再动。",
		"stats": ["1.35 秒窗口", "闪现", "45 秒"],
	},
]

const RANKS := [
	{"name": "ROOKIE", "zh": "新兵", "ratio": 0.0, "color": Color("#7d8998")},
	{"name": "BRONZE", "zh": "青铜", "ratio": 0.30, "color": Color("#c98452")},
	{"name": "SILVER", "zh": "白银", "ratio": 0.55, "color": Color("#c5d2df")},
	{"name": "GOLD", "zh": "黄金", "ratio": 0.80, "color": Color("#ffc24a")},
	{"name": "PLATINUM", "zh": "铂金", "ratio": 1.05, "color": Color("#4ce7d0")},
	{"name": "DIAMOND", "zh": "钻石", "ratio": 1.35, "color": Color("#68a9ff")},
	{"name": "ASCENDANT", "zh": "超凡", "ratio": 1.70, "color": Color("#ff6a1a")},
]


static func mode(id: String) -> Dictionary:
	for entry: Dictionary in MODES:
		if entry["id"] == id:
			return entry
	return MODES[0]


static func mode_index(id: String) -> int:
	for i in MODES.size():
		if MODES[i]["id"] == id:
			return i
	return 0


static func sensitivity_mode(id: String) -> Dictionary:
	for entry: Dictionary in SENSITIVITY_MODES:
		if entry["id"] == id:
			return entry
	return SENSITIVITY_MODES[0]


static func sensitivity_mode_index(id: String) -> int:
	for i in SENSITIVITY_MODES.size():
		if SENSITIVITY_MODES[i]["id"] == id:
			return i
	return 0


static func rank_index(score: int, mode_id: String) -> int:
	var par := float(mode(mode_id).get("par", 10000))
	var ratio := float(score) / maxf(par, 1.0)
	var result := 0
	for i in RANKS.size():
		if ratio >= float(RANKS[i]["ratio"]):
			result = i
	return result


static func rank_name(score: int, mode_id: String) -> String:
	return String(RANKS[rank_index(score, mode_id)]["name"])


static func format_number(value: int) -> String:
	var digits := str(maxi(value, 0))
	var out := ""
	var count := 0
	for i in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return out


static func format_time(seconds: float) -> String:
	var value := maxf(seconds, 0.0)
	if value >= 10.0:
		return "%.1fs" % value
	return "%.2fs" % value


static func format_clock(seconds: float) -> String:
	var total := int(ceil(maxf(seconds, 0.0)))
	return "%02d:%02d" % [int(total / 60), total % 60]


static func difficulty_bars(level: String) -> int:
	match level:
		"标准":
			return 2
		"困难":
			return 3
		"极限":
			return 4
	return 1


static func accuracy(hits: int, shots: int) -> float:
	return 0.0 if shots <= 0 else float(hits) / float(shots) * 100.0
