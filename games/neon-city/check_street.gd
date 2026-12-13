extends SceneTree
# Headless geometry checks use the actual city, traffic models and mission props.
# --listen adds an independent real-time mixer check with silent output.
const Route=preload("res://traffic_path.gd")
var game
var story
var total=0
var failed=0
var args=OS.get_cmdline_user_args()

func _initialize():
	if not "--escape-check" in args:
		quit(1)
		return
	call_deferred("run")

func check(ok,label):
	total+=1
	if not ok:failed+=1
	print("PASS " if ok else "FAIL ",label)

func run():
	game=load("res://city.tscn").instantiate()
	root.add_child(game)
	story=game.story
	await physics_frame
	await physics_frame
	var snd:AudioStreamWAV=game.sound.stream
	check(snd.loop_mode==AudioStreamWAV.LOOP_FORWARD and snd.loop_end+1>=snd.mix_rate*12,"full track loops")
	if "--listen" in args:await audio_test()
	if "--views" in args:await views()
	if "--listen" not in args and "--views" not in args:
		rails()
		traffic()
	print("Street checks ",total-failed,"/",total)
	quit(1 if failed else 0)

func rails():
	var pilot=game.pilot
	for side in [-1,1]:
		pilot.teleport(Vector3(0.,1.68,side*127.))
		pilot.sweep(Vector3(0.,0.,side*10.))
		check(absf(pilot.position.z)<131.2 and absf(pilot.position.z)>130.6,"turnaround guardrail")
		for z in [11.6,34.8,-46.4]:
			pilot.teleport(Vector3(side*9.,1.68,z))
			pilot.sweep(Vector3(side*7.,0,0))
			check(absf(pilot.position.x)<9.9 and absf(pilot.position.x)>9.6,"rail blocks side %d z %.1f"%[side,z])
		pilot.teleport(Vector3(side*9.,1.68,33.))
		pilot.sweep(Vector3(side*3.,0,2.2))
		check(absf(pilot.position.x)<9.9 and pilot.position.z>35.,"angled slide on rail")
		pilot.teleport(Vector3(side*11.7,1.68,34.8))
		pilot.sweep(Vector3(side*-3.,0,0))
		check(absf(pilot.position.x)>10.73,"rail collision from pavement")
		pilot.teleport(Vector3(side*9.,3.1,34.8))
		pilot.sweep(Vector3(side*2.6,0,0))
		check(absf(pilot.position.x)>11.3,"free flight clears top of rail")

func traffic():
	var space=game.get_world_3d().direct_space_state
	var query=PhysicsShapeQueryParameters3D.new()
	query.collision_mask=1
	var probes=0
	for i in range(1,game.routes.size()):
		var route=game.routes[i]
		var def=game.data.parts[i]
		var bounds=game.models[int(def.model)].get_aabb()
		var hull=BoxShape3D.new()
		hull.size=bounds.size*def.scale
		query.shape=hull
		var center=bounds.get_center()*def.scale
		var prev
		var before
		var turns=0
		var worst=0.
		var angle=0.
		var overlap=""
		var count=ceili(route.period*30.) if route.period else 60
		for frame in range(count+1):
			var t=float(frame)/30.
			route.sample(t,true)
			var basis=Basis.from_euler(Vector3(0,route.yaw,route.bank))
			var pos=route.position
			if frame>0:
				worst=maxf(worst,pos.distance_to(prev))
				angle=maxf(angle,absf(angle_difference(before,route.yaw)))
			prev=pos
			before=route.yaw
			if frame%2!=0:continue
			# Test the full rendered hull, including both ends of each train.
			query.transform=Transform3D(basis,pos+basis*center)
			probes+=1
			if overlap=="" and not space.intersect_shape(query,1).is_empty():
				overlap=" blocked at "+str(pos)+" t "+str(t)
			if route.kind==Route.Kind.BOULEVARD:
				route.sample(t,false)
				query.transform=Transform3D(basis,route.position+basis*center)
				probes+=1
				if overlap=="" and not space.intersect_shape(query,1).is_empty():
					overlap=" low lane blocked at "+str(route.position)+" t "+str(t)
			if route.kind==Route.Kind.RAIL and absf(pos.x)>64.49:turns+=1
		check(worst<.55 and angle<.08 and overlap=="" and (route.kind!=Route.Kind.RAIL or turns>90),"vehicle %d, max step %.3f m, yaw %.3f"%[i,worst,angle]+overlap)
	print("Hull samples ",probes)
	var sync=true
	for time in [0.,4.,12.2,18.,26.,42.5]:
		game.elapsed=time
		game.update_traffic(true,true)
		for i in range(1,game.routes.size()):
			var obj=game.district.get_child(i)
			var body=game.pilot.traffic[i-1]
			if not obj.position.is_equal_approx(body.position) or not obj.basis.orthonormalized().is_equal_approx(body.basis):sync=false
			if i in game.footprints and absf(angle_difference(game.footprints[i].rotation.y,obj.rotation.y))>.001:sync=false
	check(sync,"mesh, light pool and collision rotate together")

func wait_audio(seconds):
	var until=Time.get_ticks_usec()+int(seconds*1e6)
	while Time.get_ticks_usec()<until:await process_frame

func mixer_peak(capture:AudioEffectCapture):
	var available=capture.get_frames_available()
	if not available:return -1.
	var buf=capture.get_buffer(available)
	var peak=0.
	for v in buf:peak=maxf(peak,absf(v.x))
	return peak

func audio_test():
	# Observe the actual mixer before a test-only bus attenuates the output.
	AudioServer.add_bus()
	var idx=AudioServer.bus_count-1
	AudioServer.set_bus_name(idx,"CheckAmbience")
	var capture=AudioEffectCapture.new()
	capture.buffer_length=.6
	AudioServer.add_bus_effect(idx,capture)
	AudioServer.set_bus_volume_db(idx,-80.)
	var player=game.sound
	player.bus="CheckAmbience"
	player.play()
	await wait_audio(.64)
	var playback=player.get_stream_playback()
	var first=player.get_playback_position()
	check(mixer_peak(capture)>.02 and first>.2,"background is audible")
	story.open_menu("pause")
	story.screen.choose(50)
	await wait_audio(.22)
	capture.clear_buffer()
	await wait_audio(.17)
	var silent=mixer_peak(capture)
	check(silent>=0. and silent<.0001 and game.muted and player.playing and player.get_playback_position()>first,"mute fades to silence without rewinding")
	story.roam()
	check(game.muted and game.hud.speaker.text=="取消静音","roam respects mute")
	game.hud.speaker.pressed.emit()
	await wait_audio(.3)
	check(not game.muted and player.get_stream_playback()==playback and mixer_peak(capture)>.02,"speaker resumes the same audio stream")
	story.resume()
	for j in 8:
		var e=InputEventKey.new()
		e.keycode=KEY_M
		e.pressed=true
		root.push_input(e)
		e.pressed=false
		root.push_input(e)
		await wait_audio(.022)
	await wait_audio(.22)
	check(not game.muted and player.get_stream_playback()==playback and player.volume_linear>.99,"rapid mute key toggles do not reset playback")
	var low=1.
	var loops=0
	var prev=player.get_playback_position()
	for i in 112:
		await wait_audio(.112)
		var current=player.get_playback_position()
		if current<prev-.5:loops+=1
		prev=current
		low=minf(low,mixer_peak(capture))
	print("Audio wraps ",loops," minimum block peak ",low," final playhead ",prev)
	check(loops>0 and low>.001 and player.playing and player.get_stream_playback()==playback,"uninterrupted audio through the 12-second seam")

	# Let the mixer release the WAV playback before destroying its test bus.
	player.stop()
	playback=null
	player.bus="Master"
	await wait_audio(.16)
	AudioServer.remove_bus_effect(idx,0)
	AudioServer.remove_bus(idx)
	await wait_audio(.12)

func views():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://artifacts"))
	story.open_menu("pause")
	story.screen.hide()
	for row in [["turn",5,Vector3(6,10,-111),Vector3(0,4,-121)],["terminal",27,Vector3(33,16,-52.93),Vector3(66,11,-56)],["platform",27,Vector3(60,14,-60),Vector3(75,11,-56)],["south",-5,Vector3(-7,9,111),Vector3(0,3,123)],["fence",0,Vector3(7.5,1.68,39),Vector3(10.3,1.,34.8)],["sky",17,Vector3(64,40,62),Vector3(69,34,73)]]:
		if row[1]!=0:
			var route=game.routes[abs(row[1])]
			game.elapsed=fposmod(route.travel+route.turn*.5-route.offset+(route.period*.5 if row[1]<0 else 0.),route.period)
			game.update_traffic(true,true)
		game.cam.position=row[2]
		game.cam.look_at(row[3])
		assert(game.cam.position.is_equal_approx(row[2]))
		for frame in 10:await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		check(img.save_png("res://artifacts/street-"+row[0]+".png")==OK,row[0])
