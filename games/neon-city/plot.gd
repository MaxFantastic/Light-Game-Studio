extends Node
# Stable street IDs keep existing supply and memory IDs compatible with v1.
const IDS=[0,1,2,3,60,61,62]
const ORDER=[0,4,5,6,1,2,3]
const TITLES=["夜市修理铺","中央车站","北区中继站","霓虹塔大厅","南港诊所","西岸变电所","东轨货栈"]
const SIGNS=["岚记  /  机电修理","中央站  /  第七月台","北区  /  信号中继","霓虹塔  /  城市档案","南港  /  夜间急诊","西岸  /  牵引变电","东轨  /  货运中心"]
const TINT=["ff7447","71c9ff","ca8dff","ffca59","4fffd0","ffad31","ff6685"]
const EXTRA=[Vector3(-8.82,0,94),Vector3(-36,0,-5.5),Vector3(36,0,-39)]
const ACTIONS=[
	["检查送修的巡检机","接通阿岚的工作台"],
	["核对失效的车票","重放末班车记录"],
	["检查离线的接收机","接通失联的频道"],
	["校验名册的签名","决定名册的去向"],
	["扫描床边的腕带","恢复转运记录"],
	["查看故障配电柜","接通备用电源"],
	["拆封退回的邮袋","查找夹层运单"]]
const FOUND=[
	"修理单上的签名是阿澄。她给巡检机换了颗心脏，又在里面藏了一支录音笔。\n「姐，听到这段话就去找七号。我把车开走了，对不起。」",
	"过期车票背面写着两行字。候车的人数是 417，上车的人数是 416。\n闸机里还卡着最后一张票。票上印着「司机随车，免检」。",
	"接收机一直在重复同一串杂音。你认出了阿岚敲工作台的节奏，三短一长。\n姐妹俩小时候用这个暗号叫对方回家。频道表上只有 31 号还在闪。",
	"名册有两个签名。第一笔来自封城办公室，第二笔来自七号。\n你终于想起来，那晚你亲手签过一份空白的注销令。阿澄把所有名字都救了回来。",
	"417 号腕带上还留着消毒水的味道。病人一栏被划掉，旁边补了一行小字。\n「阿澄，左手已包扎，可以驾驶。转运去向是第七月台。」",
	"主机停电那一刻，有人把接驳频率藏进了旧钟。表针停在凌晨 03 点。\n维修员用粉笔写着「只合上跟钟点同号的开关，别把最后一组电池烧掉」。",
	"邮袋里装着 416 封没寄出去的家书，还有一把写着「回家」的车钥匙。\n封条上印着 B09。运单被压在同号货柜的夹层里。"]
const QUESTIONS=["","最后一张车票属于谁？","把接收机调到哪一个频道？","接驳艇只能带走一份原件。副本怎么办？","病历中的转运去向是哪里？","合上哪一路备用开关？","打开哪个货柜的夹层？"]
const OPTIONS=[[],["第 417 位乘客","随车司机阿澄"],["31 号频道","13 号频道"],["封存原件，交给接应人","把凭证逐户送回旧城","匿名播出三段证词"],["第三月台","第七月台"],["03 号开关","07 号开关"],["B90","B09"]]
const ANSWERS=[0,1,0,-1,1,0,1]
const REPLIES=[
	"七号，你手上那份注销名册里，最后一个人是我妹妹。她把一列车开进了封锁区。\n按 C 做译码器。南港查腕带，东轨找运单，西岸恢复供电。按 J 能看我的笔记。",
	"司机室的镜头里，阿澄正往怀里收最后一张票。她把列车开进了废弃的防洪隧道。\n「我在地下等你们。别把我们的藏身处写进坐标。」接驳艇的航向已解出。",
	"「姐，我还活着。车上 416 人都平安。名单能让我们回家，也能让他们找到我们。」\n阿岚许久才开口。「把接驳艇的频率给七号。你欠我的那顿饭，回来再说。」",
	"",
	"值夜护士记下了车次。阿澄坚持把最后一副担架送上车，自己才去包扎。\n你拿到了第七月台的通行腕带。还得用东轨的运单，才能重放中央站的记录。",
	"变压器重新嗡鸣。对岸一排熄了三天的窗户依次亮起来。\n「这片街区还有人。」阿岚说。北区接收机已有电，去那里回拨最后一通电话。",
	"货物一栏写着「旧城家具，416 件」。每件家具旁边却都附了一张带名字的座位表。\n你拿到了原始运单。配上南港的腕带，就能在中央车站读出当夜的录像。"]
const LETTERS=[
	"阿岚在墙上量身高。最下面的一笔旁边，歪歪扭扭地写着「阿澄今天比姐姐高」。",
	"站务员的便条上写着「第七月台停用」。背面是他的字迹。「今晚我看错了表，迟下班七分钟。」",
	"调音师保留了整段静音。放大之后，耳机里有个孩子在问，明天还能不能回去上课。",
	"空白注销令的最后一页夹着你的工牌。背后有人写了一句「签错的字，还能亲手改回来」。",
	"夜班护士把抽屉里的糖分给了孩子们。空罐子里只剩一张写有 416 个勾的清点表。",
	"工人们轮流在配电间过夜。交接簿上，最后一班留给下一班的不是口令，是一碗热汤。",
	"一封没有地址的家书。「妈，我坐的是靠窗那个位子。过桥的时候，我看见家里还亮着灯。」"]
const ENDINGS=["灯火未熄","逐户归还","旧城有声"]
const OUTRO=["七号交出了原件。天亮时，阿岚收到了妹妹发来的第一张平安照。","417 份凭证分别送到旧城居民手中。第一盏重新亮起的门灯，来自南港。","三段匿名证词传遍全城。417 个名字得以保留，隧道的位置仍是秘密。"]
const CHOICE_LINES=["副本已销毁。接应人会在城外接收原件，阿澄的藏身处不会泄露。","每个家庭只会收到自己的凭证。塔下的投递灯已经亮了。","三段录音已去掉姓名和位置。等你登艇，整座城都会听见旧城的声音。"]
const POINTS=[Vector3(-3.82,1.34,-.55),Vector3(3.2,1.35,-8.24),Vector3(5.86,1.15,2.4),Vector3(0,1.45,6.45)]
var s
var interiors=preload("res://interiors.gd").new()
var stage=[0,0,0,0,0,0,0]
var notes=[false,false,false,false,false,false,false]
var decision=-1
var room=-1
var near=-1
var journal=0
var return_pos=Vector3.ZERO
var return_angles=Vector3.ZERO
var cam_mask=1
var saved_room=-1

func setup(owner_story):
	s=owner_story
	add_child(interiors)
	interiors.init_rooms(self)

func reset_progress():
	stage.fill(0)
	notes.fill(false)
	decision=-1
	saved_room=-1

func export_state():
	return {"stage":stage,"notes":notes,"decision":decision,"room":room}

func import_state(record):
	reset_progress()
	if record.get("stage") is Array and record.stage.size()==7:
		for j in 7:stage[j]=clampi(int(record.stage[j]),0,2)
		if record.get("notes") is Array and record.notes.size()==7:
			for j in 7:notes[j]=bool(record.notes[j])
		decision=clampi(int(record.get("decision",-1)),-1,2)
		saved_room=clampi(int(record.get("room",-1)),-1,6)
	else:
		# An existing coordinate implies that its source documents were recovered.
		if s.codes[0]:
			stage[4]=2
			stage[6]=2
		if s.codes[1]:stage[5]=2
		if s.checkpoint==4:decision=2 if s.archive.count(true)==3 else 0
	if s.linked:stage[0]=2
	if s.codes[0]:stage[1]=2
	if s.codes[1]:stage[2]=2
	if decision>=0:stage[3]=2

func point(i):
	return s.PLACES[i] if i<4 else EXTRA[i-4]

func missing(i):
	if i==0:return ""
	if not s.linked:return "先去夜市修理铺联系阿岚"
	if not s.items[0]:return "先按 C 制作回声译码器"
	if i==1:
		if stage[4]!=2:return "还缺南港诊所的腕带"
		if stage[6]!=2:return "还缺东轨货栈的运单"
	if i==2 and stage[5]!=2:return "先去西岸变电所恢复电力"
	if i==3 and not s.items[3]:return "先拿到两段坐标并制作撤离信标"
	return ""

func task(i):
	if stage[i]==2:return "前往外梯" if i==3 else "调查完成"
	var lock=missing(i)
	if lock!="":return lock
	return ACTIONS[i][stage[i]]

func goal():
	if room<0:return -1
	if missing(room)!="":return 3
	if room==3 and stage[room]==2:return 1
	return 3 if stage[room]==2 else stage[room]

func focus():
	if room<0:return point(0)
	return interiors.position+POINTS[goal()]

func begin(i,loading=false):
	if room!=-1 or s.mode!="street":return
	if not loading and s.alert>=1. and s.cloak<=0:
		s.message("巡逻机正在追踪，先甩开它再进门")
		return
	room=i
	var game=s.game
	return_pos=point(i) if loading else game.pilot.position
	return_angles=Vector3(0,0,0) if loading else game.cam.rotation
	cam_mask=game.cam.cull_mask
	game.cam.cull_mask=4
	game.shading.layers=6
	game.mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
	interiors.show_room(i)
	var origin=interiors.position
	game.pilot.lower=origin+Vector3(-7.24,1.68,-9.65)
	game.pilot.upper=origin+Vector3(7.24,1.68,6.08)
	game.pilot.teleport(origin+Vector3(0,1.68,4.8))
	game.cam.position=game.pilot.position
	game.cam.rotation=Vector3(-.045,0,0)
	s.nearest=-1
	s.alert=0.
	s.danger=false
	s.heading=0.
	s.notice_time=0.
	s.safe_time=0.
	s.lure=0.
	s.world.projector.hide()
	s.cloak=0.
	for g in s.guards:
		g.heat=0.
		g.lost=0.
		g.sees=false
	near=-1
	if s.map_pin==IDS[i]:s.map_pin=-1
	s.tone(540.)
	if not loading:s.save_game()

func leave(save=true):
	if room<0:return
	var game=s.game
	interiors.hide()
	game.cam.cull_mask=cam_mask
	game.shading.layers=2
	game.mirror.render_target_update_mode=SubViewport.UPDATE_ALWAYS if not game.rt_on else SubViewport.UPDATE_DISABLED
	game.pilot.set_deck(false)
	game.pilot.teleport(return_pos)
	game.cam.position=game.pilot.position
	game.cam.rotation=return_angles
	room=-1
	near=-1
	s.heading=0.
	s.safe_time=4.
	s.nearest=-1
	s.notice_time=0.
	s.open_menu("")
	s.update_guards(0.)
	if save:s.save_game()

func proximity():
	near=-1
	var best=2.42
	for j in 4:
		var pos=interiors.position+POINTS[j]
		var d=pos.distance_to(s.game.pilot.position)
		if j==3 and d>1.32:continue
		if d<best and s.clear_path(s.game.cam.position,pos+Vector3.UP*.41):
			best=d
			near=j

func label(j):
	if j==3:return "返回街道"
	if j==2:return "阅读私人便笺"
	if j==1 and room==3 and decision>=0:return "进入外梯"
	return ACTIONS[room][j]

func use():
	proximity()
	if near<0:return
	if near==3:
		leave()
		return
	if near==2:
		if not notes[room]:
			notes[room]=true
			s.materials[room%3]+=1
			s.save_game()
		s.say(TITLES[room]+"   /   私人便笺",LETTERS[room]+"\n便笺已收入 J 手记，本处补给已领取。")
		return
	var lock=missing(room)
	if lock!="":
		s.message(lock)
		return
	if near==0:
		if stage[room]==0:
			stage[room]=1
			s.save_game()
		s.say(TITLES[room]+"   /   现场线索",FOUND[room])
		return
	if stage[room]==0:
		s.message("先"+ACTIONS[room][0])
		return
	if room==3 and decision>=0:
		s.notice_time=0.
		s.open_menu("choice")
		return
	if stage[room]==2:
		s.say(TITLES[room]+"   /   回放",REPLIES[room])
	elif room==0:complete_room()
	else:
		s.notice_time=0.
		s.open_menu("choice")

func answer(i):
	if room<0 or stage[room]==0 or missing(room)!="":return
	if room==3:
		if i==2 and s.archive.count(true)<3:
			s.message("需要集齐三段记忆碎片")
			return
		decision=i
		stage[3]=2
		leave(false)
		s.start_lift()
		return
	if i!=ANSWERS[room]:
		s.message("记录不符，重新核对线索即可")
		s.tone(180.)
		return
	complete_room()

func complete_room():
	var i=room
	stage[i]=2
	if i==0:s.linked=true
	if i in [1,2]:s.codes[i-1]=true
	if i<=2:s.checkpoint=i+1
	var line=REPLIES[i]
	if i in [4,6] and stage[4]==2 and stage[6]==2:
		line=line.split("\n")[0]+"\n腕带和运单上的编号对上了。去中央车站，重放那晚的录像。"
	if i in [1,2] and s.codes.count(true)==2:
		line=line.split("\n")[0]+"\n两段接驳坐标已合并。按 C 制作撤离信标，带着名册去霓虹塔。"
	s.update_props()
	s.say(["阿岚   /   修理铺","站务录像   /   末班车","阿澄   /   地下信道","", "陈护士   /   值班记录","阿岚   /   西岸来电","理货员   /   原始运单"][i],line)
	s.save_game()

func waypoint(id):
	var goal_pos=s.target_pos(id)
	var here=s.game.pilot.position
	# Route pedestrians around shop fronts using the actual gaps in the rail.
	var west=here.x<-14. or goal_pos.x<-14.
	var east=here.x>14. or goal_pos.x>14.
	if not west and not east:return goal_pos
	if absf(here.x)>14. and absf(goal_pos.x)>14. and signf(here.x)==signf(goal_pos.x):
		if absf(here.z-goal_pos.z)<3.:return goal_pos
		var edge=signf(here.x)*36.
		if absf(here.x-edge)>2.:return Vector3(edge,0,here.z)
		if absf(goal_pos.x-edge)>2.:return Vector3(edge,0,goal_pos.z)
		return goal_pos
	var side=signf(here.x) if absf(here.x)>14. else signf(goal_pos.x)
	var lanes=[70.,22.,-60.] if side<0 else [-28.5,-60.]
	var best=INF
	var z=lanes[0]
	for lane in lanes:
		var d=absf(here.z-lane)+absf(goal_pos.z-lane)
		if d<best:
			best=d
			z=lane
	if absf(here.z-z)<2.:
		if absf(here.x)>14.:return Vector3(side*8.7,0,z)
		return Vector3(side*36.,0,z) if absf(goal_pos.z-z)>2. else goal_pos
	if absf(here.x)>14.:return Vector3(side*36.,0,z)
	return Vector3(side*8.7,0,z)
