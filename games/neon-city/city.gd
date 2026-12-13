extends Node3D

const CAR_VIEWS=[[-3.5,2.57,19.37,-.21,.58],[-3.14,2.06,10.65,-.15,2.375]]
const STARTS = [0.,1.,4.,16.]
const TrafficPath=preload("res://traffic_path.gd")
const WORLD = preload("res://assets/scene.json")
@onready var cam:Camera3D=$Navigator
@onready var district=$District
var data = WORLD.data
var mirror=SubViewport.new()
var reflected=Camera3D.new()
var road=ShaderMaterial.new()
var rain=MeshInstance3D.new()
var post=ShaderMaterial.new()
var hud=preload("res://hud.gd").new()
var sandbox_only=false
var story
var pilot=preload("res://flight.gd").new()
var wheel=Vector3.ZERO
var capture_mode=false
var max_route_error=0.
var speed=10.
var index=0
var touring=false
var progress=0.
var elapsed=0.
var drag=false
var quality=0
var slow=0
var fast=0
var timer=0.
var verify=false
var frames=0
var bench_seconds=20.
var sync_test=false
var bench_warmup=0
var bucket=0
var second_frames=0
var samples=[]
var rt_requested=false
var tracer
var rt_on=false
var rt_image:Texture2DRD
var rt_paint:Texture2DRD
var vehicle_material:ShaderMaterial
var bench_start=0
var bench_frames=0
var bench_low=100.
const FAR_OFFSET=6 # 0 district, 1-5 detailed cars, 6 train, 7-11 distant cars
var models=[]
var footprints={}
var routes=[null]
var intervals=[]
var gpu_ms=[]
var prev_us=0
var shading=MeshInstance3D.new()
var steam=Node3D.new()
var sound=AudioStreamPlayer.new()
var muted=false
var volume_fade:Tween

func _ready():
	verify="--verify" in OS.get_cmdline_user_args()
	if "--long" in OS.get_cmdline_user_args():bench_seconds=60.
	if "--short" in OS.get_cmdline_user_args():bench_seconds=8.
	sync_test="--live" not in OS.get_cmdline_user_args()
	rt_requested="--rt" in OS.get_cmdline_user_args()
	if rt_requested and not RenderingServer.get_rendering_device():rt_requested=false
	Engine.physics_ticks_per_second=240
	Engine.max_physics_steps_per_frame=24
	Engine.max_fps=120 if rt_requested else 240
	if "--uncapped" in OS.get_cmdline_user_args():Engine.max_fps=0
	print("Display refresh: ",DisplayServer.screen_get_refresh_rate()," Hz, engine limit ",Engine.max_fps)
	if verify:RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.radiance_size=Sky.RADIANCE_SIZE_256 if RenderingServer.get_rendering_device() else Sky.RADIANCE_SIZE_32
	env.sky.process_mode=Sky.PROCESS_MODE_REALTIME
	var sky=ShaderMaterial.new()
	sky.shader=preload("res://shaders/sky.gdshader")
	sky.set_shader_parameter("noise_tex",preload("res://assets/noise.png"))
	env.sky.sky_material=sky
	get_world_3d().environment=env
	mirror.transparent_bg=false
	mirror.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	mirror.world_3d=get_world_3d()
	add_child(mirror)
	mirror.add_child(reflected)
	reflected.current=true
	reflected.cull_mask=1
	reflected.near=cam.near
	reflected.far=cam.far
	reflected.fov=cam.fov
	var floor_mesh=MeshInstance3D.new()
	floor_mesh.name="Rainwater"
	floor_mesh.mesh=PlaneMesh.new()
	floor_mesh.mesh.size=Vector2(840,840)
	floor_mesh.layers=2
	road.shader=preload("res://shaders/road.gdshader")
	road.set_shader_parameter("reflection",mirror.get_texture())
	road.set_shader_parameter("turnaround",Vector2(TrafficPath.NORTH,TrafficPath.SOUTH))
	road.set_shader_parameter("noise_tex",preload("res://assets/noise.png"))
	floor_mesh.material_override=road
	add_child(floor_mesh)
	make_rain()
	make_shading()
	make_steam()
	var surface=ColorRect.new()
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	post.shader=preload("res://shaders/finish.gdshader")
	surface.material=post
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sound)
	var ambience:AudioStreamWAV=preload("res://assets/ambience.wav")
	# Also handle older local import caches that disabled looping.
	if ambience.loop_mode!=AudioStreamWAV.LOOP_FORWARD or ambience.loop_end<=0:
		ambience=ambience.duplicate()
		ambience.loop_begin=0
		ambience.loop_end=roundi(ambience.get_length()*ambience.mix_rate)
		ambience.loop_mode=AudioStreamWAV.LOOP_FORWARD
	sound.stream=ambience
	if not (sandbox_only or verify or "--probe" in OS.get_cmdline_user_args() or "--escape-check" in OS.get_cmdline_user_args()):
		sound.play()
	add_child(hud)
	hud.setup(self)
	get_viewport().size_changed.connect(fit)
	fit()
	setup_traffic()
	pilot.name="Pilot"
	add_child(pilot)
	pilot.setup(data.parts)
	print("Collision enabled: ",pilot.traffic.size()," traffic bodies at ",Engine.physics_ticks_per_second," Hz")
	if rt_requested and RenderingServer.get_rendering_device():
		vehicle_material=district.get_child(1).get_surface_override_material(0).duplicate()
		for i in range(1,district.get_child_count()):
			district.get_child(i).set_surface_override_material(0,vehicle_material)
		tracer=preload("res://rt_street.gd").new()
		tracer.prepare(models,data.parts)
	goto_spot(0)
	if "--probe" in OS.get_cmdline_user_args():
		capture_mode=true
		capture_probe()
	elif ResourceLoader.exists("res://assets/probe.png"):
		var atlas=load("res://assets/probe.png")
		if vehicle_material:vehicle_material.set_shader_parameter("env_atlas",atlas)
		for i in [0,1]:
			var mat=district.get_child(0).get_surface_override_material(i)
			mat.set_shader_parameter("env_atlas",atlas)

	if not sandbox_only and not verify and not capture_mode and "--roam" not in OS.get_cmdline_user_args():
		story=preload("res://escape.gd").new()
		add_child(story)
		story.setup(self,"--escape-check" in OS.get_cmdline_user_args())
	if not capture_mode:update_traffic(story!=null,true)

# Six 90-degree views, packed in two rows. Exclude traffic and precipitation.
func capture_probe():
	hud.hide()
	rain.hide()
	steam.hide()
	for i in range(1,district.get_child_count()):district.get_child(i).hide()
	for plane in footprints.values():plane.hide()
	cam.position=Vector3(-2,3.5,16)
	cam.fov=90
	reflected.fov=90
	var side=get_window().size.x
	var atlas=Image.create(side*3,side*2,false,Image.FORMAT_RGB8)
	var dirs=[Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]
	for j in 6:
		var up=Vector3.BACK*dirs[j].y if j in [2,3] else Vector3.UP
		cam.look_at(cam.position+dirs[j],up)
		for k in 3:await RenderingServer.frame_post_draw
		var img=get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		atlas.blit_rect(img,Rect2i(0,0,side,side),Vector2i(j%3,j/3)*side)
	get_tree().quit(atlas.save_png("res://assets/probe.png"))

func setup_traffic():
	for i in 12:models.append(load("res://assets/model%d.res"%i))
	for i in range(1,6):
		assert(models[i+FAR_OFFSET].get_aabb().size.distance_to(models[i].get_aabb().size)<.65)
	var plane=PlaneMesh.new()
	plane.size=Vector2(6.8,9.)
	var materials={}
	for i in range(1,data.parts.size()):
		var part=data.parts[i]
		routes.append(TrafficPath.new(part))
		if part.model>=6 or part.p[1]>3.:continue
		var id=int(part.model)
		if not materials.has(id):
			var mat=ShaderMaterial.new()
			mat.shader=preload("res://shaders/contact.gdshader")
			mat.set_shader_parameter("engine", [Color("20daff"),Color("ff9236"),Color("48bfff"),Color("ff2879"),Color("b591ff")][id-1])
			materials[id]=mat
		var pool=MeshInstance3D.new()
		pool.layers=2
		pool.mesh=plane
		pool.material_override=materials[id]
		pool.rotation.y=part.yaw
		pool.scale=Vector3.ONE*part.scale
		pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pool)
		footprints[i]=pool

func make_steam():
	var sheet=QuadMesh.new()
	sheet.size=Vector2(.78,1.05)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://shaders/steam.gdshader")
	mat.set_shader_parameter("vapor",preload("res://assets/noise.png"))
	sheet.material=mat
	add_child(steam)
	for z in [17.,8.96,.95,-15.23]:
		for i in [0,2,5]:
			var plume=MeshInstance3D.new()
			plume.mesh=sheet
			plume.position=Vector3(-11.62,2.03,z-(i-2.5)*1.08)
			plume.layers=2
			plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			steam.add_child(plume)

func make_shading():
	# Contact shadows from opaque scene depth. Only render in the main camera.
	var screen=QuadMesh.new()
	screen.size=Vector2(2,2)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://shaders/contact_ao.gdshader")
	mat.render_priority=-110
	shading.mesh=screen
	shading.material_override=mat
	shading.layers=2
	shading.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shading.extra_cull_margin=900.
	cam.add_child(shading)

func make_rain():
	var v=PackedVector3Array()
	var uv=PackedVector2Array()
	var rng=RandomNumberGenerator.new()
	rng.seed=2089
	for i in 4700:
		var p=Vector3(rng.randf()*48,rng.randf()*32,rng.randf()*48)
		v.append(p)
		v.append(p)
		uv.append(Vector2.ZERO)
		uv.append(Vector2(0,rng.randf_range(.13,.48)))
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_TEX_UV]=uv
	rain.mesh=ArrayMesh.new()
	rain.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES,a)
	rain.extra_cull_margin=400.
	rain.layers=2
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://shaders/rain.gdshader")
	rain.material_override=mat
	add_child(rain)

func fit():
	var size=Vector2(get_window().size).max(Vector2(2,2))
	var limit=[2260000.,4200000.,730000.][quality]
	get_viewport().scaling_3d_scale=minf(1.,sqrt(limit/(size.x*size.y)))
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED if quality==2 else Viewport.MSAA_4X
	shading.visible=quality!=2
	steam.visible=quality!=2
	post.set_shader_parameter("smooth_edges",quality==2)
	mirror.size=Vector2i(size*get_viewport().scaling_3d_scale*[.6,.8,.30][quality])
	slow=0
	fast=0

func pose(p):
	wheel=Vector3.ZERO
	pilot.teleport(Vector3(p[0],p[1],p[2]))
	cam.position=pilot.position
	cam.rotation=Vector3(p[3],p[4],0.)

func goto_spot(i):
	touring=false
	index=posmod(i,4)
	progress=STARTS[index]
	pose(data.spots[index].slice(1))
	hud.refresh()

func view_car(i):
	goto_spot(1)
	pose(CAR_VIEWS[i])

func cruise():
	touring=not touring
	if touring:
		var p=path_pose()
		if pilot.position.distance_to(Vector3(p[0],p[1],p[2]))>1.:pose(p)
	hud.refresh()

func point(i:int,axis:int):
	var n=data.route.size()
	return data.route[posmod(i,n)][axis]-(floor(float(i)/n)*TAU if axis==4 else 0.)

func path_pose():
	var i=int(progress)
	var p=[]
	for k in 5:
		p.append(cubic_interpolate(point(i,k),point(i+1,k),point(i-1,k),point(i+2,k),progress-i))
	return p

func follow(dt):
	progress=fposmod(progress+dt*speed/49.,data.route.size())
	var p=path_pose()
	var desired=Vector3(p[0],p[1],p[2])
	pilot.advance((desired-pilot.position).limit_length(dt*maxf(28.,speed*2.4)),dt)
	cam.rotation=Vector3(p[3],p[4],0.)
	if bench_start>0:max_route_error=maxf(max_route_error,desired.distance_to(pilot.position))
	var sector=0 if progress<.6 else 1 if progress<2.6 else 2 if progress<6.3 else 3 if progress<12.5 else 0 if progress<14.1 else 3 if progress<17.9 else 0
	if index!=sector:
		index=sector
		hud.refresh()

func fly(v):
	if touring:cruise()
	pilot.sweep(v)
	cam.position=pilot.position

func turn(v):
	if touring:cruise()
	cam.rotation.x=clampf(cam.rotation.x+v.y,-1.49,1.49)
	cam.rotation.y+=v.x

func _unhandled_input(e):
	if story:
		if story.active:
			story.handle(e)
			return
		if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F2:
			story.resume()
			return
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:drag=e.pressed
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if touring:cruise()
			wheel+=cam.basis.z*(-2.2 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 2.2)
	if e is InputEventMouseMotion and drag:
		turn(-e.relative*.0034)
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_1,KEY_2,KEY_3,KEY_4:goto_spot(e.keycode-KEY_1)
			KEY_5,KEY_6:view_car(e.keycode-KEY_5)
			KEY_SPACE:cruise()
			KEY_R:goto_spot(index)
			KEY_F:fullscreen()
			KEY_H:hud.visible=not hud.visible
			KEY_T:
				if tracer and not tracer.failed:
					request_trace(not rt_requested)
					hud.message("硬件光追已开启" if rt_requested else "已切回镜面反射")
			KEY_M:audio()
			KEY_P:photo()
			KEY_ESCAPE:
				if hud.panel.visible:hud.panel.hide()
				elif not hud.visible:hud.show()
				elif touring:cruise()
				elif get_window().mode==Window.MODE_FULLSCREEN:fullscreen()
				else:get_tree().quit()

func _input(e):
	if e is InputEventMouseButton and not e.pressed:drag=false

func fullscreen():
	get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func audio():
	# A muted track keeps its playback cursor. Never restart the loop on M.
	muted=not muted
	if volume_fade:volume_fade.kill()
	volume_fade=create_tween()
	volume_fade.tween_property(sound,"volume_linear",0.0 if muted else 1.0,.045)
	if muted and story:story.radio.stop()
	hud.refresh_sound()

func photo():
	hud.hide()
	await RenderingServer.frame_post_draw
	var img=get_viewport().get_texture().get_image()
	var path=OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("NeonCity-"+Time.get_datetime_string_from_system().replace(":","-")+".png")
	var err=img.save_png(path)
	hud.show()
	hud.message("已保存到图片文件夹" if err==OK else "无法写入图片文件夹")

func key(k):
	return float(Input.is_physical_key_pressed(k))

func _exit_tree():
	if tracer:
		if rt_image:rt_image.texture_rd_rid=RID()
		if rt_paint:rt_paint.texture_rd_rid=RID()
		RenderingServer.call_on_render_thread(tracer.release)

func request_trace(on):
	if not tracer or tracer.failed:return
	rt_requested=on
	if not on:toggle_trace(false)

func toggle_trace(on):
	rt_on=on
	if on and not rt_image:
		rt_image=Texture2DRD.new()
		rt_image.texture_rd_rid=tracer.output
		rt_paint=Texture2DRD.new()
		rt_paint.texture_rd_rid=tracer.glossy
		vehicle_material.set_shader_parameter("paint_rt",rt_paint)
	vehicle_material.set_shader_parameter("vehicle_rt",on)
	road.set_shader_parameter("traced",on)
	road.set_shader_parameter("reflection",rt_image if on else mirror.get_texture())
	mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED if on else SubViewport.UPDATE_ALWAYS
	print("RT active=",on)

func update_traffic(escape:bool,initial=false):
	for i in range(1,data.parts.size()):
		var part=data.parts[i]
		var obj=district.get_child(i)
		var route=routes[i]
		route.sample(elapsed,escape)
		obj.position=route.position
		obj.rotation=Vector3(0.,route.yaw,route.bank)
		pilot.sync_vehicle(i,route.position,obj.rotation,initial)
		if part.model<6:
			var distance=cam.position.distance_squared_to(obj.position)
			var id=int(part.model)
			var cutoff=2304. if obj.mesh==models[id] else 1764.
			var target=models[id+(FAR_OFFSET if distance>cutoff else 0)]
			if obj.mesh!=target:obj.mesh=target
			if i in footprints:
				footprints[i].position=Vector3(route.position.x,.016,route.position.z)
				footprints[i].rotation.y=route.yaw

func _physics_process(dt):
	if capture_mode:return
	var escape=story!=null and story.active
	if escape and story.menu!="":return
	if escape and story.plot.room>=0:
		story.tick(dt)
		return
	elapsed+=dt
	update_traffic(escape)
	if escape:
		story.tick(dt)
		return
	var movement=wheel
	wheel=Vector3.ZERO
	if not hud.panel.visible and not verify:
		var v=Vector3(key(KEY_D)-key(KEY_A),key(KEY_E)-key(KEY_Q),key(KEY_S)-key(KEY_W))
		if v.length()>0:
			if touring:cruise()
			movement+=v.normalized().rotated(Vector3.UP,cam.rotation.y)*dt*speed*(2.4 if key(KEY_SHIFT) else 1.)
		var look=Vector2(key(KEY_LEFT)-key(KEY_RIGHT),key(KEY_UP)-key(KEY_DOWN))
		if look.length()>0:turn(look*dt*1.4)
	if touring:follow(dt)
	else:pilot.advance(movement,dt)
	cam.position=pilot.position

func _process(delta):
	if tracer:
		if tracer.failed:
			if rt_on:toggle_trace(false)
			if rt_requested:
				rt_requested=false
				hud.message("硬件光追不可用，已恢复镜面反射")
		elif tracer.ready and rt_requested:
			if not rt_on:toggle_trace(true)
			tracer.update(cam,district)
	reflected.position=cam.position*Vector3(1,-1,1)
	reflected.rotation=cam.rotation*Vector3(-1,1,1)
	timer+=delta
	if timer>=1.:
		timer=0.
		var fps=Engine.get_frames_per_second()
		hud.readout(fps)
		if quality==0 and elapsed>2. and (not verify or (bench_start>0 and not sync_test)):
			slow=slow+1 if fps<(114 if tracer else 188) else 0
			fast=fast+1 if fps>=(119 if tracer else 214) else 0
			var vp=get_viewport()
			if slow>=2:
				if vp.msaa_3d==Viewport.MSAA_4X:
					vp.msaa_3d=Viewport.MSAA_2X
					slow=0
				else:
					vp.scaling_3d_scale=maxf(vp.scaling_3d_scale*.86,minf(.51,vp.scaling_3d_scale))
				slow=0
			if fast>=9:
				var sz=get_window().size
				var cap=minf(1.,sqrt(2260000./maxi(1,sz.x*sz.y)))
				if vp.scaling_3d_scale>=cap-.001:vp.msaa_3d=Viewport.MSAA_4X
				else:vp.scaling_3d_scale=minf(vp.scaling_3d_scale*1.06,cap)
				fast=0
	if story and story.active:
		story.screen.queue_redraw()
	else:hud.compass.queue_redraw()
	if verify:check_game()

func check_game():
	frames+=1
	if frames in [35,55,75,95,140,160,180,200,220,240]:
		await RenderingServer.frame_post_draw
		var root=ProjectSettings.globalize_path("res://artifacts/")
		DirAccess.make_dir_recursive_absolute(root)
		get_viewport().get_texture().get_image().save_png(root+"game%d.png"%frames)
		if rt_on and frames in [160,200]:rt_image.get_image().save_png(root+"trace%d.png"%frames)
		if rt_on and frames in [160,220]:rt_paint.get_image().save_png(root+"paint%d.png"%frames)
		print("Frame ",frames," FPS ",Engine.get_frames_per_second(),"  ",cam.position)
		if frames<95:goto_spot(index+1)
		elif frames==95:
			goto_spot(0)
			hud.panel.show()
		elif frames==140:
			hud.panel.hide()
			audio()
			assert(muted)
			audio()
			assert(not muted)
			hud.weather(false)
			assert(not rain.visible)
			hud.weather(true)
			fly(Vector3(0,1,-2))
			assert(is_equal_approx(cam.position.y,6.2))
			hud.hide()
			if rt_on:
				request_trace(false)
				assert(not rt_on)
				request_trace(true)
			view_car(0)
		elif frames==160:
			pose([-8.62,1.88,20.87,.076,.552])
		elif frames==180:
			goto_spot(0)
		elif frames==200:
			view_car(1)
		elif frames==220:
			hud.show()
			goto_spot(0)
			speed=data.route.size()*49./bench_seconds
			cruise()
		else:
			bench_warmup=Time.get_ticks_usec()
	if frames>240 and bench_warmup>0:
		await RenderingServer.frame_post_draw
		if sync_test:
			var image=get_viewport().get_texture().get_image()
			assert(image.get_width()==get_window().size.x)
		if bench_start==0:
			if Time.get_ticks_usec()-bench_warmup<2000000:return
			progress=0
			pose(path_pose())
			bench_start=Time.get_ticks_usec()
			prev_us=bench_start
			if tracer:tracer.traced_frames=0
			print("HW RT=",rt_on," readback=",sync_test," MSAA=",get_viewport().msaa_3d)
			return
		bench_low=minf(bench_low,get_viewport().scaling_3d_scale)
		bench_frames+=1
		var now=Time.get_ticks_usec()
		gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
		intervals.append((now-prev_us)*.001)
		prev_us=now
		var duration=(now-bench_start)/1000000.
		second_frames+=1
		if int(duration)>bucket:
			samples.append(second_frames)
			bucket+=1
			second_frames=0
		if duration>=bench_seconds:
			if tracer:print("RT dispatch count=",tracer.traced_frames)
			print("End MSAA=",get_viewport().msaa_3d," mirror=",mirror.size)
			print("Maximum cruise deviation (m)=",max_route_error," contact count=",pilot.contacts)
			print("One-second FPS: ",samples," low=",samples.min())
			intervals.sort()
			gpu_ms.sort()
			print("Viewport GPU ms p50=",gpu_ms[int(.50*bench_frames)]," p99=",gpu_ms[int(.99*bench_frames)])
			print("Over 5.56ms=",bench_frames-intervals.bsearch(1000./180.)," out of ",bench_frames)
			print("Frame times ms p95=",intervals[int(.95*bench_frames)]," p99=",intervals[int(.99*bench_frames)]," max=",intervals.back()," over 16.67ms=",bench_frames-intervals.bsearch(1000./60.)," progress=",progress)
			print("Cruise benchmark: ",bench_frames," frames / ",duration," seconds = ",snappedf(bench_frames/duration,.1)," FPS, min scale ",bench_low," at ",get_window().size)
			verify=false
			get_tree().quit()
