extends SceneTree
var s
var p
var game
var count=0
var failed=0
var shots=false
func _initialize():
	if not "--escape-check" in OS.get_cmdline_user_args():
		quit(1)
		return
	shots="--shots" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://artifacts"))
	call_deferred("run")
func check(ok,label):
	count+=1
	if not ok:failed+=1
	print("PASS " if ok else "FAIL ",label)
func shot(id):
	if not shots:return
	for j in 7:await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png("res://artifacts/district-"+str(id)+".png")!=OK:failed+=1
func key(k=KEY_E):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	root.push_input(e)
	e.pressed=false
	root.push_input(e)
func at(pos):
	game.pilot.teleport(pos)
	game.cam.position=game.pilot.position
	s.proximity()
func inside(pos):
	at(p.interiors.position+Vector3(pos.x,1.68,pos.y))
func run():
	game=load("res://city.tscn").instantiate()
	root.add_child(game)
	s=game.story
	p=s.plot
	await physics_frame
	await physics_frame
	key()
	key(KEY_TAB)
	await shot("map")
	key(KEY_TAB)
	key(KEY_J)
	await shot("journal")
	key(KEY_J)
	s.save_path="res://artifacts/chapters-%d.json"%OS.get_process_id()
	s.auto_save=true
	for i in [0,1,4,6,5,2,1,3]:
		at(p.point(i)+Vector3.UP*1.68)
		check(s.nearest==p.IDS[i],"door "+str(i))
		key()
		check(p.room==i and game.cam.cull_mask==4,"inside "+str(i))
		if p.room!=i:break
		await physics_frame
		await physics_frame
		await shot(i)
		inside(Vector2(-4.,1.))
		check(p.near==0,"reach field clue "+str(i))
		key()
		if i==1 and p.stage[6]==0:
			check(p.stage[i]==0 and s.menu=="","missing documents")
			key(KEY_ESCAPE)
			s.screen.choose(1)
			continue
		check(s.menu=="radio" and p.stage[i]==1,"read clue "+str(i))
		key()
		inside(Vector2(5.86,3.89))
		key()
		check(p.notes[i] and s.menu=="radio","note "+str(i))
		key()
		if i==4:
			var before=s.materials.duplicate()
			p.leave(false)
			p.reset_progress()
			check(s.restore() and p.stage[4]==1 and p.notes[4] and p.saved_room==4,"restore mid-room")
			p.begin(4,true)
			inside(Vector2(5.86,3.89))
			key()
			key()
			check(before==s.materials,"note reward once")
		inside(Vector2(3.2,-6.65))
		key()
		if i!=0:
			check(s.menu=="choice","console "+str(i))
			if i==4:await shot("puzzle")
			if i==3:
				await shot("choice")
				key(KEY_3)
				check(p.decision==-1 and s.menu=="choice","third ending needs recordings")
				key(KEY_2)
				check(s.mode=="lift" and p.decision==1 and p.room<0,"personal delivery ending")
				break
			key(KEY_1+1-p.ANSWERS[i])
			check(s.menu=="choice" and p.stage[i]==1,"wrong answer is recoverable "+str(i))
			key(KEY_1+p.ANSWERS[i])
		check(s.menu=="radio" and p.stage[i]==2,"completed "+str(i))
		key()
		inside(Vector2(0,5.52))
		key()
		check(p.room==-1 and s.mode=="street" and game.cam.cull_mask!=4,"street restored "+str(i))
		if i==0:
			s.materials=[8,8,8]
			s.craft(0)
		if s.can_make(3):s.craft(3)
		if i==5:
			key(KEY_J)
			s.screen.choose(2)
			await shot("journal2")
			key(KEY_J)
	check(p.stage.count(2)==7 and p.notes.count(true)==7,"seven district chapters and letters")
	key()
	for j in 10:s.tick(1.)
	at(Vector3(-5,145.68,-143))
	key()
	s.tick(8.1)
	s.tick(5.1)
	check(s.menu=="won" and p.decision==1,"personal delivery outcome")
	await shot("ending")
	s.auto_save=false
	s.mode="street"
	s.checkpoint=2
	p.import_state({})
	check(p.stage==[2,2,2,0,2,2,2] and p.decision<0,"migrate old coordinates")
	s.restart()
	check(p.stage.count(0)==7 and p.notes.count(true)==0 and p.decision<0,"clean restart")
	print("District checks ",count-failed,"/",count)
	quit(1 if failed else 0)
