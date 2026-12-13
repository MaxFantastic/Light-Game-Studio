extends Node3D
## Entry point: builds the arena, player, weapon, effects, view model and HUD.
## Command line flags (after --): --selftest, --autoplay

var arena: Arena
var player: FpsPlayer
var weapon: Weapon
var effects: Effects
var view_model: ViewModel
var hud: Hud
var inventory: InventoryPanel
var sfx: Sfx

var _selftest := false
var _autoplay := false
var _sparkdemo := false
var _paused := false
var _artifacts_dir := ""


func _ready() -> void:
	_parse_args()
	# Screenshots live inside the project by default, so a clone is self-contained;
	# BLOCKFALL_ARTIFACTS lets a wrapper script redirect them elsewhere.
	var base := ProjectSettings.globalize_path("res://").rstrip("/")
	var override_dir := OS.get_environment("BLOCKFALL_ARTIFACTS")
	_artifacts_dir = override_dir if override_dir != "" else base.path_join("artifacts")

	_build_environment()

	arena = Arena.new()
	arena.name = "Arena"
	add_child(arena)

	player = FpsPlayer.new()
	player.name = "Player"
	player.position = arena.spawn_point
	player.spawn_point = arena.spawn_point
	add_child(player)

	effects = Effects.new()
	effects.name = "Effects"
	add_child(effects)

	sfx = Sfx.new()
	sfx.name = "Sfx"
	add_child(sfx)

	weapon = Weapon.new()
	weapon.name = "Weapon"
	add_child(weapon)
	weapon.setup(player, effects)
	weapon.sfx = sfx
	effects.sfx = sfx
	player.footstep.connect(sfx.play_footstep)
	player.landed.connect(sfx.play_land)
	weapon.hit_confirmed.connect(sfx.play_hitmarker)

	view_model = ViewModel.new()
	view_model.name = "ViewModel"
	add_child(view_model)
	view_model.setup(weapon, player, effects)

	hud = Hud.new()
	hud.name = "Hud"
	add_child(hud)
	hud.setup(weapon, player)
	hud.set_paused_text("")
	weapon.hit_confirmed.connect(hud.flash_hit)
	for target in arena.targets:
		target.destroyed.connect(hud.on_enemy_killed)

	inventory = InventoryPanel.new()
	inventory.name = "Inventory"
	add_child(inventory)
	inventory.setup(weapon, player)

	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	print("[main] ready  arena_targets=%d" % arena.targets.size())

	if _selftest:
		_watchdog(90.0)
		_run_selftest()
	elif _autoplay:
		_watchdog(90.0)
		if _sparkdemo:
			_run_sparkdemo()
		else:
			_run_autoplay()


func _watchdog(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout
	push_error("[watchdog] run exceeded %.0f s" % seconds)
	get_tree().quit(2)


func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		match arg:
			"--selftest":
				_selftest = true
			"--autoplay":
				_autoplay = true
			"--sparkdemo":
				_autoplay = true
				_sparkdemo = true


func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY

	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.196, 0.333, 0.494)
	sky_mat.sky_horizon_color = Color(0.678, 0.745, 0.792)
	sky_mat.ground_horizon_color = Color(0.478, 0.510, 0.498)
	sky_mat.ground_bottom_color = Color(0.169, 0.180, 0.180)
	sky_mat.sun_angle_max = 14.0
	sky_mat.sun_curve = 0.12
	sky.sky_material = sky_mat
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.98

	env.ssao_enabled = true
	env.ssao_radius = 1.3
	env.ssao_intensity = 1.7
	env.ssao_power = 1.6

	env.glow_enabled = true
	env.glow_intensity = 0.30
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.1

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.0019
	env.fog_light_color = Color(0.612, 0.667, 0.706)
	env.fog_sun_scatter = 0.18

	env.adjustment_enabled = true
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 1.06

	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_energy = 2.35
	sun.light_color = Color(1.0, 0.957, 0.882)
	sun.light_angular_distance = 1.6
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.rotation_degrees = Vector3(-54.0, 34.0, 0.0)
	add_child(sun)

	var rim := DirectionalLight3D.new()
	rim.name = "Rim"
	rim.light_energy = 0.35
	rim.light_color = Color(0.65, 0.76, 0.95)
	rim.rotation_degrees = Vector3(-18.0, -140.0, 0.0)
	add_child(rim)

	var accent := OmniLight3D.new()
	accent.name = "RangeLight"
	accent.position = Vector3(0, 4.2, -12.0)
	accent.light_energy = 1.15
	accent.light_color = Color(1.0, 0.86, 0.64)
	accent.omni_range = 16.0
	add_child(accent)


func _unhandled_input(event: InputEvent) -> void:
	# The backpack owns ESC (and the mouse) while it is open.
	if inventory != null and inventory.is_open():
		return
	if event.is_action_pressed("pause"):
		_set_paused(not _paused)
		get_viewport().set_input_as_handled()
		return
	if _paused and event is InputEventMouseButton and event.pressed:
		_set_paused(false)
		get_viewport().set_input_as_handled()


func _set_paused(value: bool) -> void:
	_paused = value
	player.input_enabled = not value
	weapon.clear_fire_input()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	hud.set_paused_text("已暂停    点击画面继续" if value else "")


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


## Puts a weapon into its matching bucket and switches to that slot. The capture
## and self-test scripts use this instead of a fixed slot layout, so the carry
## rule (1 primary + 1 secondary + 1 item) keeps holding for the tests too.
func _arm(weapon_id: String) -> void:
	var want := WeaponData.slot_kind_for(weapon_id)
	if want == "":
		return
	var ids: Array = weapon.loadout_ids()
	while ids.size() < WeaponData.SLOT_KINDS.size():
		ids.append(WeaponData.DEFAULT_LOADOUT[ids.size()])
	for i in ids.size():
		if WeaponData.slot_kind_for(String(ids[i])) == want:
			ids[i] = weapon_id
			break
	weapon.apply_loadout(ids)
	for i in weapon.slots.size():
		var entry: WeaponData = weapon.slots[i]
		if entry != null and entry.id == weapon_id:
			if weapon.slot != i:
				weapon.switch_to(i)
			return


func _shot(file_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_artifacts_dir)
	var path := _artifacts_dir.path_join(file_name)
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("[shot] %s err=%d size=%dx%d" % [path, err, img.get_width(), img.get_height()])


func _dump_particles(tag: String) -> void:
	var nodes := get_tree().root.find_children("*", "CPUParticles3D", true, false)
	var at_origin := 0
	var lines: PackedStringArray = []
	for node in nodes:
		var p := node as CPUParticles3D
		var pos := p.global_position
		if pos.length() < 0.5:
			at_origin += 1
		lines.append("%s@(%.1f,%.1f,%.1f)%s parent=%s[%s]" % [p.name, pos.x, pos.y, pos.z, "" if p.emitting else "(off)", p.get_parent().name, p.get_parent().get_class()])
	print("[diag] %s particles=%d at_origin=%d :: %s" % [tag, nodes.size(), at_origin, " ".join(lines)])


func _dump_effects(tag: String) -> void:
	var near: PackedStringArray = []
	var count := 0
	for child in effects.get_children():
		count += 1
		var n3 := child as Node3D
		if n3 == null:
			continue
		var pos := n3.global_position
		if pos.length() < 3.0:
			near.append("%s[%s]@(%.2f,%.2f,%.2f)" % [n3.name, n3.get_class(), pos.x, pos.y, pos.z])
	print("[diag] %s effects_children=%d near_origin=%d :: %s" % [tag, count, near.size(), " ".join(near)])


func _run_sparkdemo() -> void:
	# Fire at four different walls and prove the sparks land on each wall and
	# nowhere near the middle of the yard. No molotov, no grenade: only bullets.
	await _wait(0.8)
	var spots := [
		{"pos": Vector3(0.0, 0.2, 10.0), "look": Vector2(0.0, -2.0), "tag": "north-wall"},
		{"pos": Vector3(-10.5, 0.2, 0.0), "look": Vector2(-90.0, -2.0), "tag": "west-wall"},
		{"pos": Vector3(10.5, 0.2, -2.0), "look": Vector2(90.0, -2.0), "tag": "east-wall"},
		{"pos": Vector3(0.0, 0.2, -12.0), "look": Vector2(180.0, -2.0), "tag": "south-wall"},
	]
	var index := 1
	for spot in spots:
		player.global_position = spot["pos"]
		player.set_look(spot["look"].x, spot["look"].y)
		await _wait(0.30)
		weapon.mag = weapon.data.mag_size
		weapon.try_fire()
		await _wait(0.05)
		var burst := _newest_spark()
		var at := burst.global_position if burst != null else Vector3(999, 999, 999)
		print("[sparkdemo] %s impact=(%.2f,%.2f,%.2f) dist_from_origin=%.2f" % [spot["tag"], at.x, at.y, at.z, at.length()])
		await _shot("spark-%d-%s.png" % [index, spot["tag"]])
		index += 1
		await _wait(0.40)
	# Empty the yard's middle: nothing should remain near the world origin.
	player.global_position = Vector3(9.0, 0.2, 11.0)
	player.set_look(38.0, -14.0)
	await _wait(0.40)
	_dump_effects("sparkdemo-look-at-yard-middle")
	await _shot("spark-5-yard-middle.png")

	# Point blank against a flat wall: the burst must sit on the crosshair.
	player.global_position = Vector3(-11.0, 0.2, 0.0)
	player.set_look(90.0, 0.0)
	await _wait(0.35)
	weapon.try_fire()
	await _wait(0.10)
	_dump_particles("point-blank")
	await _shot("spark-6-point-blank.png")
	await _wait(0.45)
	weapon.try_fire()
	await _wait(0.10)
	await _shot("spark-7-point-blank-b.png")

	# Origin in frame: impact on the far wall, world origin on the floor between.
	player.global_position = Vector3(0.0, 0.2, 9.0)
	player.set_look(0.0, -4.0)
	await _wait(0.45)
	weapon.try_fire()
	await _wait(0.10)
	_dump_particles("origin-in-view")
	await _shot("spark-8-origin-in-view.png")
	_quit(0)


func _run_autoplay() -> void:
	await _wait(0.8)
	await _shot("m0-01-spawn.png")

	Input.action_press("move_forward")
	await _wait(1.2)
	Input.action_release("move_forward")
	await _wait(0.25)
	await _shot("m0-02-walk.png")

	Input.action_press("fire")
	await _wait(0.30)
	await _shot("m0-03-firing.png")
	await _wait(0.50)
	await _shot("m0-03b-tracer.png")
	Input.action_release("fire")
	await _wait(0.30)
	await _shot("m0-04-spread.png")
	_dump_particles("after-first-burst")

	Input.action_press("reload")
	await _wait(0.07)
	Input.action_release("reload")
	await _wait(0.28)
	await _shot("m0-05-reload.png")
	await _wait(1.35)

	Input.action_press("crouch")
	await _wait(0.6)
	await _shot("m0-06-crouch.png")
	Input.action_release("crouch")
	await _wait(0.6)

	# Bullet holes: burst into the floor up close, then prove they expire.
	player.set_look(0.0, -38.0)
	await _wait(0.35)
	Input.action_press("fire")
	await _wait(0.45)
	Input.action_release("fire")
	await _wait(0.20)
	await _shot("m0-07-holes.png")
	await _wait(7.4)
	await _shot("m0-08-holes-gone.png")

	# Weapon inspection flourish.
	player.set_look(0.0, -14.0)
	await _wait(0.25)
	Input.action_press("inspect")
	await _wait(0.06)
	Input.action_release("inspect")
	await _wait(0.74)
	await _shot("m0-09-inspect-a.png")
	await _wait(0.80)
	await _shot("m0-10-inspect-b.png")
	await _wait(0.52)
	await _shot("m0-11-inspect-c.png")
	await _wait(0.7)

	# Sprint slide.
	player.global_position = Vector3(0.0, 0.2, 13.0)
	player.velocity = Vector3.ZERO
	player.set_look(0.0, 0.0)
	await _wait(0.20)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _wait(1.00)
	Input.action_press("crouch")
	await _wait(0.06)
	Input.action_release("crouch")
	await _wait(0.26)
	await _shot("m0-12-slide.png")
	Input.action_release("sprint")
	Input.action_release("move_forward")
	await _wait(1.10)

	# P45 pistol: one shot with the slide kicked back.
	player.global_position = Vector3(0.0, 0.2, 5.0)
	player.velocity = Vector3.ZERO
	player.set_look(0.0, -2.0)
	await _wait(0.30)
	_arm("p45")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.30)
	await _wait(0.15)
	Input.action_press("fire")
	await _wait(0.07)
	await _shot("m0-13-pistol.png")
	Input.action_release("fire")
	await _wait(0.30)

	# S12 shotgun: pellet spread, pump cycle, then shell-by-shell loading.
	_arm("s12")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.30)
	player.set_look(0.0, -20.0)
	await _wait(0.15)
	Input.action_press("fire")
	await _wait(0.10)
	await _shot("m0-14-shotgun.png")
	Input.action_release("fire")
	await _wait(0.34)
	await _shot("m0-15-shotgun-pump.png")
	weapon.try_reload()
	await _wait(0.60)
	await _shot("m0-16-shotgun-reload.png")
	await _wait(2.40)

	# Knife: a fast slash, then a heavy stab.
	player.set_look(0.0, -7.0)
	_arm("knife")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.20)
	Input.action_press("fire")
	await _wait(0.05)
	Input.action_release("fire")
	await _wait(0.17)
	await _shot("m0-17-knife.png")
	await _wait(0.55)
	Input.action_press("aim")
	await _wait(0.05)
	Input.action_release("aim")
	await _wait(0.24)
	await _shot("m0-18-knife-heavy.png")
	await _wait(0.75)

	# Grenade: pin pulled in hand, then the throw.
	_arm("grenade")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.20)
	Input.action_press("fire")
	await _wait(0.32)
	await _shot("m0-19-grenade-pin.png")
	Input.action_release("fire")
	await _wait(0.10)
	await _shot("m0-20-grenade-thrown.png")
	await _wait(0.90)

	# A short-fuse grenade on the open floor so the blast fires on a known frame.
	player.set_look(0.0, -9.0)
	var blast := Grenade.new()
	add_child(blast)
	blast.effects = effects
	blast.sfx = sfx
	blast.global_position = Vector3(0.0, 0.90, 2.6)
	blast.launch(Vector3(0.0, -0.4, -1.2), 0.55, 120.0, 6.5)
	await _wait(0.66)
	await _shot("m0-21-grenade-blast.png")
	await _wait(0.60)

	_arm("rifle")
	await _wait(0.90)

	# LMG: a long belt-fed burst, which also shows the fat receiver and ammo bag.
	_arm("m240")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.20)
	player.set_look(0.0, -2.0)
	Input.action_press("fire")
	await _wait(0.42)
	await _shot("m0-23-lmg.png")
	Input.action_release("fire")
	await _wait(0.30)

	# Damage numbers and the health bar over a target that is still standing.
	player.set_look(0.0, -1.5)
	_arm("rifle")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.20)
	player.global_position = Vector3(0.0, 0.2, 8.0)
	var puncher := Target.new()
	puncher.position = Vector3(0.0, 0.0, 5.2)
	add_child(puncher)
	await _wait(0.25)
	player.set_look(0.0, -2.0)
	await _wait(0.10)
	weapon.try_fire()
	await _wait(0.12)
	await _shot("m0-24-damage.png")
	await _wait(0.25)

	# Molotov: break it on the floor and let the fire pool establish.
	_arm("molotov")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.20)
	player.set_look(0.0, -14.0)
	await _wait(0.10)
	weapon.try_fire()
	await _wait(0.70)
	player.set_look(0.0, -7.0)
	await _wait(0.55)
	await _shot("m0-25-molotov.png")
	await _wait(0.60)
	puncher.queue_free()

	# Put the molotov fire out before the spark shots, so the two effects cannot be
	# confused with each other in the screenshots.
	for node in get_children():
		if node is FirePatch:
			node.queue_free()
	for node in get_children():
		if node is Molotov:
			node.queue_free()
	await _wait(0.25)

	# Impact sparks follow the bullet: fire at a far wall from a new spot.
	_arm("rifle")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.20)
	player.global_position = Vector3(-6.5, 0.2, 2.0)
	player.set_look(-72.0, -4.0)
	await _wait(0.25)
	weapon.mag = weapon.data.mag_size
	weapon.try_fire()
	await _shot("m0-26-sparks-far.png")
	await _wait(0.30)
	player.global_position = Vector3(4.0, 0.2, 3.0)
	player.set_look(64.0, -3.0)
	await _wait(0.25)
	weapon.try_fire()
	await _shot("m0-27-sparks-far-b.png")
	await _wait(0.30)

	# Stance lean: peek left, then right.
	player.global_position = Vector3(0.0, 0.2, 8.5)
	player.set_look(14.0, -2.0)
	player.stamina = FpsPlayer.STAMINA_MAX
	await _wait(0.30)
	Input.action_press("lean_left")
	await _wait(0.40)
	await _shot("m0-29-lean-left.png")
	Input.action_release("lean_left")
	await _wait(0.08)
	Input.action_press("lean_right")
	await _wait(0.40)
	await _shot("m0-30-lean-right.png")
	Input.action_release("lean_right")
	await _wait(0.35)

	# Stamina: sprint down the open lane until the bar is visibly part-used.
	player.global_position = Vector3(0.0, 0.2, 13.0)
	player.set_look(0.0, -2.0)
	player.stamina = FpsPlayer.STAMINA_MAX
	await _wait(0.25)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _wait(1.60)
	await _shot("m0-31-stamina.png")
	Input.action_release("sprint")
	Input.action_release("move_forward")
	await _wait(0.60)

	# Kill feedback: a headshot kill, then a second kill lined up beside it.
	hud.kill_skulls_clear()
	for i in 2:
		var trophy := Target.new()
		trophy.name = "Trophy%d" % i
		trophy.position = Vector3(-2.0 + 2.4 * i, 0.0, 3.4)
		add_child(trophy)
		trophy.destroyed.connect(hud.on_enemy_killed)
	await _wait(0.20)
	player.global_position = Vector3(0.0, 0.2, 8.5)
	player.set_look(0.0, -3.0)
	await _wait(0.25)
	var tro1 := get_node_or_null("Trophy0") as Target
	var tro2 := get_node_or_null("Trophy1") as Target
	if tro1 != null:
		tro1.apply_hit(500.0, tro1.global_position + Vector3(0.0, 1.6, 0.0), Vector3.FORWARD, true)
	await _wait(0.16)
	await _shot("m0-32-kill-skull-gold.png")
	if tro2 != null:
		tro2.apply_hit(500.0, tro2.global_position + Vector3(0.0, 0.7, 0.0), Vector3.FORWARD, false)
	await _wait(0.30)
	await _shot("m0-33-kill-skulls-two.png")
	await _wait(0.20)

	# Sniper: hipfire, then aim down the scope, then a scoped shot.
	_arm("sr9")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.20)
	player.global_position = Vector3(0.0, 0.2, 9.0)
	player.set_look(0.0, -2.0)
	await _wait(0.30)
	await _shot("m0-34-sniper.png")
	Input.action_press("aim")
	await _wait(0.55)
	await _shot("m0-35-sniper-scoped.png")
	weapon.try_fire()
	await _wait(0.05)
	await _shot("m0-36-sniper-shot.png")
	Input.action_release("aim")
	await _wait(0.34)
	# Bolt cycle: the handle is all the way back and the rifle rocks.
	await _shot("m0-38-sniper-bolt.png")
	await _wait(weapon.data.bolt_time + 0.15)

	# Scoped while moving: the fine reticle softens with inaccuracy.
	Input.action_press("aim")
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _wait(0.55)
	await _shot("m0-39-scoped-blur.png")
	Input.action_release("sprint")
	Input.action_release("move_forward")
	Input.action_release("aim")
	await _wait(0.40)

	# Backpack: Tab opens the loadout screen with the mouse released.
	weapon.apply_loadout(WeaponData.default_loadout())
	await _wait(0.20)
	inventory.open()
	await _wait(0.35)
	await _shot("m0-40-inventory.png")
	inventory.close()
	await _wait(0.35)

	# Molotov: flames must sit on whatever the bottle hit, with no scorch disc.
	_arm("molotov")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.20)
	player.global_position = Vector3(-1.0, 0.2, 6.0)
	player.set_look(-18.0, -14.0)
	await _wait(0.30)
	weapon.try_fire()
	await _wait(1.05)
	await _shot("m0-37-fire-on-crates.png")
	await _wait(0.30)

	print("[autoplay] mag=%d reserve=%d" % [weapon.mag, weapon.reserve])
	_dump_particles("end-of-run")
	_dump_effects("end-of-run")
	await _shot("m0-28-final.png")

	# Map tour: one frame per training zone.
	_arm("rifle")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.20)
	player.global_position = Vector3(0.0, 0.2, 13.5)
	player.set_look(0.0, -3.0)
	await _wait(0.30)
	await _shot("m0-41-tour-spawn.png")

	player.global_position = Vector3(-3.0, 0.2, 9.6)
	player.set_look(78.0, -9.0)
	await _wait(0.30)
	await _shot("m0-42-tour-movement.png")

	player.global_position = Vector3(6.5, 0.2, 0.6)
	player.set_look(0.0, -4.0)
	await _wait(0.30)
	await _shot("m0-43-tour-slide.png")

	player.global_position = Vector3(11.6, 0.2, 10.6)
	player.set_look(0.0, -6.0)
	await _wait(0.30)
	await _shot("m0-44-tour-cqb.png")

	player.global_position = Vector3(-2.0, 0.2, 2.4)
	player.set_look(118.0, -3.0)
	await _wait(0.30)
	await _shot("m0-47-tour-yard.png")

	# Outer ring: long range, street, parkour band, container yard.
	player.global_position = Vector3(0.0, 0.55, -19.4)
	player.set_look(0.0, -2.0)
	await _wait(0.30)
	await _shot("m0-48-tour-longrange.png")

	player.global_position = Vector3(17.0, 0.2, 1.0)
	player.set_look(-90.0, -2.0)
	await _wait(0.30)
	await _shot("m0-49-tour-street.png")

	player.global_position = Vector3(-16.0, 0.2, 8.8)
	player.set_look(92.0, 6.0)
	await _wait(0.30)
	await _shot("m0-50-tour-parkour.png")

	player.global_position = Vector3(0.0, 0.2, 19.8)
	player.set_look(178.0, -3.0)
	await _wait(0.30)
	await _shot("m0-51-tour-containers.png")

	# Effects sanity in the outer ring: sparks, decal and tracer must land where
	# the bullet did, exactly as they do inside the yard.
	_arm("rifle")
	await _wait(0.70)
	player.global_position = Vector3(20.0, 0.2, 1.0)
	player.set_look(-90.0, -2.0)
	await _wait(0.25)
	weapon.try_fire()
	var decals_before := effects.decal_count()
	await _wait(0.08)
	await _shot("m0-52-fx-close.png")
	print("[fx] decals=%d after close wall shot" % decals_before)
	await _wait(0.25)
	player.global_position = Vector3(21.0, 0.2, 1.0)
	player.set_look(-90.0, -6.0)
	await _wait(0.25)
	weapon.try_fire()
	await _shot("m0-53-fx-street.png")
	await _wait(0.25)

	# Area effects in the outer ring: a molotov pool must burn on the containers'
	# ground exactly like it does inside the yard.
	_arm("molotov")
	await _wait(0.70)
	player.global_position = Vector3(-4.0, 0.2, 18.0)
	player.set_look(178.0, -4.0)
	await _wait(0.25)
	Input.action_press("fire")
	await _wait(0.10)
	Input.action_release("fire")
	await _wait(1.05)
	await _shot("m0-54-fx-fire-containers.png")

	player.global_position = Vector3(11.6, 0.2, 6.4)
	player.set_look(0.0, -5.0)
	await _wait(0.30)
	await _shot("m0-46-tour-cqb-inside.png")

	player.global_position = Vector3(-11.6, 4.35, -5.55)
	player.set_look(-18.0, -17.0)
	await _wait(0.40)
	await _shot("m0-45-tour-tower.png")
	_quit(0)


## Stop audio and drop the synthesized stream cache before leaving, so the engine
## does not report leaked AudioStream instances at exit.
func _quit(code: int) -> void:
	if sfx != null:
		sfx.stop_all()
	AudioBank.clear_cache()
	# Let the audio server finish its current mix cycle before tearing the tree down.
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(code)


func _newest_spark() -> Node3D:
	var found: Node3D = null
	for child in effects.get_children():
		if child is Node3D and String(child.name).begins_with("Spark"):
			found = child
	return found


func _check_audio(results: Array) -> void:
	var sound_names := [
		"gunshot", "dry", "mag_out", "mag_in", "bolt", "footstep", "land", "hitmarker",
		"impact_concrete", "impact_brick", "impact_wood", "impact_metal", "impact_flesh",
		"pin", "throw", "swing", "explosion", "fuse", "fire_ignite", "burn", "glass",
	]
	var ok := true
	var env_text := ""
	for sound_name in sound_names:
		var stream: AudioStreamWAV = AudioBank.get_sound(sound_name)
		if stream == null or stream.data.size() < 128:
			ok = false
			env_text += "%s:EMPTY " % sound_name
			continue
		var count := int(stream.data.size() / 2)
		var buckets := 10
		var peaks := PackedFloat32Array()
		peaks.resize(buckets)
		for b in buckets:
			var from := int(float(b) / float(buckets) * count)
			var to := int(float(b + 1) / float(buckets) * count)
			var peak := 0.0
			for i in range(from, to):
				peak = maxf(peak, absf(float(stream.data.decode_s16(i * 2)) / 32000.0))
			peaks[b] = peak
		var loudest := 0.0
		for p in peaks:
			loudest = maxf(loudest, p)
		if loudest < 0.05 or loudest > 1.0:
			ok = false
		if sound_name == "burn":
			# A burning pool layer is meant to loop, so it must NOT fade at the end.
			if peaks[buckets - 1] < loudest * 0.5:
				ok = false
		elif peaks[buckets - 1] > loudest * 0.5:
			ok = false
		if sound_name == "gunshot":
			var parts := PackedStringArray()
			for p in peaks:
				parts.append("%.2f" % p)
			env_text = "envelope " + " ".join(parts)
	_check(results, "audio_streams", ok, env_text)
	_check(results, "audio_voices", sfx != null and sfx.get_child_count() == Sfx.POOL_2D + Sfx.POOL_3D, "voices=%d" % (0 if sfx == null else sfx.get_child_count()))


func _check_surfaces(results: Array) -> void:
	var surfaces := ["concrete", "brick", "wood", "metal", "flesh"]
	var ok := true
	var detail := PackedStringArray()
	for surface: String in surfaces:
		var stream: AudioStreamWAV = AudioBank.get_sound("impact_" + surface)
		if stream == null or stream.data.size() < 512:
			ok = false
			detail.append("%s:EMPTY" % surface)
			continue
		var peak := 0.0
		var count := int(stream.data.size() / 2)
		for i in range(0, count, 3):
			peak = maxf(peak, absf(float(stream.data.decode_s16(i * 2)) / 32000.0))
		if peak < 0.05 or peak > 1.0:
			ok = false
		detail.append("%s:%.2f/%dms" % [surface, peak, int(float(count) / float(AudioBank.RATE) * 1000.0)])
	# Wood must ring longer than the dry concrete chip.
	var wood_ms := AudioBank.get_sound("impact_wood").data.size()
	var concrete_ms := AudioBank.get_sound("impact_concrete").data.size()
	ok = ok and wood_ms > concrete_ms
	var tagged := 0
	for child in arena.get_children():
		if child.has_meta("surface"):
			tagged += 1
	ok = ok and tagged > 10
	detail.append("tagged=%d" % tagged)
	_check(results, "impact_surfaces", ok, " ".join(detail))


func _check(results: Array, name: String, ok: bool, detail: String = "") -> void:
	var line := "%s %s %s" % ["PASS" if ok else "FAIL", name, detail]
	results.append(line)
	print("[selftest] " + line)


func _tap_fire() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		Input.parse_input_event(event)
	Input.flush_buffered_events()


func _run_selftest() -> void:
	var results: Array = []
	await _wait(0.6)

	_check(results, "player_on_floor", player.is_on_floor())

	var start := player.global_position
	Input.action_press("move_forward")
	await _wait(0.9)
	var walked := (player.global_position - start).length()
	_check(results, "walk_distance", walked > 2.6, "%.2f m" % walked)
	Input.action_release("move_forward")
	await _wait(0.6)

	start = player.global_position
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _wait(0.9)
	var sprinted := (player.global_position - start).length()
	_check(results, "sprint_distance", sprinted > walked * 1.25, "%.2f m vs %.2f m" % [sprinted, walked])

	# Slide: tapping crouch at full sprint boosts speed and drops the camera.
	var pre_slide_speed := player.horizontal_speed
	Input.action_press("crouch")
	var peak_slide_speed := pre_slide_speed
	for i in 9:
		await get_tree().physics_frame
		peak_slide_speed = maxf(peak_slide_speed, player.horizontal_speed)
	Input.action_release("crouch")
	await _wait(0.30)
	var slid := player.sliding
	var slide_eye := player.camera.position.y
	await _wait(1.05)
	var slide_finished := not player.sliding
	Input.action_release("sprint")
	Input.action_release("move_forward")
	await _wait(0.7)
	_check(results, "slide_dash", slid and slide_finished and slide_eye < 1.08 and peak_slide_speed > pre_slide_speed,
		"eye=%.2f speed=%.1f->%.1f done=%s" % [slide_eye, pre_slide_speed, peak_slide_speed, slide_finished])

	var ground_y := player.global_position.y
	Input.action_press("jump")
	await _wait(0.05)
	Input.action_release("jump")
	var apex := 0.0
	for i in 30:
		await get_tree().physics_frame
		apex = maxf(apex, player.global_position.y - ground_y)
	_check(results, "jump_height", apex > 0.55, "%.2f m" % apex)
	await _wait(0.8)

	Input.action_press("crouch")
	await _wait(0.45)
	var eye_h := player.camera.position.y
	_check(results, "crouch_eye_height", eye_h < 1.20, "%.2f m" % eye_h)
	Input.action_release("crouch")
	await _wait(0.5)

	# Stance lean: peeking shifts and banks the camera, and lets go afterwards.
	player.global_position = Vector3(0.0, 0.2, 9.0)
	player.velocity = Vector3.ZERO
	player.set_look(0.0, 0.0)
	await _wait(0.30)
	Input.action_press("lean_left")
	await _wait(0.40)
	var lean_amt := player.lean_amount()
	var lean_x := player.camera.position.x
	var lean_roll := player.camera.rotation.z
	Input.action_release("lean_left")
	await _wait(0.45)
	var lean_rest := player.lean_amount()
	_check(results, "lean_left",
		lean_amt < -0.55 and lean_x < -0.12 and absf(lean_roll) > 0.08 and absf(lean_rest) < 0.12,
		"lean=%.2f x=%.2f roll=%.3f rest=%.2f" % [lean_amt, lean_x, lean_roll, lean_rest])

	# Hugging the wall on the left must shorten the peek instead of clipping through.
	player.global_position = Vector3(-14.62, 0.2, 0.0)
	player.velocity = Vector3.ZERO
	await _wait(0.20)
	Input.action_press("lean_left")
	await _wait(0.40)
	var lean_wall := player.lean_amount()
	Input.action_release("lean_left")
	await _wait(0.30)
	_check(results, "lean_blocked", lean_wall > -0.85 and lean_wall < -0.2,
		"lean=%.2f against wall" % lean_wall)

	# The camera kicks as soon as the rifle fires and returns to the aim point.
	player.global_position = Vector3(0.0, 0.2, 9.0)
	player.velocity = Vector3.ZERO
	player.set_look(0.0, -2.0)
	player.trauma = 0.0
	_arm("rifle")
	await _wait(0.90)
	var base_pitch := player.camera.rotation_degrees.x
	var kick_fired := weapon.try_fire()
	var kick_pitch := player.camera.rotation_degrees.x - base_pitch
	var sample_delay := 0.29
	await _wait(sample_delay)
	var settled := absf(player.camera.rotation_degrees.x - base_pitch)
	var tap_spread := weapon.spread
	_check(results, "camera_recoil_recovers",
		kick_fired and absf(kick_pitch - weapon.data.recoil_pitch) < 0.01 and settled < 0.01,
		"kick=%.3f deg remaining=%.3f deg" % [kick_pitch, settled])

	# Read actual bullet impacts from a full spray without moving the mouse.
	player.global_position = Vector3(0.0, 0.2, 9.0)
	player.velocity = Vector3.ZERO
	player.set_look(0.0, 0.0)
	player.trauma = 0.0
	_arm("rifle")
	var wall := StaticBody3D.new()
	wall.position = Vector3(0.0, 2.5, 5.0)
	var wall_shape := CollisionShape3D.new()
	var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(5.0, 5.0, 0.1)
	wall_shape.shape = wall_box
	wall.add_child(wall_shape)
	add_child(wall)
	await _wait(0.90)
	weapon.mag = weapon.data.mag_size
	var marks: Array[Vector3] = []
	var record_mark := func(_index: int, _gun_id: String) -> void:
		var spark := _newest_spark()
		if spark != null and absf(spark.global_position.z - 5.05) < 0.025:
			marks.append(spark.global_position)
	weapon.fired.connect(record_mark)
	var burst_fov := player.camera.fov
	var auto_mag := weapon.mag
	Input.action_press("fire")
	await _wait(0.81)
	var auto_rounds := auto_mag - weapon.mag
	var during_fov := player.camera.fov
	await _wait(1.85)
	Input.action_release("fire")
	weapon.fired.disconnect(record_mark)
	wall.queue_free()
	_check(results, "automatic_cadence", auto_rounds >= 10 and auto_rounds <= 13,
		"rounds=%d" % auto_rounds)
	_check(results, "steady_fire_fov", absf(during_fov - burst_fov) < 0.02)
	var curved := marks.size() == weapon.data.mag_size
	if curved:
		curved = (
			marks[8].y > marks[0].y + 0.35 and marks[11].x > marks[0].x + 0.09
			and marks[21].x < marks[0].x - 0.09 and marks[29].x > marks[0].x + 0.09
		)
	_check(results, "rifle_spray_tracks_wall", curved, "impacts=%d" % marks.size())
	await _wait(maxf(0.0, sample_delay - weapon._since_shot))
	var spray_spread := weapon.spread
	await _wait(0.55)
	_check(results, "spray_recovers_slower_than_tap", spray_spread > tap_spread + 0.25
		and absf(weapon.spread - weapon.data.spread_base) < 0.01,
		"tap=%.2f spray=%.2f recovered=%.2f" % [tap_spread, spray_spread, weapon.spread])

	# A heavy shot has a stronger camera kick, without changing the field of view.
	_arm("sr9")
	await _wait(1.40)
	var base_fov := player.camera.fov
	var before_heavy_pitch := player.camera.rotation_degrees.x
	weapon.try_fire()
	var heavy_pitch := player.camera.rotation_degrees.x - before_heavy_pitch
	await _wait(0.06)
	var heavy_fov := player.camera.fov
	await _wait(0.80)
	_check(results, "heavy_recoil_keeps_fov", heavy_pitch > kick_pitch * 2.0 and absf(base_fov - heavy_fov) < 0.02,
		"kick=%.2f deg" % heavy_pitch)
	# Leave the rifle equipped for the ammo / reload checks that follow.
	_arm("rifle")
	await _wait(0.80)

	# Stamina: sprinting drains it, an empty bar gags sprint / slide / jump.	player.global_position = Vector3(0.0, 0.2, 9.0)
	player.velocity = Vector3.ZERO
	player.stamina = FpsPlayer.STAMINA_MAX
	await _wait(0.20)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _wait(1.00)
	var drained := player.stamina
	var was_sprinting := player.sprinting
	Input.action_release("sprint")
	Input.action_release("move_forward")
	_check(results, "stamina_drains", was_sprinting and drained < 95.0 and drained > 60.0, "%.1f left" % drained)

	player.stamina = 0.0
	player._stamina_hold = 1.0
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var gated_sprint := player.sprinting
	var gated_slide := not player.try_slide()
	Input.action_press("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("jump")
	var gated_jump := player.is_on_floor()
	Input.action_release("sprint")
	Input.action_release("move_forward")
	_check(results, "stamina_gates", (not gated_sprint) and gated_slide and gated_jump,
		"sprint=%s slide=%s jump=%s" % [gated_sprint, gated_slide, gated_jump])
	player.stamina = FpsPlayer.STAMINA_MAX
	await _wait(0.30)

	# Stuck rescue: drop the body inside the tower deck and let the watchdog
	# lift it back onto the surface instead of leaving the player frozen.
	var events_before := player.stuck_events
	player.global_position = Vector3(-11.6, 4.05, -4.6)
	player.velocity = Vector3.ZERO
	await get_tree().physics_frame
	var stuck_inside := player.is_stuck()
	await _wait(0.45)
	var freed := not player.is_stuck()
	var rescued_y := player.global_position.y
	_check(results, "unstick_rescue", stuck_inside and freed and rescued_y > 4.10,
		"inside=%s freed=%s y=%.2f events=%d" % [stuck_inside, freed, rescued_y, player.stuck_events - events_before])

	# Stairs must be walkable without jumping: hold forward up the flight and
	# track the highest point reached (the run ends up on the deck, then may
	# walk off the far edge, so the peak matters, not the final height).
	player.global_position = Vector3(-3.6, 0.2, -2.2)
	player.velocity = Vector3.ZERO
	player.set_look(90.0, -4.0)
	player.stamina = FpsPlayer.STAMINA_MAX
	Input.action_press("jump")
	await get_tree().physics_frame
	Input.action_release("jump")
	await _wait(0.30)
	var peak_y := 0.0
	Input.action_press("move_forward")
	var frames := 0
	while frames < 300:
		await get_tree().physics_frame
		peak_y = maxf(peak_y, player.global_position.y)
		frames += 1
	Input.action_release("move_forward")
	_check(results, "tower_walkable", peak_y > 3.95,
		"peak y=%.2f at x=%.2f z=%.2f" % [peak_y, player.global_position.x, player.global_position.z])

	player.respawn()
	player.global_position = Vector3(0.0, 0.2, 9.0)
	player.velocity = Vector3.ZERO
	weapon.mag = weapon.data.mag_size
	weapon.reserve = weapon.data.reserve_start
	await _wait(0.35)

	var dummy := Target.new()
	dummy.position = Vector3(0.0, 0.0, 4.0)
	add_child(dummy)
	await _wait(0.2)

	# Bullet holes must expire instead of piling up on the wall forever.
	var decals_before := effects.decal_count()
	effects.impact(Vector3(0.0, 0.9, 8.0), Vector3(0.0, 0.0, -1.0))
	_check(results, "decal_spawns", effects.decal_count() == decals_before + 1, "n=%d" % effects.decal_count())
	effects.age_decals(Effects.DECAL_LIFETIME + 0.5)
	_check(results, "decal_expires", effects.decal_count() == 0, "n=%d" % effects.decal_count())

	# Crouching tightens the spread floor to 55% of the standing value.
	Input.action_press("crouch")
	await _wait(1.2)
	var crouch_floor := weapon.spread
	Input.action_release("crouch")
	await _wait(1.2)
	var stand_floor := weapon.spread
	_check(results, "crouch_spread_tighter", crouch_floor < stand_floor - 0.05 and absf(crouch_floor - weapon.data.spread_base * weapon.data.spread_crouch_mult) < 0.06,
		"crouch=%.2f stand=%.2f" % [crouch_floor, stand_floor])

	# Sprinting and jumping must cost accuracy: the floor rises well above standing.
	player.global_position = Vector3(0.0, 0.2, 9.0)
	player.velocity = Vector3.ZERO
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _wait(0.9)
	await _wait(0.5)
	var sprint_floor := weapon.spread
	Input.action_release("sprint")
	Input.action_release("move_forward")
	await _wait(0.6)
	var sprint_ok := sprint_floor > weapon.data.spread_base + weapon.data.spread_moving and player.sprinting == false
	_check(results, "sprint_spread_penalty", sprint_ok, "sprint=%.2f base=%.2f" % [sprint_floor, weapon.data.spread_base])

	Input.action_press("jump")
	await _wait(0.05)
	Input.action_release("jump")
	var rising_spread := weapon.spread
	await _wait(0.20)
	var apex_spread := weapon.spread
	await _wait(0.9)
	_check(results, "air_spread_changes_with_vertical_speed", rising_spread > apex_spread + 0.3
		and apex_spread > stand_floor + 1.0, "rising=%.2f apex=%.2f ground=%.2f" % [rising_spread, apex_spread, stand_floor])

	# Opposite input restores accuracy sooner than coasting after releasing a strafe.
	player.global_position = Vector3(0.0, 0.2, 9.0)
	player.set_look(0.0, 0.0)
	var stop_times: Array[int] = []
	for counter_strafe in [false, true]:
		Input.action_press("move_right")
		await _wait(0.30)
		Input.action_release("move_right")
		if counter_strafe:
			Input.action_press("move_left")
		var ticks := 0
		while player.horizontal_speed > player.max_aim_move_speed() * Weapon.ACCURATE_SPEED_FRACTION and ticks < 30:
			await get_tree().physics_frame
			ticks += 1
		Input.action_release("move_left")
		stop_times.append(ticks)
		await _wait(0.28)
	_check(results, "counter_strafe_restores_accuracy", stop_times[0] > stop_times[1] and stop_times[1] > 0
		and absf(weapon.spread - stand_floor) < 0.01, "coast=%d ticks counter=%d ticks" % stop_times)

	# The spread penalty tests above moved the player; line up on the dummy again.
	player.global_position = Vector3(0.0, 0.2, 9.0)
	player.velocity = Vector3.ZERO
	player.set_look(0.0, -3.0)
	await _wait(0.30)

	var mag_before := weapon.mag
	var first_ray := player.camera.global_transform
	var first_hits: Array[Vector3] = []
	weapon.damage_dealt.connect(func(_amount: float, position: Vector3, _headshot: bool) -> void:
		first_hits.append(position)
	, CONNECT_ONE_SHOT)
	var spread_peak := 0.0
	for i in 3:
		weapon.try_fire()
		spread_peak = maxf(spread_peak, weapon.spread)
		await _wait(0.12)
	var first_deviation := INF
	if not first_hits.is_empty():
		first_deviation = rad_to_deg((-first_ray.basis.z).angle_to(first_hits[0] - first_ray.origin))
	_check(results, "first_shot_uses_resting_spread", is_equal_approx(stand_floor, weapon.data.spread_base)
		and first_deviation <= stand_floor + 0.01, "deviation=%.3f deg cone=%.3f deg" % [first_deviation, stand_floor])
	_check(results, "fire_consumes_ammo", weapon.mag == mag_before - 3, "mag=%d" % weapon.mag)
	_check(results, "ray_damages_target", dummy.health < Target.MAX_HEALTH, "hp=%.1f" % dummy.health)
	_check(results, "spread_grows", spread_peak > weapon.data.spread_base, "%.2f deg" % spread_peak)

	await _wait(0.95)
	_check(results, "spread_recovers", weapon.spread < spread_peak and weapon.spread <= weapon.data.spread_base + 0.01, "%.2f deg" % weapon.spread)

	# A reload now survives to completion when the trigger is left alone.
	var reserve_before := weapon.reserve
	var mag_before_reload := weapon.mag
	var started := weapon.try_reload()
	await _wait(0.4)
	var mid_reload := weapon.is_reloading()
	await _wait(2.1)
	var expected_reserve := reserve_before - (weapon.data.mag_size - mag_before_reload)
	_check(results, "reload_completes", started and mid_reload and weapon.mag == weapon.data.mag_size and weapon.reserve == expected_reserve,
		"started=%s mag=%d reserve=%d" % [started, weapon.mag, weapon.reserve])

	var head_mult := dummy.damage_multiplier(Vector3(0.0, 1.62, 4.0))
	var low_mult := dummy.damage_multiplier(Vector3(0.0, 0.45, 4.0))
	_check(results, "damage_multipliers", is_equal_approx(head_mult, 2.0) and is_equal_approx(low_mult, 0.85), "head=%.2f low=%.2f" % [head_mult, low_mult])

	dummy.queue_free()
	await _wait(0.15)

	# Three carrying slots (primary / secondary / item), each with its own ammo.
	_arm("p45")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.20)
	var pistol_ok := weapon.data.id == "p45" and weapon.mag == 12 and not weapon.data.auto
	_arm("s12")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.20)
	var shotgun_ok := weapon.data.id == "s12" and weapon.mag == 6 and weapon.data.pellets == 9
	var buckets_ok := weapon.slots.size() == 3
	_check(results, "weapon_slots", pistol_ok and shotgun_ok and buckets_ok,
		"p45=%s s12=%s buckets=%d" % [pistol_ok, shotgun_ok, weapon.slots.size()])
	_check(results, "slot_buckets",
		WeaponData.slot_kind_for("rifle") == "primary" and
		WeaponData.slot_kind_for("sr9") == "primary" and
		WeaponData.slot_kind_for("p45") == "secondary" and
		WeaponData.slot_kind_for("knife") == "item" and
		WeaponData.slot_kind_for("grenade") == "item" and
		WeaponData.for_slot_kind("primary").size() == 4 and
		WeaponData.for_slot_kind("secondary").size() == 1 and
		WeaponData.for_slot_kind("item").size() == 3,
		"primary=4 secondary=1 item=3")
	_check(results, "shotgun_buffed", weapon.data.spread_base >= 5.0 and weapon.data.damage >= 17.0,
		"spread=%.2f dmg=%.1f pellets=%d" % [weapon.data.spread_base, weapon.data.damage, weapon.data.pellets])

	# The shotgun fires a burst of pellets from one trigger pull.
	var pellet_target := Target.new()
	pellet_target.position = Vector3(0.0, 0.0, 4.0)
	add_child(pellet_target)
	await _wait(0.20)
	player.set_look(0.0, -6.0)
	await _wait(0.10)
	var pellet_shot := weapon.try_fire()
	await _wait(0.25)
	_check(results, "shotgun_pellets", pellet_shot and pellet_target.health <= Target.MAX_HEALTH - 30.0 and weapon.mag == 5,
		"hp=%.1f mag=%d pellets=%d" % [pellet_target.health, weapon.mag, weapon.data.pellets])
	pellet_target.queue_free()

	_arm("rifle")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.20)

	# Inspect flourish starts on demand and is cancelled by firing.
	var inspect_ok := weapon.try_inspect()
	await _wait(0.30)
	var inspect_mid := weapon.inspect_progress()
	var was_inspecting := weapon.is_inspecting()
	weapon.try_fire()
	var inspect_cancelled := not weapon.is_inspecting()
	_check(results, "inspect_and_cancel", inspect_ok and was_inspecting and inspect_mid > 0.05 and inspect_cancelled,
		"started=%s p=%.2f cancelled=%s" % [inspect_ok, inspect_mid, inspect_cancelled])

	# --- firing aborts a reload instead of waiting it out -------------------
	_arm("rifle")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.15)
	weapon.mag = weapon.data.mag_size - 6
	var reload_began := weapon.try_reload()
	await _wait(0.30)
	var was_reloading := weapon.is_reloading()
	var mag_at_interrupt := weapon.mag
	_tap_fire()
	await _wait(0.12)
	var interrupted := not weapon.is_reloading() and weapon.mag == mag_at_interrupt - 1
	_check(results, "fire_interrupts_reload", reload_began and was_reloading and interrupted,
		"began=%s reloading=%s fired=%s mag=%d" % [reload_began, was_reloading, interrupted, weapon.mag])

	_arm("p45")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.15)
	var before_tap := weapon.mag
	weapon._cooldown = 0.05
	_tap_fire()
	await _wait(0.22)
	_check(results, "semiauto_buffered_click", weapon.mag == before_tap - 1,
		"rounds=%d" % (before_tap - weapon.mag))

	# --- knife: fast slash, heavy stab, backstab bonus ---------------------
	player.global_position = Vector3(0.0, 0.2, 9.0)
	player.velocity = Vector3.ZERO
	player.set_look(0.0, -8.0)
	var knife_target := Target.new()
	knife_target.position = Vector3(0.0, 0.0, 7.2)
	knife_target.rotation_degrees.y = 180.0
	add_child(knife_target)
	await _wait(0.20)
	_arm("knife")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.15)
	var knife_ok := weapon.data.kind == "melee" and weapon.data.view_kind == "knife"
	weapon.try_fire()
	await _wait(0.50)
	var slash_damage := Target.MAX_HEALTH - knife_target.health
	knife_target.queue_free()
	await _wait(0.30)
	var stab_target := Target.new()
	stab_target.position = Vector3(0.0, 0.0, 7.2)
	stab_target.rotation_degrees.y = 180.0
	add_child(stab_target)
	await _wait(0.20)
	var stab_started := weapon.try_heavy()
	await _wait(1.05)
	var stab_damage := Target.MAX_HEALTH - stab_target.health
	stab_target.queue_free()
	# Same stab, but this target faces away: the back cone multiplies the damage.
	await _wait(0.30)
	var back_target := Target.new()
	back_target.position = Vector3(0.0, 0.0, 7.2)
	add_child(back_target)
	await _wait(0.20)
	weapon.try_heavy()
	await _wait(1.05)
	var back_damage := Target.MAX_HEALTH - back_target.health
	back_target.queue_free()
	_check(results, "knife_attacks",
		knife_ok and stab_started and slash_damage >= 30.0 and stab_damage > slash_damage * 1.5 and back_damage > stab_damage * 1.3,
		"slash=%.1f stab=%.1f back=%.1f" % [slash_damage, stab_damage, back_damage])

	# --- grenade: pin pull, count, and radial blast -------------------------
	_arm("grenade")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.15)
	var grenade_slot_ok := weapon.data.kind == "throwable" and weapon.grenades == 3
	var pin_ok := weapon.try_fire() and weapon.pin_pulled()
	_arm("rifle")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.15)
	var pin_cleared := not weapon.pin_pulled()

	var blast_target := Target.new()
	blast_target.position = Vector3(0.0, 0.0, 5.0)
	add_child(blast_target)
	await _wait(0.20)
	var live := Grenade.new()
	add_child(live)
	live.global_position = Vector3(0.0, 1.10, 5.0)
	live.launch(Vector3.ZERO, 0.35, 120.0, 6.5)
	await _wait(0.80)
	var blast_damage := Target.MAX_HEALTH - blast_target.health
	blast_target.queue_free()
	_check(results, "grenade_blast", grenade_slot_ok and pin_ok and pin_cleared and blast_damage > 80.0,
		"slot=%s pin=%s cleared=%s blast=%.1f" % [grenade_slot_ok, pin_ok, pin_cleared, blast_damage])

	# --- grenade: the fuse burns while it is still in the hand --------------
	# Hold the button so the pin stays out; letting go would throw it.
	Input.action_press("fire")
	_arm("grenade")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.15)
	var cook_pulled := weapon.try_fire()
	await _wait(0.10)
	var cook_pin := cook_pulled and weapon.pin_pulled()
	var cook_start := weapon.fuse_left()
	var cook_grenades := weapon.grenades
	await _wait(0.60)
	var cook_running := weapon.fuse_left() < cook_start - 0.45
	# Hold it past the whole fuse: it must detonate in hand and cost one grenade.
	await _wait(weapon.data.fuse_time)
	var cook_result := not weapon.pin_pulled() and weapon.grenades == cook_grenades - 1
	Input.action_release("fire")
	_check(results, "grenade_cooks", cook_pin and cook_running and cook_result,
		"pin=%s left=%.2f->%.2f grenades=%d->%d" % [cook_pin, cook_start, weapon.fuse_left(), cook_grenades, weapon.grenades])

	# --- light machine gun: a hundred rounds, and it slows you down ----------
	_arm("m240")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.15)
	var lmg_ok := weapon.data.id == "m240" and weapon.data.mag_size == 100 and weapon.mag == 100
	var lmg_speed := player.weapon_speed_scale
	_check(results, "lmg_belt", lmg_ok and lmg_speed < 0.80,
		"mag=%d speed=%.2f reload=%.2f" % [weapon.mag, lmg_speed, weapon.data.reload_tactical])

	# --- damage numbers + the health bar over the target ---------------------
	hud.damage_number_count_reset()
	var meter := Target.new()
	meter.position = Vector3(0.0, 0.0, 6.0)
	add_child(meter)
	await _wait(0.20)
	_arm("rifle")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.15)
	player.global_position = Vector3(0.0, 0.2, 9.0)
	player.set_look(0.0, -3.0)
	await _wait(0.15)
	weapon.mag = weapon.data.mag_size
	weapon.try_fire()
	await _wait(0.25)
	var numbers_shown := hud.damage_number_count()
	var meter_ratio := meter.health_ratio()
	_check(results, "damage_numbers", numbers_shown > 0, "n=%d" % numbers_shown)
	_check(results, "target_health_bar", meter_ratio < 0.999 and meter_ratio > 0.0, "ratio=%.2f" % meter_ratio)
	meter.queue_free()

	# --- kill feedback: skull marker under the crosshair ---------------------
	hud.kill_skulls_clear()
	var mark_a := Target.new()
	mark_a.name = "SkullA"
	mark_a.position = Vector3(-2.0, 0.0, 4.0)
	add_child(mark_a)
	mark_a.destroyed.connect(hud.on_enemy_killed)
	var mark_b := Target.new()
	mark_b.name = "SkullB"
	mark_b.position = Vector3(0.6, 0.0, 4.0)
	add_child(mark_b)
	mark_b.destroyed.connect(hud.on_enemy_killed)
	await _wait(0.20)
	mark_a.apply_hit(500.0, mark_a.global_position + Vector3(0.0, 1.6, 0.0), Vector3.FORWARD, true)
	await _wait(0.12)
	var skull_gold := hud.kill_skull_count() == 1 and hud.last_kill_was_headshot()
	mark_b.apply_hit(500.0, mark_b.global_position + Vector3(0.0, 0.7, 0.0), Vector3.FORWARD, false)
	await _wait(0.12)
	var skull_two := hud.kill_skull_count() == 2 and not hud.last_kill_was_headshot()
	_check(results, "kill_skulls", skull_gold and skull_two,
		"gold=%s count=%d" % [skull_gold, hud.kill_skull_count()])

	# --- molotov: breaks on impact and leaves a burning pool -----------------
	_arm("molotov")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.15)
	var molotov_slot_ok := weapon.data.id == "molotov" and weapon.data.throw_style == "impact" and weapon.grenades == 2
	player.global_position = Vector3(0.0, 0.2, 9.0)
	player.set_look(0.0, -12.0)
	await _wait(0.10)
	var thrown := weapon.try_fire()
	await _wait(1.10)
	var patch_count := 0
	var molotov_count := 0
	for node in get_children():
		if node is FirePatch:
			patch_count += 1
		elif node is Molotov:
			molotov_count += 1
	if patch_count == 0 and molotov_count > 0:
		var flying := get_children().filter(func(n): return n is Molotov)
		if flying.size() > 0:
			print("[selftest] molotov still flying at ", (flying[0] as Node3D).global_position)
	_check(results, "molotov_impact", molotov_slot_ok and thrown and patch_count >= 1,
		"slot=%s thrown=%s patches=%d flying=%d" % [molotov_slot_ok, thrown, patch_count, molotov_count])

	# --- number keys must reach every slot ----------------------------------
	# Regression: the switch poller used to hardcode five action names, so keys
	# past the fifth never switched (the slot existed but was never read).
	var key_ok := true
	var key_log := ""
	for slot_index in [2, 1, 0]:
		_arm(["rifle", "p45", "grenade"][(slot_index + 1) % 3])
		await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.15)
		Input.action_press("weapon_%d" % (slot_index + 1))
		await _wait(0.20)
		Input.action_release("weapon_%d" % (slot_index + 1))
		await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.15)
		if weapon.slot != slot_index:
			key_ok = false
			key_log += " key%d->slot%d(want %d)" % [slot_index + 1, weapon.slot, slot_index]
	_check(results, "switch_keys", key_ok, key_log if not key_log.is_empty() else "keys 3/2/1 all reached their slot")

	# --- impact sparks must appear where the bullet landed -------------------
	# Regression: sparks used to be emitted before the node was placed, so every
	# burst was baked at the parent origin (the middle of the yard).
	_arm("rifle")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.15)
	var spark_origin_hits := 0
	var spark_far_hits := 0
	var spark_log := ""
	for probe: Vector3 in [Vector3(-6.0, 0.0, -8.0), Vector3(7.0, 0.0, -2.0), Vector3(-2.0, 0.0, -11.0)]:
		player.global_position = Vector3(probe.x, 0.2, probe.z + 4.0)
		player.set_look(0.0, -22.0)
		await _wait(0.15)
		weapon.mag = weapon.data.mag_size
		weapon.try_fire()
		await _wait(0.08)
		var burst := _newest_spark()
		if burst == null:
			spark_log += " no-burst"
			continue
		var at: Vector3 = burst.global_position
		spark_log += " (%.1f,%.1f)" % [at.x, at.z]
		if at.length() < 1.0:
			spark_origin_hits += 1
		elif absf(at.x - probe.x) < 3.0 and absf(at.z - probe.z) < 3.0:
			spark_far_hits += 1
	_check(results, "impact_sparks_local", spark_far_hits == 3 and spark_origin_hits == 0,
		"near=%d at_origin=%d%s" % [spark_far_hits, spark_origin_hits, spark_log])

	# --- molotov flames must sit on surfaces, with no scorch disc -----------
	# Build a fresh pool: flames are seeded by raycasts, so they must land on the
	# ground under the impact point rather than be drawn as a flat decal.
	var patch := FirePatch.new()
	patch.setup(1.8, 3.0, 4.0)
	patch.position = Vector3(4.0, 0.0, 2.0)
	add_child(patch)
	await _wait(0.30)
	var cluster_count := int(patch.call("emitter_count"))
	var scorch_meshes := 0
	for child in patch.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (child as MeshInstance3D).mesh
		if mesh is CylinderMesh:
			scorch_meshes += 1
	var cluster_heights := ""
	for node in patch.get_children():
		if node is Node3D and String(node.name).begins_with("@"):
			cluster_heights += " %.2f" % (node as Node3D).global_position.y
	_check(results, "fire_on_surfaces", cluster_count >= 8 and scorch_meshes == 0,
		"clusters=%d scorch=%d heights%s" % [cluster_count, scorch_meshes, cluster_heights])

	# --- sniper: scope zooms the camera and tightens the cone ---------------
	_arm("sr9")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.15)
	var sniper_ok := weapon.data.id == "sr9" and weapon.data.ads_fov > 0.0 and weapon.data.damage >= 90.0
	player.global_position = Vector3(0.0, 0.2, 9.0)
	player.set_look(0.0, -2.0)
	await _wait(0.20)
	var hip_fov := player.camera.fov
	var hip_spread := weapon.spread
	Input.action_press("aim")
	await _wait(0.55)
	var scoped_fov := player.camera.fov
	var ads := weapon.ads_amount()
	var scoped_spread := weapon.spread
	_check(results, "scoped_resting_spread", absf(scoped_spread - weapon.data.ads_spread_base) < 0.01,
		"ads=%.2f scoped_spread=%.3f (hip %.2f)" % [ads, scoped_spread, hip_spread])
	Input.action_release("aim")
	await _wait(0.55)
	var restored_fov := player.camera.fov
	_check(results, "sniper_scope",
		sniper_ok and ads > 0.85 and scoped_fov < 30.0 and restored_fov > 60.0 and scoped_spread < hip_spread * 0.5,
		"ads=%.2f fov %.1f->%.1f->%.1f spread %.2f->%.2f" % [ads, hip_fov, scoped_fov, restored_fov, hip_spread, scoped_spread])

	# --- sniper: one hit kills, and every shot needs a bolt cycle -----------
	var bolt_target := Target.new()
	bolt_target.position = Vector3(0.0, 0.0, 3.0)
	add_child(bolt_target)
	await _wait(0.20)
	player.global_position = Vector3(0.0, 0.2, 9.0)
	player.set_look(0.0, -4.0)
	weapon.mag = weapon.data.mag_size
	weapon._bolt_left = 0.0
	weapon._cooldown = 0.0
	Input.action_press("aim")
	await _wait(0.45)
	var fired_once := weapon.try_fire()
	await _wait(0.05)
	var bolt_running := weapon.is_cycling_bolt()
	var blocked := not weapon.try_fire()
	var one_shot_hp := bolt_target.health
	await _wait(weapon.data.bolt_time + 0.20)
	var bolt_done := not weapon.is_cycling_bolt()
	weapon._cooldown = 0.0
	var fired_again := weapon.try_fire()
	Input.action_release("aim")
	await _wait(0.30)
	_check(results, "sniper_bolt",
		fired_once and bolt_running and blocked and bolt_done and fired_again and one_shot_hp <= 0.0,
		"fired=%s bolt=%s blocked=%s done=%s again=%s target_hp=%.1f" %
		[fired_once, bolt_running, blocked, bolt_done, fired_again, one_shot_hp])
	bolt_target.queue_free()
	weapon._bolt_left = 0.0
	weapon.mag = weapon.data.mag_size

	# --- scope reports actual moving inaccuracy ---------------------------
	Input.action_press("aim")
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _wait(0.75)
	var moving_spread := weapon.spread
	var moving_blur := hud.scoped_blur_amount()
	Input.action_release("sprint")
	Input.action_release("move_forward")
	await _wait(0.85)
	var still_spread := weapon.spread
	var still_blur := hud.scoped_blur_amount()
	Input.action_release("aim")
	await _wait(0.25)
	_check(results, "scope_inaccuracy_matches_reticle", moving_spread > still_spread + 1.0
		and moving_blur > 0.65 and still_blur < 0.05,
		"moving=%.2f/%.2f still=%.2f/%.2f" % [moving_spread, moving_blur, still_spread, still_blur])

	# --- stamina: sprinting is a light drain, not a punishment --------------
	player.stamina = FpsPlayer.STAMINA_MAX
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _wait(1.0)
	var stamina_after := player.stamina
	Input.action_release("sprint")
	Input.action_release("move_forward")
	_check(results, "stamina_gentle", stamina_after > 85.0 and stamina_after < 96.0, "%.1f left after 1s sprint" % stamina_after)
	_arm("rifle")
	await _wait(Weapon.SWITCH_HOLSTER + Weapon.SWITCH_DRAW + 0.15)

	# --- backpack: Tab freezes input, and a slot can be re-armed -------------
	var loaded_ids := weapon.loadout_ids()
	inventory.open()
	await _wait(0.10)
	var backpack_open := inventory.is_open() and not player.input_enabled
	inventory.close()
	await _wait(0.10)
	var backpack_closed := not inventory.is_open() and player.input_enabled
	_check(results, "inventory_toggle", backpack_open and backpack_closed,
		"open=%s closed=%s" % [backpack_open, backpack_closed])
	inventory.open()
	# The rule must hold: a primary gun cannot be put in the item slot, and a
	# secondary cannot go in the primary slot.
	inventory.select_slot(2)
	inventory.assign_weapon("sr9")
	await _wait(0.05)
	var item_ok: WeaponData = weapon.slots[2]
	var rejected := item_ok.slot_kind == "item"
	inventory.select_slot(1)
	inventory.assign_weapon("s12")
	await _wait(0.05)
	var secondary_ok: WeaponData = weapon.slots[1]
	var rejected2 := secondary_ok.slot_kind == "secondary"
	inventory.select_slot(0)
	inventory.assign_weapon("sr9")
	await _wait(0.10)
	var swapped := false
	if weapon.slots.size() > 0:
		var first: WeaponData = weapon.slots[0]
		swapped = first.id == "sr9"
	inventory.close()
	weapon.apply_loadout(loaded_ids)
	await _wait(0.10)
	var restored_ids := weapon.loadout_ids()
	_check(results, "inventory_loadout", swapped and rejected and rejected2 and restored_ids == loaded_ids,
		"slot1=%s wrong_bucket_rejected=%s/%s restored=%s" %
		["sr9" if swapped else "?", rejected, rejected2, restored_ids == loaded_ids])

	_check_audio(results)
	_check_surfaces(results)

	var failed := 0
	for line: String in results:
		if line.begins_with("FAIL"):
			failed += 1
	print("[selftest] RESULTS %d/%d passed" % [results.size() - failed, results.size()])
	_quit(0 if failed == 0 else 1)
