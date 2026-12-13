extends SceneTree

var game
var s
var failures=0
var count=0
var shots=false
var base="res://artifacts/"
var playing=false

func _initialize():
	if "--escape-check" not in OS.get_cmdline_user_args():
		printerr("Run with -- --escape-check to isolate progress.")
		quit(1)
		return
	shots="--shots" in OS.get_cmdline_user_args()
	playing="--walk" in OS.get_cmdline_user_args()
	call_deferred("run")

func check(result,label):
	count+=1
	if not result:failures+=1
	print("PASS " if result else "FAIL ",label)

func shot(label):
	if not shots:return
	for i in 5:await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	var file=ProjectSettings.globalize_path(base+"escape-"+label+".png")
	if img.save_png(file)!=OK:failures+=1
	print("Shot ",label)

func press(k):
	var event=InputEventKey.new()
	event.keycode=k
	event.pressed=true
	root.push_input(event)
	event.pressed=false
	root.push_input(event)

func at(p,yaw=0.,pitch=.02):
	game.pilot.teleport(p)
	game.cam.position=game.pilot.position
	game.cam.rotation=Vector3(pitch,yaw,0.)
	s.proximity()

func go(p):
	at(p+Vector3(0,1.68,1.33))

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	game=load("res://city.tscn").instantiate()
	root.add_child(game)
	s=game.story
	await physics_frame
	await physics_frame
	check(s.testing and not s.auto_save and not game.rt_on,"isolated escape campaign without RT")
	await shot("intro")
	press(KEY_E)
	check(s.menu=="" and s.chapter()==0,"radio dismissed")
	await shot("street")
	press(KEY_TAB)
	await shot("map")
	press(KEY_TAB)
	press(KEY_C)
	await shot("kit")
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	await shot("pause")
	press(KEY_ESCAPE)
	if playing:
		await walk()
	else:
		await story_tests()
	print("Escape checks ",count-failures,"/",count)
	quit(0 if failures==0 else 1)

func take(i):
	if i==38:at(s.drops[i].pos+Vector3(1.25,1.68,0))
	else:go(s.drops[i].pos)
	check(s.nearest==i+5,"pickup reachable "+str(i)+" nearest "+str(s.nearest))
	press(KEY_E)
	if s.menu=="radio":press(KEY_E)

func side_lane(id):
	var p=s.drops[id].pos+Vector3.UP*1.68
	var start=Vector3(sign(p.x)*8.72,1.68,p.z)
	game.pilot.teleport(start)
	game.pilot.sweep(p-start)
	game.cam.position=game.pilot.position
	s.proximity()
	check(s.nearest==id+5,"walk into side alley "+str(id))

func check_save():
	s.save_path=base+"check-escape-%d.json"%OS.get_process_id()
	s.auto_save=true
	s.save_game()
	var stock=s.materials.duplicate()
	s.materials[1]+=1
	s.save_game()
	s.auto_save=false
	s.materials.fill(0)
	s.checkpoint=0
	s.archive.fill(false)
	s.drops[0].delay=0.
	check(not s.saving_error and s.restore() and s.checkpoint==2 and s.materials[1]==stock[1]+1 and s.archive.count(true)==3 and s.drops[0].delay>0.,"save and reload checkpoint, inventory, cooldowns, memories")
	s.materials=stock

func circuit(route):
	game.pilot.teleport(route[0]+Vector3.UP*1.68)
	for dest in route.slice(1):
		var p=dest+Vector3.UP*1.68
		game.pilot.sweep(p-game.pilot.position)
		if game.pilot.position.distance_to(p)>1.:
			print("Blocked alley toward ",p," at ",game.pilot.position)
			return false
	return true

func visit(i):
	go(s.plot.point(i))
	press(KEY_E)
	if s.plot.room!=i:
		check(false,"enter "+str(i))
		return
	var o=s.plot.interiors.position
	at(o+Vector3(-3.82,1.68,1.))
	press(KEY_E)
	if s.menu=="radio":press(KEY_E)
	at(o+Vector3(3.2,1.68,-6.65))
	press(KEY_E)
	if s.menu=="choice":press(KEY_1+(2 if i==3 else s.plot.ANSWERS[i]))
	if i==3:return
	if s.menu=="radio":press(KEY_E)
	at(o+Vector3(0,1.68,5.54))
	press(KEY_E)

func story_tests():
	at(Vector3(-36.,1.68,9.5),0.,-.046)
	await shot("alley")
	s.open_menu("map")
	s.screen.choose(144)
	check(s.target()==44,"mark a memory on the map")
	s.screen.choose(144)
	check(s.target()==0,"release map pin")
	press(KEY_TAB)
	press(KEY_ESCAPE)
	s.screen.choose(2)
	check(not s.active and not s.world.visible and game.hud.visible,"switch to free flight")
	press(KEY_F2)
	check(s.active and s.world.visible and not game.hud.visible and s.chapter()==0,"return to street story")
	for id in [34,35,36,37]:side_lane(id)
	for route in s.ALLEYS:
		check(circuit(route),"follow service road from "+str(route[0]))
		var back=route.duplicate()
		back.reverse()
		check(circuit(back),"return by service road from "+str(back[0]))
	check(not s.clear_path(Vector3(-6.7,1.68,26),Vector3(-6.7,1.68,30)) and s.clear_path(Vector3(-4,1.68,26),Vector3(-4,1.68,30)),"physical cover blocks vision")
	at(Vector3(-4,1.68,31.5),0,.13)
	await shot("guard")
	go(s.PLACES[3])
	press(KEY_E)
	check(s.mode=="street" and s.plot.room==3 and s.plot.missing(3)!="","no early boarding")
	s.plot.leave()
	for i in [0,1,2,3,4,5]:take(i)
	press(KEY_C)
	press(KEY_1)
	press(KEY_E)
	check(s.items[0]==0,"craft gated by narrative")
	press(KEY_ESCAPE)
	visit(0)
	check(s.linked and s.checkpoint==1,"contact")
	press(KEY_C)
	await shot("craft")
	press(KEY_E)
	check(s.items[0]==1 and s.materials[0]==0 and s.materials[1]==1,"decoder cost")
	for i in [6,7,8,9,10,11,12,13,14]:take(i)
	press(KEY_C)
	press(KEY_2)
	press(KEY_E)
	press(KEY_3)
	press(KEY_E)
	press(KEY_ESCAPE)
	press(KEY_1)
	press(KEY_2)
	check(s.cloak>0 and s.lure>0 and s.items[1]==0 and s.items[2]==0,"use both tools")
	s.update_guards(.033)
	check(s.guards.any(func(g):return g.drawn),"projection changes patrol route")
	for i in [5,2,6,4,1]:visit(i)
	for i in [2,1]:check(s.codes[i-1],"terminal "+str(i))
	for i in [38,39,40]:take(i)
	check(s.archive.count(true)==3,"all memory pieces")
	check_save()
	s.drops[0].delay=.01
	s.tick(.04)
	check(s.drops[0].delay<=0 and s.world.caches[0].visible,"regular supplies respawn")
	s.cloak=0.
	s.lure=0.
	s.safe_time=0.
	var g=s.guards[0]
	at(g.pos+g.dir*1.54+Vector3.UP*1.68)
	g.heat=.99
	s.update_guards(.05)
	check(s.mode=="caught","detected and caught")
	s.timer=.001
	s.tick(.01)
	check(s.checkpoint==2 and s.mode=="street" and s.codes.count(true)==2,"retry preserves progress")
	press(KEY_C)
	press(KEY_4)
	press(KEY_E)
	check(s.items[3]==1,"beacon crafted")
	visit(3)
	press(KEY_E)
	check(s.mode=="lift","tower unlocked")
	for j in 6:s.tick(1.)
	await shot("lift")
	for j in 4:s.tick(1.)
	check(s.mode=="roof" and game.pilot.position.y>145,"rooftop checkpoint")
	press(KEY_ESCAPE)
	s.screen.choose(1)
	check(s.mode=="street" and game.pilot.position.y<2. and s.items[3]==1,"return from roof to collect missing memories")
	visit(3)
	press(KEY_E)
	for j in 10:s.tick(1.)
	check(s.mode=="roof","take lift again")
	s.update_guards(.04)
	await shot("roof")
	at(Vector3(-5,145.68,-141.9),0,.2)
	press(KEY_E)
	check(s.mode=="signal","beacon activated")
	s.timer=2.
	s.tick(.03)
	await shot("shuttle")
	s.timer=.001
	s.tick(.02)
	check(s.mode=="boarding","shuttle pickup")
	s.timer=5.
	s.tick(.01)
	check(s.mode=="win" and s.menu=="won" and s.plot.decision==2,"public testimony ending")
	await shot("win")
	s.screen.choose(1)
	s.screen.choose(1)
	check(s.menu=="radio" and s.chapter()==0 and s.archive.count(true)==0 and s.pickups==0 and s.items==[0,0,0,0] and s.world.caches[38].visible,"new game clears story and restores memories")

func travel(x,z,do_sprint=false,tol=.23):
	var target=Vector3(x,game.pilot.position.y,z)
	var max_ticks=int(240*(2.+target.distance_to(game.pilot.position)/2.3))
	var success=false
	for i in max_ticks:
		if s.mode=="caught":break
		var to=target-game.pilot.position
		if to.length()<=tol:
			success=true
			break
		s.test_direction=to.normalized()
		s.sprint=do_sprint and not s.exhausted
		game.cam.rotation.y=atan2(-to.x,-to.z)
		await physics_frame
	s.test_direction=Vector3.ZERO
	s.sprint=false
	s.proximity()
	if not success:
		print("BLOCKED toward ",target," from ",game.pilot.position," ",game.pilot.last_hit," mode ",s.mode)
	return success

var timestamps=PackedInt64Array()
var min_scale=1.
func sample():
	timestamps.append(Time.get_ticks_usec())
	min_scale=minf(min_scale,root.scaling_3d_scale)

func benchmark():
	RenderingServer.frame_post_draw.disconnect(sample)
	var frames=timestamps.size()-1
	if frames<2:return
	var ms=PackedFloat64Array()
	var slow=0
	var bucket=0
	var low=frames
	var n=0
	for i in range(1,frames+1):
		var dt=(timestamps[i]-timestamps[i-1])/1000.
		ms.append(dt)
		if dt>1000./180:slow+=1
		if timestamps[i]-timestamps[0]>=(bucket+1)*1000000:
			low=mini(low,n)
			n=0
			bucket+=1
		n+=1
	ms.sort()
	var seconds=(timestamps[frames]-timestamps[0])*.000001
	print("Campaign ",root.size," scale >= ",min_scale,"  %d frames / %.2fs = %.1f FPS  min full second %d  P95 %.2f ms  P99 %.2f ms  max %.2f ms  over 5.56 ms %d"%[frames,seconds,frames/seconds,low,ms[int(.95*frames)],ms[int(.99*frames)],ms[-1],slow])

func explore(i):
	if s.plot.room!=i:
		print("door error ",i," alert ",s.alert," ",s.notice," inventory ",s.materials)
		return false
	var x=s.plot.interiors.position.x
	for row in [[-3.82,1.,0],[0,2],[5.86,3.91,2],[0,2.4],[0,-5.56],[3.2,-6.65,1],[0,-5.67],[0,5.57,3]]:
		if not await travel(x+row[0],row[1],true):return false
		if row.size()!=3:continue
		if s.plot.near!=row[2]:
			print("target missing ",i," at ",row," near ",s.plot.near)
			return false
		press(KEY_E)
		if s.menu=="choice":press(KEY_1+(0 if i==3 else s.plot.ANSWERS[i]))
		if s.menu=="radio":press(KEY_E)
		if s.mode=="lift":return i==3
	return s.plot.room<0 and s.plot.stage[i]==2

func walk():
	var measure="--measure" in OS.get_cmdline_user_args()
	if measure:
		s.open_menu("pause")
		for i in 240:await RenderingServer.frame_post_draw
		s.open_menu("")
		RenderingServer.frame_post_draw.connect(sample)
	var start=s.deaths
	var route=[
		[-8.8,37,5],[-6,33,6],[-9.05,30],[-9.05,25,7],[-8.9,21,0],
		[-9.04,42],[-7,56,33],[-8.9,70],[-8.82,94,60],[-8.8,70],
		[-29,70,43],[-36,70],[-36,49,46],[-36,32,47],[-36,1,44],[-36,-5.5,61],
		[-36,-12,48],[-36,-32,49],[-36,-47,50],[-36,-60],[-9,-60],[-8.75,-59.28],
		[8.84,-59.35],[9,-60],[36,-60],[36,-53,52],[36,-44,45],[36,-39,62],
		[36,-34,51],[36,-60],[8.6,-60,21],[8.76,-51,1],[1,-54],[-7.6,-54,20],
		[-9,-62],[-8.4,-68,22],[-6.2,-77,24],[-8.78,-85,2],[-8.85,-90,26],[-8.9,-95],
		[-8.55,-105,28],[-8.7,-112,30],[-9.1,-117],[-6,-125,3]]
	for row in route:
		if not await travel(row[0],row[1],true):
			check(false,"walk stage "+str(row))
			return
		if row.size()==3:
			check(s.nearest==row[2],"walk to "+str(row[2])+" nearest "+str(s.nearest))
			press(KEY_E)
			if row[2] in s.plot.IDS:
				var ok=await explore(s.plot.IDS.find(row[2]))
				check(ok,"explore "+str(row[2])+" stage "+str(s.plot.stage))
				if not ok:return
			if s.menu=="radio":press(KEY_E)
		for i in [0,3]:
			if s.can_make(i):s.craft(i)
		if (row[1] in [-59.28,-51,-68,-105,-125] or (row[0]==36 and row[1]==-60 and s.plot.stage[6]==2)) and s.cloak<=0.:
			if s.can_make(1) and not s.items[1]:s.craft(1)
			if s.items[1] and row[1]!=-125:s.use(1)
	print("before lift: ",s.materials,s.items," ",s.codes)
	check(s.mode=="lift","walk to lift")
	if s.mode!="lift":return
	while s.mode=="lift":await physics_frame
	check(await travel(-5,-142.7,true),"cross roof")
	press(KEY_E)
	if s.items[1]:s.use(1)
	while s.mode in ["signal","boarding"]:await physics_frame
	check(s.mode=="win" and s.deaths==start and s.plot.decision==0,"sealed manifest ending")
	if measure:benchmark()
	print("walk duration ",s.time," travelled ",s.traveled," m inventory ",s.materials,s.items)
