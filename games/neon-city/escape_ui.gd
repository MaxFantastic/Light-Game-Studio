extends Control

const A=Color("#5dffe4")
const Y=Color("#ffce63")
const R=Color("#ff4766")
const P=Color("#ff86cf")
const WHITE=Color("#f2f8ff")
const MUTED=Color("#9fb7c9")
const INK=Color("#061021")
const PANEL=Color("#06101ef1")
const EDGE=Color("#9bbfd23f")
const NAMES=["街角来电","破译回声","全城追查","最后呼叫","垂直航线","塔顶撤离","天际线外"]
const TINT=[Color("#6befff"),Y,Color("#ccadff"),P]
const MENU=["继续逃亡","返回安全点","自由漫游","重新开始","退出游戏"]
var s
var regular
var heavy
var cursor=0
var hover=-1
var hitboxes=[]
var anchor=Vector2.ZERO
var factor=1.
var frame=0

func setup(story):
	s=story
	regular=s.game.hud.font
	heavy=s.game.hud.bold
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_process_input(true)
	queue_redraw()

func _input(event):
	if not s or not s.active or s.menu=="":return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		var pt=(event.position-anchor)/factor
		hover=-1
		for entry in hitboxes:
			if entry[0].has_point(pt):hover=entry[1]
		if event is InputEventMouseButton and event.button_index==1 and event.pressed and hover>=0:
			choose(hover)
			get_viewport().set_input_as_handled()

func command(k):
	var enter=k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E]
	var back=k==KEY_ESCAPE
	var step=-1 if k in [KEY_UP,KEY_W,KEY_LEFT,KEY_A] else 1 if k in [KEY_DOWN,KEY_S,KEY_RIGHT,KEY_D] else 0
	hover=-1
	match s.menu:
		"journal":
			if back or k==KEY_J:s.open_menu("")
			elif step:s.plot.journal=posmod(s.plot.journal+step,7)
			elif enter:choose(8)
		"choice":
			var count=s.plot.OPTIONS[s.plot.room].size()
			if back:s.open_menu("")
			elif step:cursor=posmod(cursor+step,count)
			elif enter:choose(cursor)
			elif k>=KEY_1 and k<KEY_1+count:choose(k-KEY_1)
		"radio":
			if enter or back:s.open_menu("")
		"craft":
			if back or k==KEY_C:s.open_menu("")
			elif step:s.selected=posmod(s.selected+step,4)
			elif k>=KEY_1 and k<=KEY_4:s.selected=k-KEY_1
			elif enter:choose(4)
		"map":
			if back or k==KEY_TAB or enter:s.open_menu("")
		"pause":
			if back:s.open_menu("")
			elif step:cursor=posmod(cursor+step,MENU.size())
			elif enter:choose(cursor)
		"confirm","won":
			if back:choose(0)
			elif step:cursor=1-cursor
			elif enter:choose(cursor)

func choose(i):
	if i==50 and s.menu=="pause":
		s.game.audio()
		return
	if i>=100:
		s.map_pin=-1 if s.map_pin==i-100 else i-100
		return
	match s.menu:
		"journal":
			if i==9:s.open_menu("")
			elif i==8:
				var id=s.plot.ORDER[s.plot.journal]
				if s.on_roof() or id==s.plot.room:return
				s.map_pin=-1 if s.map_pin==s.plot.IDS[id] else s.plot.IDS[id]
				s.open_menu("")
			elif i<7:s.plot.journal=i
		"choice":
			if i==9:s.open_menu("")
			elif i<s.plot.OPTIONS[s.plot.room].size():s.plot.answer(i)
		"radio","map":s.open_menu("")
		"craft":
			if i==5:s.open_menu("")
			elif i==4:s.craft(s.selected)
			else:s.selected=i
		"pause":
			match i:
				0:s.open_menu("")
				1:
					if s.plot.room>=0:s.plot.leave()
					elif s.on_roof():s.back_to_street()
					else:s.respawn()
				2:s.roam()
				3:s.open_menu("confirm")
				4:
					s.save_game()
					get_tree().quit()
		"confirm":
			if i==1:s.restart()
			else:s.open_menu("won" if s.mode=="win" else "pause")
		"won":
			if i==1:s.open_menu("confirm")
			else:s.roam()

func rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func line(x,y,u,v,c,width=1.):
	draw_line(Vector2(x,y),Vector2(u,v),c,width,true)

func polygon(points,c):
	draw_colored_polygon(PackedVector2Array(points),c)

func card(x,y,w,h,c=PANEL,border=EDGE):
	var a=PackedVector2Array([Vector2(x,y+11),Vector2(x+11,y),Vector2(x+w,y),Vector2(x+w,y+h-12),Vector2(x+w-12,y+h),Vector2(x,y+h),Vector2(x,y+11)])
	draw_colored_polygon(a,c)
	draw_polyline(a,border,1.35,true)

func text(x,y,st,sz=18,col=WHITE,bold=false,width=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
	var f=heavy if bold else regular
	draw_string(f,Vector2(x+1,y+1),str(st),align,width,sz,Color(0,0,.04,.6))
	draw_string(f,Vector2(x,y),str(st),align,width,sz,col)

func center(x,y,st,sz=18,col=WHITE,bold=false,width=600):
	text(x-width*.5,y,st,sz,col,bold,width,HORIZONTAL_ALIGNMENT_CENTER)

func diamond(p,r,c,fill=false):
	var a=PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r,p+Vector2.UP*r])
	if fill:draw_colored_polygon(a,c)
	else:draw_polyline(a,c,2.,true)

func icon(p,id,tint,scale=1.):
	draw_set_transform(anchor+p*factor,0,Vector2.ONE*factor*scale)
	var c=tint
	match id:
		0:
			draw_rect(Rect2(-9,-9,18,18),c,false,2.)
			rect(-4,-4,8,8,c)
			for k in [-6,0,6]:
				for d in [-1,1]:
					line(k,10*d,k,14*d,c,2.)
					line(d*10,k,d*14,k,c,2.)
		1:
			draw_rect(Rect2(-8,-10,16,22),c,false,2.)
			rect(-4,-14,8,3,c)
			for k in range(3):rect(-5,k*5-4,10,3,c)
		2:
			for k in range(3):
				line(-12,k*7-3,0,k*7-9,c,2.4)
				line(0,k*7-9,12,k*7-3,c,2.4)
		3:
			for k in [6,12]:
				draw_arc(Vector2.ZERO,k,.12,TAU-.12,32,c,1.8,true)
			draw_circle(Vector2.ZERO,2.5,c)
		4:
			diamond(Vector2.ZERO,12,c)
			diamond(Vector2.ZERO,5,c,true)
		5:
			for k in range(3):line(-12+k*8,12,-5+k*8,-12,c,4)
	draw_set_transform(anchor,0,Vector2.ONE*factor)

func button(x,y,w,h,label,id,chosen=false,enabled=true):
	var hot=(hover==id or chosen) and enabled
	var col=A if hot else Color("#192a3b") if enabled else Color("#111d2b")
	card(x,y,w,h,col,A if hot else EDGE)
	if hot:
		draw_string(heavy,Vector2(x,y+h*.5+7),label,HORIZONTAL_ALIGNMENT_CENTER,w,19,INK)
	else:center(x+w*.5,y+h*.5+7,label,18,WHITE if enabled else MUTED,true,w)
	if enabled:hitboxes.append([Rect2(x,y,w,h),id])

func _draw():
	if not s or not s.active:return
	factor=minf(size.x/1600.,size.y/900.)
	if factor<=0:return
	anchor=(size-Vector2(1600,900)*factor)*.5
	draw_set_transform(anchor,0,Vector2.ONE*factor)
	hitboxes.clear()
	frame+=1
	if s.menu=="radio":
		radio()
		return
	if s.menu!="":
		rect(-1600,-900,4800,2700,Color("#010612be"))
		match s.menu:
			"journal":journal()
			"choice":decision_menu()
			"craft":craft()
			"pause":pause_menu()
			"map":map()
			"won","confirm":outcome()
		return
	if s.mode=="caught":
		rect(-1600,-900,4800,2700,Color("#22081ac7"))
		center(800,412,"信号中断",62,R,true)
		center(800,467,"巡逻机已拦截你    /    材料与任务进度已保留",21)
		rect(625,519,350.*s.timer/2.6,4,R)
		return
	if s.mode=="boarding" or s.mode=="lift":
		rect(0,0,1600,72,INK)
		rect(0,828,1600,72,INK)
		center(800,873,("霓虹塔    /    外梯上行     %03d m"%roundi(s.world.lift.position.y)) if s.mode=="lift" else "接驳成功    /    正在离开霓虹塔",21,A,true)
		return
	if s.plot.room>=0:room_hud()
	else:hud()
	if s.saving_error:center(800,145,"无法保存，进度仅在本次游戏有效",18,R,true)

func radio():
	var opening=s.time<.01 and not s.linked
	if opening:
		card(62,60,452,140)
		rect(62,78,5,99,A)
		icon(Vector2(107,97),5,A)
		text(135,104,"NEON CITY   /   2089",20,A,true)
		text(88,173,"末 班 天 梯",49,WHITE,true)
	card(210,606,1180,246)
	rect(210,628,5,93,A)
	for i in 31:
		var h=4.+abs(sin(i*2.436+Time.get_ticks_msec()*.004))*(14+9*sin(i*.22))
		rect(1190+i*5,651-h*.5,2,h,A)
	text(251,658,s.speaker,23,A,true)
	line(250,679,1348,679,EDGE)
	var y=723
	for l in s.dialogue.split("\n"):
		text(251,y,l,21,WHITE,false,1090)
		y+=36
	text(252,823,"WASD 移动    ·    鼠标环顾    ·    E 互动    ·    C 制作    ·    Tab 地图    ·    Esc 暂停",16,MUTED)
	button(1134,788,215,46,"接收    [ E ]" if opening else "继续    [ E ]",0,true)

func hud():
	var ch=s.chapter()
	var hero=s.game.cam.position
	var target=s.target()
	var sub="跟随金色菱形    /    E 互动"
	if ch==1 or ch==3:
		var idx=0 if ch==1 else 3
		sub="按 C 打开制作台" if s.can_make(idx) else "搜集标记材料    /    C 查看配方"
	elif ch==2:sub="J  查看案件手记与调查顺序"
	elif ch==4:sub="携带信标前往大道北端"
	elif s.mode=="signal":sub="留在光环附近，坚持到接驳艇抵达"
	if s.map_pin>=0:sub="正在追踪标记    /    Tab 查看"
	card(36,33,366,134,Color("#050f20ed"))
	icon(Vector2(69,63),5,A,.76)
	text(94,70,"末班天梯     /     0%d   —   "%(ch+1)+NAMES[ch],16,A,true)
	text(59,110,s.objective() if s.mode!="signal" else ("等待接驳    %.1f s"%s.timer if s.timer>0 else "返回光环登艇"),23,WHITE,true)
	text(59,143,sub,16,MUTED)
	for i in 6:rect(40+59*i,165,54,3,A if i<=ch else Color("#294052"))
	if s.cloak>0. or s.lure>0. or s.safe_time>0.:
		var status="折光    %.1f s"%s.cloak if s.cloak>0. else ("投影    %.1f s"%s.lure if s.lure>0 else "安全期    %.1f s"%s.safe_time)
		card(36,180,165,40)
		text(57,207,status,17,A,true)
	var yaw=s.game.cam.rotation.y
	for i in range(-8,9):
		var k=roundi(-yaw*36/PI)+i
		var x=800+(k+yaw*36/PI)*22.
		line(x,42,x,52 if k%9==0 else 48,Color(1,1,1,.63))
		if k%9==0:center(x,75,["北","东北","东","东南","南","西南","西","西北"][posmod(k/9,8)],17,WHITE,true,64)
	diamond(Vector2(800,33),5,A,true)
	radar()
	if target>=0 and (s.mode!="signal" or s.game.pilot.position.distance_to(s.PLACES[4]+Vector3.UP*1.68)>=4.4):
		var waypoint=s.plot.waypoint(target)
		var loc=waypoint+Vector3.UP*2.62
		var dir=loc-hero
		var ang=wrapf(atan2(dir.x,-dir.z)+yaw,-PI,PI)
		var coord=Vector2(92 if ang<0 else 1508,440)
		if not s.game.cam.is_position_behind(loc):
			coord=(s.game.cam.unproject_position(loc)-anchor)/factor
		var out=coord.x<100 or coord.x>1500 or coord.y<87 or coord.y>750
		coord=coord.clamp(Vector2(116,129),Vector2(1480,711))
		if coord.x>1300 and coord.y<304:coord.y=309
		if coord.x<410 and coord.y<215:coord.y=229
		diamond(coord,16,INK)
		diamond(coord,14,Y)
		diamond(coord,5,Y,true)
		var desc=(s.target_name(target) if waypoint==s.target_pos(target) else "支巷路标")+"   %d m"%roundi(dir.length())
		if out:desc=("◀  " if ang<0 else "")+desc+("  ▶" if ang>0 else "")
		card(coord.x-98,coord.y-51,196,30,Color("#04101ce5"))
		center(coord.x,coord.y-29,desc,16,Y,true,192)
	if not s.on_roof():
		for i in s.drops.size():
			var d=s.drops[i]
			if d.delay>0 or i+5==target:continue
			var p=d.pos+Vector3.UP*1.15
			if hero.distance_squared_to(p)>15.*15. or s.game.cam.is_position_behind(p):continue
			var at=(s.game.cam.unproject_position(p)-anchor)/factor
			if at.x<65 or at.x>1510 or at.y<193 or at.y>754:continue
			draw_circle(at,15.,INK)
			icon(at,d.type,TINT[d.type],.74)
	for g in s.guards:
		if (g.pos.y>100)!=s.on_roof() or g.pos.distance_to(hero)>21.:continue
		var p=g.pos+Vector3.UP*4.2
		if s.game.cam.is_position_behind(p):continue
		var at=(s.game.cam.unproject_position(p)-anchor)/factor
		if at.x<40 or at.x>1520 or at.y<160 or at.y>725:continue
		center(at.x,at.y,"追踪" if g.lost>0 else ("诱导" if g.drawn else "▼"),17,A if g.drawn else R,true,76)
	if s.alert>0. or s.danger:
		var col=R if s.alert>.65 else Y
		card(647,100,306,54)
		center(800,126,"追踪中   /   甩开巡逻机" if s.alert>=1. else "正在被识别",17,col,true)
		rect(665,137,270,5,EDGE)
		rect(665,137,s.alert*270.,5,col)
		for x in [0,1591]:rect(x,0,9,900,Color(col,s.alert*.87))
	draw_circle(Vector2(800,450),4,INK)
	draw_circle(Vector2(800,450),2.3,WHITE)
	if s.nearest!=-1:
		var n=s.nearest
		card(653,573,294,53)
		rect(668,584,35,31,A)
		draw_string(heavy,Vector2(679,607),"E",0,22,19,INK)
		text(720,607,("进门  " if n in s.plot.IDS else "拾取  " if n>=5 else "互动  ")+s.target_name(n),19,WHITE,true)
	if s.notice_time>0.:
		card(573,680,454,44)
		center(800,709,s.notice,18,A,true,442)
	card(36,776,325,89)
	text(58,812,"七号    /    "+("潜行" if s.crouch else "疾跑" if s.sprint else "步行"),19,WHITE,true)
	text(248,811,"耐力  %03d"%roundi(s.energy*100),15,A,true)
	for k in 24:rect(58+k*11.65,833,9,9,A if k<s.energy*24. else EDGE)
	card(1153,776,410,89)
	for i in 3:
		var x=1186+i*124
		icon(Vector2(x,806),i,TINT[i],.76)
		text(x+18,813,s.SUPPLIES[i]+"  "+str(s.materials[i]),16,WHITE,true)
	text(1173,846,"[1]  披风 ×%d          [2]  投影 ×%d          C   制作"%[s.items[1],s.items[2]],17,A,true)
	card(417,809,680,47,Color("#030c19c9"))
	center(758,839,"E  互动    Shift  疾跑    Ctrl  潜行    J  手记    Tab  地图    Esc  暂停",17,WHITE,false,666)

func radar():
	var center_pt=Vector2(1450,143)
	draw_circle(center_pt,106,Color("#030d1cef"))
	draw_arc(center_pt,106,0,TAU,80,EDGE,2.,true)
	draw_arc(center_pt,102,PI,PI*1.44,30,A,3.,true)
	draw_arc(center_pt,102,0,PI*.44,30,A,3.,true)
	var yaw=s.game.cam.rotation.y
	var hero=s.game.cam.position
	var range_m=27. if not s.on_roof() else 20.
	var zoom=96./range_m
	for radius in [35,68]:draw_arc(center_pt,radius,0,TAU,60,EDGE,1.)
	for i in range(4):
		var dir=Vector2.UP.rotated(yaw+i*PI*.5)
		line(1450+dir.x*9,143+dir.y*9,1450+dir.x*93,143+dir.y*93,EDGE)
		if not i:center(1450+dir.x*90,149+dir.y*90,"N",13,WHITE,true,24)
	for x in [-10.,10.]:
		var dx=x-hero.x
		if absf(dx)>=range_m or s.on_roof():continue
		var z=sqrt(range_m*range_m-dx*dx)
		draw_line(center_pt+Vector2(dx,z).rotated(yaw)*zoom,center_pt+Vector2(dx,-z).rotated(yaw)*zoom,Color("#436080"),2.)
	for g in s.guards:
		var rel=g.pos-hero
		if absf(rel.y)>35. or rel.length()>range_m:continue
		var start=Vector2(rel.x,rel.z).rotated(yaw)*zoom
		var dir=Vector2(g.dir.x,g.dir.z).rotated(yaw)*g.range*zoom
		var poly=[center_pt+start]
		for i in range(-4,5):poly.append(center_pt+(start+dir.rotated(.155*i)).limit_length(96.))
		if not g.drawn:polygon(poly,Color(R,.28))
		draw_circle(center_pt+start,4.4,A if g.drawn else R)
	for i in range(s.drops.size()+5)+[60,61,62]:
		if i<5 and (i==4)!=s.on_roof():continue
		if i>=5 and s.on_roof():continue
		if i>=5 and i<60 and s.drops[i-5].delay>0.:continue
		var d=s.target_pos(i)-hero
		if d.length()>=range_m:continue
		var pos=center_pt+Vector2(d.x,d.z).rotated(yaw)*zoom
		if i<5 or i>=60:diamond(pos,6,A if s.finished(i) else Y)
		else:draw_circle(pos,3.2,TINT[s.drops[i-5].type])
	polygon([center_pt+Vector2(0,-10),center_pt+Vector2(7,7),center_pt+Vector2(0,4),center_pt+Vector2(-7,7)],A)
	card(1356,255,189,33)
	center(1450,278,"塔顶   /   144 m" if s.on_roof() else s.district_name()+"   [ Tab ]",15,WHITE,true,181)

func craft():
	card(224,127,1152,646)
	text(276,198,"随身制作台",36,WHITE,true)
	text(278,230,"FIELD KIT     /     选择配方后按 E 制作",16,A,true)
	for i in 3:
		var x=899+i*148
		icon(Vector2(x,200),i,TINT[i])
		text(x+21,207,s.SUPPLIES[i]+"  "+str(s.materials[i]),17,WHITE,true)
	line(274,261,1326,261,EDGE)
	for i in 4:
		var y=290+i*96
		var col=A if i==s.selected else WHITE
		card(272,y,444,80,Color("#14313d") if s.selected==i else INK,col if i==s.selected or hover==i else EDGE)
		icon(Vector2(318,y+40),[0,2,3,4][i],col,1.1)
		text(364,y+48,s.RECIPES[i],22,col,true)
		var state="已完成" if i in [0,3] and s.items[i] else "未解锁" if not s.eligible(i) else "持有 ×"+str(s.items[i])
		text(613,y+45,state,16,MUTED)
		hitboxes.append([Rect2(272,y,444,80),i])
	var sel=s.selected
	text(778,337,s.RECIPES[sel],29,Y,true)
	text(779,377,s.BENEFITS[sel],19,WHITE)
	for i in 3:
		var y=433+i*43
		var need=s.COSTS[sel][i]
		icon(Vector2(794,y),i,TINT[i],.75)
		text(822,y+6,s.SUPPLIES[i],18,MUTED)
		text(1180,y+6,"%02d   /   %02d"%[s.materials[i],need],18,A if s.materials[i]>=need else R,true)
	var ok=s.can_make(sel)
	var status="制作   [ E ]" if ok else "材料不足"
	if not s.eligible(sel):status="先与阿岚联络" if sel==0 else "先取回两段坐标"
	elif sel in [0,3] and s.items[sel]:status="已经制作"
	button(777,593,530,62,status,4,ok,ok)
	text(277,724,"↑ ↓   选择配方      /      补给箱 48 秒后补满      /      制作后按 1、2 使用消耗品",16,MUTED)
	button(1120,689,188,47,"关闭    [ C ]",5)
	if s.notice_time>0.:center(800,112,s.notice,20,A,true)

func map_point(p):
	return Vector2(795-(p.z+1.)*4.72,455+p.x*3.25)

func map():
	card(75,96,1450,705)
	text(126,166,"霓虹城    /    街区地图",32,WHITE,true)
	text(1080,167,"点击地点或补给追踪，按 J 查看手记" if not s.on_roof() else "按 Esc 可选择返回塔下",17,A)
	text(128,205,"南   ←       凌云大道       →   北                     "+s.objective(),18,A,true)
	text(126,694,"◆  建筑入口        ●  巡逻机        ▲  当前位置",17,WHITE,true)
	for i in 4:
		icon(Vector2(682+i*153,687),i,TINT[i],.78)
		text(706+i*153,694,s.SUPPLIES[i],17,TINT[i])
	rect(120,238,1350,397,Color("#101c31"))
	for b in s.game.data.blocks:
		if abs(b.x)>49 or abs(b.z)>132:continue
		var xy=map_point(Vector3(b.x,0,b.z))
		rect(xy.x-b.d*2.36,xy.y-b.w*1.625,b.d*4.72,b.w*3.25,Color("#22334b"))
	for k in 14:line(134+k*100,240,134+k*100,632,Color("#8193bb1d"))
	for k in 4:line(122,280+k*100,1469,280+k*100,Color("#8193bb1d"))
	for route in s.ALLEYS:
		for j in range(1,route.size()):
			draw_dashed_line(map_point(route[j-1]),map_point(route[j]),Color("#46d8cb"),2.2,6.)
	for c in s.COVER:
		var center_pt=map_point(c)
		rect(center_pt.x-4,center_pt.y-7,8,14,MUTED)
	for g in s.guards:
		if g.pos.y>1.:continue
		draw_circle(map_point(g.pos),6,R)
	for idx in s.drops.size():
		var d=s.drops[idx]
		if d.delay<=0.:
			var loc=map_point(d.pos)
			draw_circle(loc,6,INK)
			draw_circle(loc,4.4,TINT[d.type])
			if not s.on_roof():
				hitboxes.append([Rect2(loc-Vector2(11,11),Vector2(22,22)),105+idx])
				if s.map_pin==5+idx or hover==105+idx:diamond(loc,11,WHITE)
	for i in 7:
		var id=s.plot.IDS[i]
		var v=map_point(s.plot.point(i))
		var c=A if s.finished(id) else Y if s.plot.missing(i)=="" else MUTED
		diamond(v,9,c,true)
		if not s.on_roof():
			hitboxes.append([Rect2(v-Vector2(14,14),Vector2(28,28)),100+id])
			if s.map_pin==id or hover==100+id:diamond(v,16,WHITE)
		var above=[288,315,288,572,288,288,591][i]
		line(v.x,v.y,v.x,above,c)
		center(v.x,above-9 if above<400 else above+26,s.plot.TITLES[i],17,c,true,177)
	var p=map_point(s.plot.point(s.plot.room) if s.plot.room>=0 else s.game.cam.position)
	p.x=clampf(p.x,128,1460)
	p.y=clampf(p.y,248,624)
	var rot=-s.game.cam.rotation.y
	polygon([p+Vector2(15,0).rotated(rot),p+Vector2(-9,9).rotated(rot),p+Vector2(-9,-9).rotated(rot)],WHITE)
	text(127,758,"记忆碎片    %d / 3      集齐三份录音，将旧城的声音送出城外。"%s.archive.count(true),18,P)
	button(1258,721,208,49,"返回   [ Tab ]",0)

func pause_menu():
	card(290,145,1020,610)
	text(345,233,"末班天梯",42,WHITE,true)
	text(348,270,"NEON CITY    /    2089",19,A,true)
	text(348,342,s.objective(),24,Y,true)
	text(348,387,"任务完成、拾取与制作后自动保存。",18,MUTED)
	text(348,424,"回到安全点会保留背包。",18,MUTED)
	text(348,460,"自由漫游中按 F2 返回逃亡。",18,MUTED)
	text(348,531,"Ctrl  潜行     Shift  疾跑     C  制作",18)
	text(348,567,"1  披风      2  投影      E  互动",18)
	button(346,581,172,43,"取消静音   [ M ]" if s.game.muted else "静音   [ M ]",50)
	text(547,609,"F  全屏      Tab  地图",18)
	text(348,683,"%03d m    /    记忆碎片  %d / 3    /    %d FPS"%[s.traveled,s.archive.count(true),Engine.get_frames_per_second()],16,A,true)
	for i in MENU.size():button(879,231+i*91,363,69,"返回街道" if i==1 and s.plot.room>=0 else "返回塔下" if i==1 and s.on_roof() else MENU[i],i,cursor==i)

func outcome():
	var win=s.menu=="won"
	var result=maxi(0,s.plot.decision)
	card(322,215,956,470)
	center(800,280,"NEON CITY    /    2089",18,A,true)
	var headline=s.plot.ENDINGS[result] if win else "重新开始？"
	center(800,369,headline,51,WHITE,true)
	if win:
		center(800,430,s.plot.OUTRO[result],20,Y,true,900)
		center(800,487,"%02d:%02d      /      拾取 %d 次      /      被捕 %d 次      /      记忆碎片 %d / 3"%[int(s.time)/60,int(s.time)%60,s.pickups,s.deaths,s.archive.count(true)],18,MUTED,false,840)
	else:center(800,448,"本次任务、材料和记忆碎片会被重置。",21,MUTED)
	button(466,548,309,62,"自由漫游" if win else "取消",0,cursor==0)
	button(826,548,309,62,"再来一局" if win else "确认重开",1,cursor==1)

func marker(loc,label):
	var cam=s.game.cam
	var p=Vector2(160,433)
	var delta=loc-cam.position
	var angle=wrapf(atan2(delta.x,-delta.z)+cam.rotation.y,-PI,PI)
	if cam.is_position_behind(loc):
		if angle>0:p.x=1440
	else:p=(cam.unproject_position(loc)-anchor)/factor
	var outside=p.x<130 or p.x>1470 or cam.is_position_behind(loc)
	p=p.clamp(Vector2(151,211),Vector2(1449,726))
	if p.x>1260 and p.y<377:p.y=377
	var guide=label+"   %d m"%roundi(delta.length())
	if outside:guide=("◀ " if angle<0 else "")+guide+(" ▶" if angle>0 else "")
	card(p.x-130,p.y-56,260,34,Color("#04101ce5"))
	center(p.x,p.y-32,guide,16,Y,true,256)
	diamond(p,14,Y)
	diamond(p,5,Y,true)

func room_hud():
	var plot=s.plot
	var i=plot.room
	var ink=Color(plot.TINT[i])
	var goal=plot.goal()
	var hint=plot.task(i)
	if goal==3 and plot.stage[i]==2:hint="返回街道继续调查"
	card(36,33,441,139)
	rect(36,55,4,91,ink)
	text(61,72,"0%d    /    "%(i+1)+plot.TITLES[i],20,ink,true)
	text(61,115,hint,24,WHITE,true,401)
	text(61,148,"调查   %d / 2       便笺   %d / 1       室内安全"%[plot.stage[i],int(plot.notes[i])],16,MUTED)
	card(1296,32,266,284)
	text(1320,67,"室内导览       /       %02d"%(i+1),17,ink,true)
	rect(1329,87,196,203,Color("#182840"))
	for x in [1329,1450]:rect(x,163,75,6,MUTED)
	for j in 4:
		var at=Vector2(1427,210)+Vector2(plot.POINTS[j].x,plot.POINTS[j].z)*12.
		var color=Y if j==goal else P if j==2 else A
		diamond(at,7,color,true)
		center(at.x,at.y-11,["线索","操作台","便笺","出口"][j],13,color,true,60)
	var v=s.game.pilot.position-plot.interiors.position
	var pt=Vector2(1427,210)+Vector2(v.x,v.z)*12.
	var rot=-s.game.cam.rotation.y
	polygon([pt+Vector2(0,-11).rotated(rot),pt+Vector2(7,7).rotated(rot),pt+Vector2(-7,7).rotated(rot)],WHITE)
	if plot.near!=goal:marker(plot.focus()+Vector3.UP*.94,plot.label(goal))
	draw_circle(Vector2(800,450),3,WHITE)
	if plot.near>=0:
		card(616,574,368,54)
		center(800,610,"[ E ]    "+plot.label(plot.near),21,A,true,358)
	if s.notice_time>0.:
		card(531,686,538,44)
		center(800,715,s.notice,18,Y,true,530)
	card(345,808,910,49)
	center(800,840,"E  调查      J  案件手记      C  制作      Tab  城市地图      Esc  暂停或返回街道",18,WHITE,false,897)

func decision_menu():
	var plot=s.plot
	var i=plot.room
	card(293,117,1014,666)
	text(353,187,plot.TITLES[i]+"   /   "+plot.ACTIONS[i][1],22,A,true)
	text(353,247,plot.QUESTIONS[i],31,WHITE,true)
	line(353,274,1240,274,EDGE)
	var n=0
	for l in plot.FOUND[i].split("\n"):
		text(353,315+34*n,l,19,MUTED,false,887)
		n+=1
	for k in plot.OPTIONS[i].size():
		var enabled=k<2 or s.archive.count(true)==3
		var label=plot.OPTIONS[i][k]
		if not enabled:label+="    /    需记忆碎片 %d / 3"%s.archive.count(true)
		button(353,396+k*80,892,62,"0%d      "%(k+1)+label,k,k==cursor,enabled)
	if s.notice_time>0.:text(355,667,s.notice,17,Y,true)
	text(355,724,"↑ ↓   切换      E   确认      /      也可按数字键选择",17,MUTED)
	button(1066,693,177,48,"返回   [ Esc ]",9)

func journal():
	var plot=s.plot
	var i=plot.ORDER[plot.journal]
	card(137,86,1326,728)
	text(193,154,"七号的手记   /   失踪的末班车",32,WHITE,true)
	text(194,192,"现场调查   %d / 7          私人便笺   %d / 7          记忆碎片   %d / 3"%[plot.stage.count(2),plot.notes.count(true),s.archive.count(true)],18,A)
	line(191,218,1404,218,EDGE)
	for k in 7:
		var id=plot.ORDER[k]
		var state="完成" if plot.stage[id]==2 else "待查" if plot.missing(id)=="" else "线索不足"
		button(192,243+k*66,364,54,plot.TITLES[id]+"       "+state,k,k==plot.journal)
	text(616,280,plot.TITLES[i],32,Color(plot.TINT[i]),true)
	text(616,323,plot.task(i),22,Y,true)
	var summary=["阿岚的妹妹阿澄送来一架巡检机。去夜市，听听它留下了什么。","腕带和运单是录像室的两道凭证。录像能解出接驳艇的航向。","西岸电网恢复后，回拨地下信号，拿到接驳艇的频率。","准备好信标，去公证处查明谁签下了注销令。","往南走过高架桥。夜班护士手里有末班车司机的腕带。","从夜市旁的青色虚线进入西岸维修道，找到断电的备用机组。","沿中央站东侧货巷深入街区，核对运单里的乘客人数。"]
	var lines=plot.FOUND[i].split("\n") if plot.stage[i]>0 else [summary[i]]
	var y=382
	for l in lines:
		text(616,y,l,17,WHITE,false,794)
		y+=32
	if plot.stage[i]==2:
		text(616,469,plot.REPLIES[i].split("\n")[0] if i!=3 else plot.CHOICE_LINES[maxi(plot.decision,0)],17,A,false,794)
	line(616,505,1400,505,EDGE)
	text(616,550,"私人便笺",20,P,true)
	var note=plot.LETTERS[i] if plot.notes[i] else "室内入口右侧有一张手写便笺。"
	for k in 2:text(616,590+32*k,note.substr(k*37,37),18,MUTED)
	button(616,659,322,52,"取消追踪" if s.map_pin==plot.IDS[i] else "追踪此处   [ E ]",8,true,not s.on_roof() and plot.room!=i)
	text(195,763,"↑ ↓   选择地点      /      青色虚线连接主街和两侧的支巷",17,MUTED)
	button(1215,730,186,49,"关闭   [ J ]",9)
