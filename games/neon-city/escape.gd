extends Node
# Last Lift: story state is separate from the sandbox camera and its controls.
var save_path="user://last_lift_v1.json"
const SPAWN=Vector3(-8.25,1.68,41.5)
const PLACES=[Vector3(-8.87,0,19.75),Vector3(8.78,0,-51.3),Vector3(-8.77,0,-85),Vector3(-6.8,0,-125.8),Vector3(-5,144,-144)]
const STOPS=["夜市联络点","中央车站","北区中继站","霓虹塔 · 外梯","塔顶停机坪"]
const SUPPLIES=["电路板","电芯","光纤","记忆碎片"]
const RECIPES=["回声译码器","折光披风","回声投影","撤离信标"]
const BENEFITS=["读出两处终端保存的半段坐标","按 1 隐身 9 秒，甩开追踪","按 2 留下投影，吸引附近巡逻机 10 秒","在塔顶呼叫接驳艇"]
const COSTS=[[2,1,0],[0,1,1],[1,0,1],[1,2,2]]
const COVER=[Vector3(-6.7,0,28),Vector3(6.8,0,15),Vector3(-6.55,0,-3),Vector3(6.46,0,-18),Vector3(-6.25,0,-32),Vector3(6.4,0,-44),Vector3(-6.85,0,-61),Vector3(6.5,0,-75),Vector3(-6.61,0,-94),Vector3(6.8,0,-108),Vector3(-6.73,0,-116)]
# These service roads join the main avenue at street level.
const ALLEYS=[
	[Vector3(-9,0,70),Vector3(-36,0,70),Vector3(-36,0,22),Vector3(-36,0,-60),Vector3(-9,0,-60)],
	[Vector3(-9,0,22),Vector3(-36,0,22)],
	[Vector3(9,0,-28.5),Vector3(36,0,-28),Vector3(36,0,-60),Vector3(9,0,-60)]]
const PATHS=[
	[[-4,23],[-4,-9],[4,-9],[4,22]],
	[[3,-13],[-3,-36],[4,-46],[4,-21]],
	[[-2,-39],[5,-54],[2,-68],[-4,-51]],
	[[-4,-65],[-4,-90],[3,-79],[4,-64]],
	[[4,-92],[1,-113],[-4,-102],[-4,-87]],
	[[-4,-121],[4,-112],[5,-127],[0,-129]],
	[[-10,-132],[-10,-144],[1,-144],[1,-131]]]
const LETTERS=[
	"档案 01    阿岚的维修单\n「旧城的灯还亮着。他们却说，这里从来没有人住过。」",
	"档案 02    司机的留言\n「我每天载两百个夜班工人。昨晚，车站把他们的名字全删了。」",
	"档案 03    无署名录音\n「把名册交给塔顶的接驳艇。只要留着我的声音，就还有人记得我。」"]
var game
var plot=preload("res://plot.gd").new()
var world=preload("res://ward.gd").new()
var screen=preload("res://escape_ui.gd").new()
var active=true
var testing=false
var mode="street"
var menu=""
var timer=0.
var time=0.
var materials=[0,0,0]
var items=[0,0,0,0]
var linked=false
var codes=[false,false]
var archive=[false,false,false]
var checkpoint=0
var deaths=0
var pickups=0
var drops=[]
var guards=[]
var notice=""
var notice_time=0.
var speaker=""
var dialogue=""
var alert=0.
var danger=false
var sprint=false
var crouch=false
var energy=1.
var exhausted=false
var cloak=0.
var lure=0.
var safe_time=3.
var selected=0
var bob=0.
var last_alert=0.
var nearest=-1
var heading=0.
var guard_acc=0.
var radio=AudioStreamPlayer.new()
var tones={}
var auto_save=true
var map_pin=-1
var traveled=0.
var test_direction=Vector3.ZERO
var saving_error=false

func setup(city,automation):
	game=city
	testing=automation
	auto_save=not testing
	add_child(world)
	add_child(radio)
	for row in [
		[-8.9,37,0],[-6.1,33,1],[-8.9,25,2],[7.9,34,0],[8.8,23,2],[5.9,11,1],
		[-8.8,8.4,0],[-5.2,2,2],[8.8,-7,1],[-8.6,-14,1],[6.1,-24,2],[-7.9,-26,0],
		[8.5,-35,0],[-8.85,-40,2],[5.6,-48,1],[-7.8,-54,1],[8.65,-60,2],[-8.4,-68,0],
		[6.44,-71,1],[-6.15,-77,2],[8.3,-84,0],[-8.87,-90,1],[6.16,-98,2],[-7.7,-105,0],
		[8.65,-111,1],[-8.8,-112,2],[2.5,-122,0],[6.45,-126,1],
		[-7,56,2],[8,63,0],[7,81,1],[-5,98,0],[8.4,108,2],[-7.4,121,1],
		[-16,22,1],[18,-28.5,2],[-16,-60,0],[17,70,1],
		[-29,70,3],[-36,1,3],[36,-44,3],
		[-36,49,0],[-36,32,1],[-36,-12,2],[-36,-32,0],[-36,-47,1],[36,-34,1],[36,-53,0]]:
		var t=int(row[2])
		drops.append({"type":t,"pos":Vector3(row[0],0,row[1]),"delay":0.,"letter":drops.size()-38})
	world.setup(drops,PLACES,COVER,ALLEYS)
	for path in PATHS:
		world.add_guard()
		var route=[]
		for pt in path:route.append(Vector3(pt[0],144. if guards.size()==6 else 0.,pt[1]))
		guards.append({"path":route,"pos":route[0],"next":1,"dir":route[0].direction_to(route[1]),"heat":0.,"lost":0.,"target":route[0],"sees":false,"drawn":false,"range":14.})
	add_child(plot)
	plot.setup(self)
	add_child(screen)
	screen.setup(self)
	game.hud.hide()
	if auto_save and FileAccess.file_exists(save_path) and restore():
		respawn()
		if mode=="win":open_menu("won")
		elif plot.saved_room>=0:plot.begin(plot.saved_room,true)
		else:message("已返回上次的安全点")
	else:
		respawn()
		intro()
	update_props()
	update_guards(.0)

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and active and not testing and game and menu=="" and mode in ["street","lift","roof","signal"]:
		open_menu("pause")

func intro():
	say("阿岚   /   失真信道","七号，追兵已经封了南街。你带出的名册，是旧城居民存在过的最后证据。\n先拿路边的补给。进夜市修理铺，找我妹妹送修的那架巡检机。按 J 可以看手记。")

func tone(pitch=620.0,duration=.14):
	if game.muted or testing:return
	var key=str(pitch)+"-"+str(duration)
	if not tones.has(key):
		var s=AudioStreamWAV.new()
		s.mix_rate=22050
		s.format=AudioStreamWAV.FORMAT_16_BITS
		var n=int(duration*s.mix_rate)
		var bytes=PackedByteArray()
		bytes.resize(n*2)
		for i in n:
			var t=i/22050.
			var a=sin(TAU*pitch*t)+.27*sin(TAU*1.5*pitch*t)
			bytes.encode_s16(2*i,int(3500*a*minf(1.,t*240.)*exp(-4*t/duration)))
		s.data=bytes
		tones[key]=s
	radio.stream=tones[key]
	radio.play()

func save_game():
	if not auto_save:return
	var collected=[]
	for d in drops:collected.append(d.delay)
	var state={"version":1,"linked":linked,"codes":codes,"archive":archive,"items":items,"materials":materials,"checkpoint":checkpoint,"pickups":pickups,"time":time,"deaths":deaths,"won":mode=="win","delays":collected,"distance":traveled}
	state["districts"]=plot.export_state()
	var f=FileAccess.open(save_path+".tmp",FileAccess.WRITE)
	if not f:
		saving_error=true
		return
	f.store_string(JSON.stringify(state))
	f.close()
	saving_error=DirAccess.rename_absolute(ProjectSettings.globalize_path(save_path+".tmp"),ProjectSettings.globalize_path(save_path))!=OK

func restore():
	var a=JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(a)!=TYPE_DICTIONARY or a.get("version")!=1:return false
	for key in ["codes","archive","items","materials","delays"]:
		if not a.get(key) is Array:return false
	if a.codes.size()!=2 or a.archive.size()!=3 or a.items.size()!=4 or a.materials.size()!=3 or a.delays.size()!=drops.size():return false
	for i in 4:items[i]=maxi(0,int(a.items[i]))
	for i in 3:materials[i]=maxi(0,int(a.materials[i]))
	codes=a.codes
	archive=a.archive
	linked=a.linked
	checkpoint=clampi(int(a.checkpoint),0,4)
	deaths=int(a.deaths)
	pickups=int(a.pickups)
	time=float(a.time)
	traveled=float(a.distance)
	for i in drops.size():drops[i].delay=a.delays[i]
	plot.import_state(a.get("districts",{}))
	if a.won:mode="win"
	return true

func restart():
	plot.leave(false)
	plot.reset_progress()
	materials=[0,0,0]
	items=[0,0,0,0]
	linked=false
	codes=[false,false]
	archive=[false,false,false]
	checkpoint=0
	deaths=0
	pickups=0
	traveled=0.
	time=0.
	last_alert=0.
	map_pin=-1
	mode="street"
	for d in drops:d.delay=0.
	respawn()
	save_game()
	intro()

func on_roof():
	return mode in ["roof","signal","boarding","win"]

func respawn():
	plot.leave(false)
	mode="win" if mode=="win" else ("roof" if checkpoint==4 else "street")
	menu=""
	timer=0.
	safe_time=5.
	alert=0.
	danger=false
	energy=1.
	heading=0.
	sprint=false
	crouch=false
	exhausted=false
	cloak=0.
	lure=0.
	notice_time=0.
	nearest=-1
	world.projector.hide()
	world.lift.position.y=144. if on_roof() else 0.
	world.ship.position=Vector3(-5,159,-144)
	world.ship.hide()
	var p=[SPAWN,Vector3(-8.45,1.68,22),Vector3(8.3,1.68,-53),Vector3(-8.4,1.68,-87),Vector3(-5,145.68,-127)][checkpoint]
	game.pilot.set_deck(on_roof())
	game.pilot.teleport(p)
	game.cam.position=p
	game.cam.rotation=Vector3(.075 if checkpoint==0 else .025,-.18 if checkpoint==0 else 0.,0.)
	for g in guards:
		g.pos=g.path[0]
		g.dir=g.path[0].direction_to(g.path[1])
		g.next=1
		g.heat=0.
		g.lost=0.
		g.sees=false
		g.drawn=false
	update_props()
	set_mouse()

func update_props():
	plot.interiors.refresh()
	for i in drops.size():world.caches[i].visible=drops[i].delay<=0.
	for i in 4:world.stations[i].hide()
	world.stations[4].visible=mode=="roof"

func finished(i):
	if i in [60,61,62]:return plot.stage[i-56]==2
	if i==0:return linked
	if i<3:return codes[i-1]
	return on_roof() or mode=="lift"

func chapter():
	if mode=="win":return 6
	if on_roof():return 5
	if mode=="lift":return 4
	if not linked:return 0
	if not items[0]:return 1
	if not (codes[0] and codes[1]):return 2
	if not items[3]:return 3
	return 4

func district_name():
	if plot.room>=0:return plot.TITLES[plot.room]
	var p=game.pilot.position
	if on_roof():return "霓虹塔顶"
	if p.x<=-17.:return "西岸维修道"
	if p.x>=17. and p.z<0.:return "东轨货巷"
	if p.z>49.:return "南街旧港"
	if p.z>0.:return "霓光夜市"
	if p.z>-64.:return "中央车站"
	if p.z>-105.:return "北区中继站"
	return "霓虹塔下"

func objective():
	if plot.room>=0:return plot.task(plot.room)
	return ["进入夜市修理铺","制作回声译码器","追查失踪的末班车  %d/5"%[plot.stage.count(2)-1],"制作撤离信标","进入霓虹塔大厅","在停机坪启动撤离信标","已撤离"][chapter()]

func eligible(i):
	if i==0:return linked
	if i==3:return codes[0] and codes[1]
	return true

func can_make(i):
	if not eligible(i) or (i in [0,3] and items[i]>0):return false
	for k in 3:
		if materials[k]<COSTS[i][k]:return false
	return true

func craft(i):
	if not can_make(i):
		message("配方尚未解锁或材料不足")
		return
	for k in 3:materials[k]-=COSTS[i][k]
	items[i]+=1
	plot.interiors.refresh()
	tone(990.,.28)
	message("已制作  ·  "+RECIPES[i])
	if i in [0,3]:open_menu("")
	save_game()

func use(i):
	if plot.room>=0:
		message("室内安全，留到街上再用")
		return
	if i not in [1,2] or mode not in ["street","roof","signal"]:return
	if items[i]<=0:
		message("尚未制作"+RECIPES[i]+"    按 C 查看配方")
		return
	if (i==1 and cloak>0.) or (i==2 and lure>0.):return
	items[i]-=1
	if i==1:
		cloak=9.
		for g in guards:
			g.heat=0.
			g.lost=0.
		message("折光披风生效    9 秒")
	else:
		lure=10.
		world.projector.position=game.pilot.position-Vector3.UP*1.68
		world.projector.show()
		message("投影已部署    10 秒")
	tone(430.)
	save_game()

func message(txt):
	notice=txt
	notice_time=2.45

func say(who,line):
	notice_time=0.
	speaker=who
	dialogue=line
	tone(775.)
	open_menu("radio")

func set_mouse():
	if testing:return
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if active and menu=="" and mode not in ["boarding","win","caught"] else Input.MOUSE_MODE_VISIBLE

func open_menu(which):
	menu=which
	if menu=="craft":
		selected=3 if chapter()>=3 and not items[3] else (0 if not items[0] else 1)
	screen.cursor=0
	screen.hover=-1
	set_mouse()
	screen.queue_redraw()

func start_lift():
	mode="lift"
	timer=0.
	map_pin=-1
	game.pilot.teleport(Vector3(-5,1.68,-127))
	game.cam.position=game.pilot.position
	game.cam.rotation=Vector3(.02,PI,0)
	say("阿岚   /   最后通讯",plot.CHOICE_LINES[plot.decision]+"\n到塔顶后，在圆环中按 E 启动信标。接驳艇需要 8 秒抵达。七号，我会一直听着。")
	update_props()
	save_game()

func interact():
	if plot.room>=0:
		plot.use()
		return
	if mode not in ["street","roof","signal"] or nearest<0:return
	if nearest in plot.IDS:
		plot.begin(plot.IDS.find(nearest))
		return
	if nearest==4:
		if mode=="roof":
			mode="signal"
			world.ship.show()
			timer=8.
			tone(1046.,.35)
			world.stations[4].hide()
			nearest=-1
		return
	var i=nearest-5
	var d=drops[i]
	if d.delay>0:return
	if d.type==3:
		archive[d.letter]=true
		d.delay=1e9
		say("记忆碎片    %d / 3"%archive.count(true),LETTERS[d.letter])
	else:
		materials[d.type]+=1
		d.delay=48.
		pickups+=1
		message(SUPPLIES[d.type]+"    +1")
		tone(885.)
	if map_pin==nearest:map_pin=-1
	world.caches[i].hide()
	nearest=-1
	save_game()

func goal_ids():
	if mode=="lift" or mode=="boarding":return []
	if on_roof():return [4]
	if not linked:return [0]
	var plan=0 if not items[0] else (3 if chapter()==3 else -1)
	var ids=[]
	if plan>=0:
		for i in drops.size():
			var d=drops[i]
			if d.type<3 and d.delay<=0. and materials[d.type]<COSTS[plan][d.type]:ids.append(5+i)
	elif chapter()==2:
		for i in [4,5,6,1,2]:
			if plot.stage[i]<2 and plot.missing(i)=="":ids.append(plot.IDS[i])
	else:ids=[3]
	return ids

func target_pos(i):
	if i in [60,61,62]:return plot.point(i-56)
	return PLACES[i] if i<5 else drops[i-5].pos

func target_name(i):
	if i in plot.IDS:return plot.TITLES[plot.IDS.find(i)]
	return STOPS[i] if i<5 else SUPPLIES[drops[i-5].type]

func target():
	if map_pin>=0 and not on_roof():
		if map_pin in plot.IDS:return map_pin
		if map_pin>=5 and drops[map_pin-5].delay<=0.:return map_pin
		map_pin=-1
	var best=-1
	var dist=INF
	for i in goal_ids():
		var d=game.cam.position.distance_squared_to(target_pos(i))
		if d<dist:best=i;dist=d
	return best

func clear_path(a,b):
	var q=PhysicsRayQueryParameters3D.create(a,b,3)
	return game.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func proximity():
	if plot.room>=0:
		plot.proximity()
		return
	var best=2.9
	nearest=-1
	var player=game.pilot.position
	for n in range(8+drops.size()):
		var i=n if n<5+drops.size() else 60+n-5-drops.size()
		if i<5 or i>=60:
			if i!=4 and on_roof():continue
			if i==4 and mode!="roof":continue
		elif drops[i-5].delay>0:continue
		var at=target_pos(i)+Vector3.UP*1.25
		var d=player.distance_to(at)
		if d<best and clear_path(player,at):
			best=d
			nearest=i

func update_guards(dt):
	if plot.room>=0:
		plot.proximity()
		return
	var player=game.cam.position
	alert=0.
	danger=false
	for i in guards.size():
		var g=guards[i]
		var high=i==6
		var body=world.guard_nodes[i]
		var cone=world.beams[i]
		var visible_here=high==on_roof() and mode in ["street","roof","signal"]
		body.visible=visible_here
		cone.visible=visible_here
		if not visible_here:continue
		var base=g.pos+Vector3.UP*3.3
		var to=player-base
		var dir=Vector3(to.x,0,to.z)
		var dist=dir.length()
		var facing=g.dir.dot(dir.normalized())
		g.range=10. if high else (11. if crouch else (18. if sprint else 15.))
		g.drawn=lure>0 and g.pos.distance_to(world.projector.position)<26.
		var chasing=g.heat>=1. or g.lost>0.
		var arc=facing>cos(.62) or dist<2.4 or (chasing and dist<11.)
		g.sees=safe_time<=0. and not g.drawn and cloak<=0. and dist<g.range and arc and clear_path(base,player)
		if g.drawn:
			g.heat=0.
			g.lost=0.
			g.target=world.projector.position
		elif g.sees:
			g.target=Vector3(player.x,g.pos.y,player.z)
			g.heat=minf(1.,g.heat+dt*(.69 if not crouch else .36)*(1.65 if sprint else 1.)*(1.55 if dist<5. else 1.))
			if g.heat>=1.:g.lost=3.4
		else:
			g.lost=maxf(0.,g.lost-dt)
			if g.lost<=0.:g.heat=maxf(0.,g.heat-dt*.59)
		if g.lost>0. and g.sees and dist<2.25:
			caught()
			return
		if g.sees or g.lost>0.:danger=true
		alert=maxf(alert,g.heat)
		var diverted=g.drawn or g.lost>0. or g.sees
		var dest=g.target if diverted else g.path[g.next]
		var delta=dest-g.pos
		if delta.length()<.28:
			if not diverted:g.next=posmod(g.next+1,g.path.size())
		else:
			var speed=6.8 if g.lost>0. else 4.9 if g.drawn else 1.08 if g.sees else 2.52
			var path=delta.normalized()
			var angle=lerp_angle(atan2(g.dir.x,g.dir.z),atan2(path.x,path.z),minf(1.,dt*4.6))
			g.dir=Vector3(sin(angle),0,cos(angle))
			var next=g.pos+path*minf(delta.length(),speed*dt)
			if absf(next.x)<9. or clear_path(base,next+Vector3.UP*3.3+path*.65):
				g.pos=next
			elif not diverted:g.next=posmod(g.next+1,g.path.size())
		body.position=g.pos+Vector3.UP*(3.26+.12*sin(time*3.+i))
		body.rotation.y=atan2(-g.dir.x,-g.dir.z)
		body.rotation.z=.063*sin(time*2.+i)
		cone.position=g.pos+Vector3.UP*(.15 if high else .055)
		cone.rotation.y=body.rotation.y
		cone.scale=Vector3(g.range,2.91,g.range)
		if g.drawn:cone.hide()
	if danger and time>last_alert+.74:
		tone(209. if alert<1 else 125.,.17)
		last_alert=time
	proximity()

func caught():
	deaths+=1
	mode="caught"
	timer=2.6
	tone(85.,.69)
	set_mouse()
	save_game()

func tick(dt):
	if menu!="" or mode=="win":return
	time+=dt
	if mode=="caught":
		timer-=dt
		if timer<=0:respawn()
		return
	if mode=="lift":
		timer+=dt
		var t=smoothstep(0.,9.,timer)
		world.lift.position.y=t*144.
		game.cam.position=Vector3(-5,1.68+t*144.,-127.)
		if timer>=9.:
			checkpoint=4
			respawn()
			save_game()
			message("已抵达塔顶    前往着陆环")
		return
	if mode=="boarding":
		timer+=dt
		var k=smoothstep(0.,5.,timer)
		world.ship.position=Vector3(-5+7*k,148+15*k,-144+30*k)
		game.cam.position=Vector3(-13+9*k,148+23*k,-156+10*k)
		game.cam.look_at(world.ship.position-Vector3.UP*(.5+12*k),Vector3.UP)
		if timer>5.:
			mode="win"
			save_game()
			open_menu("won")
		return
	if mode=="signal":
		timer=maxf(0.,timer-dt)
		world.ship.position=Vector3(-5,147.7+timer*.91,-144-timer*3.25)
		if timer<=0 and game.pilot.position.distance_to(PLACES[4]+Vector3.UP*1.68)<4.4:
			timer=0.
			mode="boarding"
			set_mouse()
			tone(1174.,.5)
			return
	notice_time=maxf(0.,notice_time-dt)
	cloak=maxf(0.,cloak-dt)
	lure=maxf(0.,lure-dt)
	safe_time=maxf(0.,safe_time-dt)
	if lure<=0.:world.projector.hide()
	var v=test_direction
	if not testing:
		v=Vector3(game.key(KEY_D)-game.key(KEY_A),0.,game.key(KEY_S)-game.key(KEY_W)).rotated(Vector3.UP,game.cam.rotation.y)
		var look=Vector2(game.key(KEY_LEFT)-game.key(KEY_RIGHT),game.key(KEY_UP)-game.key(KEY_DOWN))
		if look.length()>0.:game.turn(look*dt*1.95)
		crouch=Input.is_physical_key_pressed(KEY_CTRL)
		sprint=not crouch and v.length()>.1 and not exhausted and Input.is_physical_key_pressed(KEY_SHIFT)
	energy=clampf(energy+dt*(-.175 if sprint else .122),0.,1.)
	if energy<=0.:exhausted=true
	if energy>.28:exhausted=false
	var speed=2.33 if crouch else 8.5 if sprint else 4.75
	var p=game.pilot.position
	var dv=v.normalized()*speed*dt
	game.pilot.advance(dv,dt)
	game.pilot.position.y=145.68 if on_roof() else 1.68
	var meters=game.pilot.position.distance_to(p)
	traveled+=meters
	bob+=meters*1.98
	var down=.53 if crouch else 0.
	heading=move_toward(heading,down,dt*3.2)
	game.cam.position=game.pilot.position+Vector3.UP*(.025*sin(bob*2)-heading)
	guard_acc+=dt
	if guard_acc>=.033:
		for i in drops.size():
			if drops[i].delay>0.:
				drops[i].delay-=guard_acc
				if drops[i].delay<=0.:world.caches[i].show()
		update_guards(guard_acc)
		guard_acc=0.

func handle(e):
	if e is InputEventMouseMotion and menu=="" and mode in ["street","roof","signal","lift"]:
		if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:game.turn(-e.relative*.0025)
		return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and menu=="":
		set_mouse()
		return
	if not e is InputEventKey or not e.pressed or e.echo:return
	var k=e.keycode
	if k==KEY_F:game.fullscreen();return
	if k==KEY_M:
		game.audio()
		if menu=="":message("已静音" if game.muted else "声音已恢复")
		return
	if menu!="":
		screen.command(k)
		return
	if mode in ["caught","boarding","win"]:return
	match k:
		KEY_ESCAPE:open_menu("pause")
		KEY_C:if mode!="lift":open_menu("craft")
		KEY_TAB:if mode!="lift":open_menu("map")
		KEY_J:
			if mode!="lift":
				plot.journal=plot.ORDER.find(plot.room) if plot.room>=0 else 0
				open_menu("journal")
		KEY_E:interact()
		KEY_1:use(1)
		KEY_2:use(2)

func back_to_street():
	checkpoint=3
	mode="street"
	respawn()
	game.pilot.teleport(Vector3(-5,1.68,-121))
	game.cam.position=game.pilot.position
	game.cam.rotation=Vector3(0,PI,0)
	save_game()
	message("已返回塔下    /    可再次乘外梯登顶")

func roam():
	plot.leave(false)
	save_game()
	active=false
	game.update_traffic(false,true)
	world.hide()
	screen.hide()
	game.hud.show()
	game.pilot.set_deck(false)
	game.goto_spot(0)
	set_mouse()
	for node in world.get_children():
		if node is StaticBody3D:node.collision_layer=0

func resume():
	active=true
	game.update_traffic(true,true)
	game.touring=false
	game.drag=false
	game.hud.hide()
	game.hud.panel.hide()
	world.show()
	screen.show()
	for node in world.get_children():
		if node is StaticBody3D:node.collision_layer=1
	respawn()
	if mode=="win":open_menu("won")
