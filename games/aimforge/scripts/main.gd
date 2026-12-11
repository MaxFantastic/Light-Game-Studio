extends Node3D

## AIMFORGE — a compact, self-contained aim trainer.
## The 3D arena, weapon, targets and every sound are generated at runtime.

enum Phase { MENU, COUNTDOWN, PLAYING, PAUSED, RESULTS }

const EYE_POSITION := Vector3(0.0, 1.65, 0.0)
const COUNTDOWN_SECONDS := 3.0
const LOOK_SCALE := 0.13
const ADS_FOV_SCALE := 0.74
const ADS_SENS_SCALE := 0.78
const SENS_SPEED_REFERENCE := 1800.0
const SENS_DISTANCE_REFERENCE := 1100.0
const TRACK_SAMPLE_STEP := 0.1
const MAX_COMBO := 11

var _save: AimSave
var _ui: AimUI
var _sfx: AimSfx
var _arena: AimArena
var _camera: Camera3D
var _weapon: AimWeapon
var _range: AimRange
var _beam: Node3D

var _phase := Phase.MENU
var _mode: Dictionary = AimModes.MODES[0]
var _mode_id := "gridshot"

var _time_left := 0.0
var _round_duration := 0.0
var _countdown_left := 0.0
var _count_label := ""
var _elapsed := 0.0
var _menu_time := 0.0
var _world_time := 0.0

var _score := 0.0
var _shots := 0
var _hits := 0
var _combo := 0
var _best_combo := 0
var _reaction_sum := 0.0
var _reaction_count := 0
var _spread := 0.0
var _hud_timer := 0.0
var _camera_shake := 0.0
var _last_combo_milestone := 0

var _yaw := 0.0
var _pitch := 0.0
var _ads := false
var _aim_speed := 0.0
var _aim_distance := 0.0
var _last_motion_usec := 0

var _track_beam := false
var _track_lock := 0.0
var _track_sample_timer := 0.0
var _track_pop_timer := 0.0
var _track_pop_score := 0.0
var _track_sfx_timer := 0.0

var _selftest := false
var _autoplay := false
var _autoplay_play := false
var _autoplay_timer := 0.0
var _selftest_checks := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_selftest = args.has("--selftest") or args.has("selftest")
	_autoplay = args.has("--autoplay") or args.has("autoplay")

	var save_path := AimSave.DEFAULT_PATH
	if _selftest:
		save_path = "res://aimforge_selftest.cfg"
		_remove_user_file(save_path)
	elif _autoplay:
		save_path = "res://aimforge_autoplay.cfg"
		_remove_user_file(save_path)
	_save = AimSave.new(save_path)

	_build_world()

	_sfx = AimSfx.new()
	_sfx.name = "Sfx"
	add_child(_sfx)
	_sfx.apply_volume(float(_save.settings.get("volume", 0.72)))

	_ui = AimUI.new()
	_ui.name = "Interface"
	_ui.save_data = _save
	_ui.sfx = _sfx
	add_child(_ui)

	_ui.start_requested.connect(_on_start_requested)
	_ui.mode_selected.connect(_on_mode_selected)
	_ui.quit_requested.connect(_on_quit_requested)
	_ui.resume_requested.connect(_on_resume_requested)
	_ui.restart_requested.connect(_on_restart_requested)
	_ui.abandon_requested.connect(_on_abandon_requested)
	_ui.settings_closed.connect(_on_settings_closed)
	_ui.setting_changed.connect(_on_setting_changed)
	_ui.reset_settings_requested.connect(_on_reset_settings_requested)

	_enter_menu()
	_focus_window()

	if _selftest:
		call_deferred("_run_selftest")
	elif _autoplay:
		call_deferred("_run_autoplay")


func _build_world() -> void:
	_arena = AimArena.new()
	_arena.name = "Arena"
	_arena.set_theme(String(_save.settings.get("room_theme", "dark")))
	add_child(_arena)

	_camera = Camera3D.new()
	_camera.name = "PlayerEye"
	_camera.position = EYE_POSITION
	_camera.fov = float(_save.settings.get("fov", 75.0))
	_camera.near = 0.03
	_camera.far = 80.0
	add_child(_camera)
	_camera.current = true

	_weapon = AimWeapon.new()
	_weapon.name = "TrainerRifle"
	_camera.add_child(_weapon)

	# A tiny, close-range fill rig makes the dark viewmodel readable without
	# spilling much light into the training hall.
	var view_fill := OmniLight3D.new()
	view_fill.name = "ViewmodelFill"
	view_fill.light_color = Color("#a9cfff")
	view_fill.light_energy = 0.95
	view_fill.omni_range = 1.5
	view_fill.shadow_enabled = false
	view_fill.position = Vector3(0.34, 0.16, -0.22)
	_camera.add_child(view_fill)

	var view_rim := OmniLight3D.new()
	view_rim.name = "ViewmodelRim"
	view_rim.light_color = Color("#ff9a58")
	view_rim.light_energy = 0.45
	view_rim.omni_range = 1.1
	view_rim.shadow_enabled = false
	view_rim.position = Vector3(-0.34, -0.08, -0.15)
	_camera.add_child(view_rim)

	_range = AimRange.new()
	_range.name = "TargetField"
	add_child(_range)
	_range.target_missed.connect(_on_target_missed)

	_build_beam()


func _build_beam() -> void:
	_beam = Node3D.new()
	_beam.name = "TrackingBeam"
	add_child(_beam)

	var outer := MeshInstance3D.new()
	var outer_mesh := CylinderMesh.new()
	outer_mesh.top_radius = 0.024
	outer_mesh.bottom_radius = 0.024
	outer_mesh.height = 1.0
	outer_mesh.radial_segments = 8
	outer_mesh.rings = 1
	outer.mesh = outer_mesh
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outer.material_override = _beam_material(Color(0.22, 0.91, 1.0, 0.11), 1.4)
	_beam.add_child(outer)

	var inner := MeshInstance3D.new()
	var inner_mesh := CylinderMesh.new()
	inner_mesh.top_radius = 0.007
	inner_mesh.bottom_radius = 0.007
	inner_mesh.height = 1.0
	inner_mesh.radial_segments = 6
	inner_mesh.rings = 1
	inner.mesh = inner_mesh
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inner.material_override = _beam_material(Color(0.72, 0.98, 1.0, 0.85), 3.0)
	_beam.add_child(inner)

	_beam.visible = false


func _beam_material(tint: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = Color(tint.r, tint.g, tint.b)
	material.emission_energy_multiplier = energy
	return material


func _focus_window() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		DisplayServer.window_set_title("AIMFORGE // 准星计划")


func _process(delta: float) -> void:
	_world_time += delta
	if _spread > 0.0:
		_spread = move_toward(_spread, 0.0, delta * 30.0)

	if _phase == Phase.PLAYING:
		_aim_speed = move_toward(_aim_speed, 0.0, delta * 5200.0)
		# Distance gain is a swipe-length accumulator: hold it while the mouse is
		# moving, then bleed it away once the hand has actually stopped.
		if _last_motion_usec == 0 or Time.get_ticks_usec() - _last_motion_usec > 120000:
			_aim_distance = move_toward(_aim_distance, 0.0, delta * 1600.0)
		_set_ads(Input.is_action_pressed("aim"))
		_weapon.update_weapon(delta)
		_update_camera_fov(delta)
		_process_gameplay(delta)
	elif _phase == Phase.COUNTDOWN:
		_weapon.update_weapon(delta)
		_update_camera_fov(delta)
		_camera.rotation = Vector3.ZERO
		_process_countdown(delta)
	elif _phase == Phase.MENU:
		_weapon.update_weapon(delta)
		_update_camera_fov(delta)
		_menu_time += delta
		_update_menu_camera()
		_range.update_preview(delta, _menu_time)
	elif _phase == Phase.PAUSED:
		_weapon.update_weapon(delta)
		_update_camera_fov(delta)
	else:
		_weapon.update_weapon(delta)
		_update_camera_fov(delta)
	_update_camera_feedback(delta)


func _set_ads(value: bool) -> void:
	if value == _ads:
		return
	_ads = value
	_weapon.set_ads(_ads)
	_ui.set_crosshair_ads(_ads)


func _update_camera_fov(delta: float) -> void:
	var base := float(_save.settings.get("fov", 75.0))
	var target := base
	if _ads and _phase == Phase.PLAYING:
		target = base * ADS_FOV_SCALE
	_camera.fov = lerpf(_camera.fov, target, 1.0 - exp(-delta * 16.0))


func _reset_camera_feedback() -> void:
	_camera_shake = 0.0
	if _camera != null:
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0
		_camera.rotation.z = 0.0


func _camera_punch(amount: float) -> void:
	if _phase != Phase.PLAYING:
		return
	_camera_shake = clampf(_camera_shake + amount, 0.0, 1.0)


func _update_camera_feedback(delta: float) -> void:
	if _camera == null:
		return
	if _phase != Phase.PLAYING:
		_camera_shake = 0.0
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0
		_camera.rotation.z = 0.0
		return
	_camera_shake = move_toward(_camera_shake, 0.0, delta * 4.8)
	var force := _camera_shake * _camera_shake
	# Purely presentational: offsets never touch the aim ray or the mouse math.
	_camera.h_offset = sin(_world_time * 97.0) * force * 0.018
	_camera.v_offset = cos(_world_time * 83.0 + 0.7) * force * 0.014
	_camera.rotation.z = sin(_world_time * 71.0) * force * 0.0045


func _update_menu_camera() -> void:
	var yaw := sin(_menu_time * 0.13) * 0.038
	var pitch := sin(_menu_time * 0.19 + 1.2) * 0.018 - 0.008
	_camera.rotation = Vector3(pitch, yaw, 0.0)


# --- round flow -----------------------------------------------------------

func _enter_menu() -> void:
	_phase = Phase.MENU
	_mode_id = _ui.selected_mode if _ui.selected_mode != "" else "gridshot"
	_mode = AimModes.mode(_mode_id)
	_hide_beam()
	_track_beam = false
	_range.stop_round()
	_range.configure(_mode, _camera, float(_save.settings.get("target_scale", 1.0)))
	_range.start_preview()
	_ui.show_menu()
	_weapon.reset_pose()
	weapon_ads_off()
	_reset_camera_feedback()
	_menu_time = 0.0
	_ads = false
	_ui.set_crosshair_ads(false)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _camera != null:
		_camera.fov = float(_save.settings.get("fov", 75.0))


func weapon_ads_off() -> void:
	_weapon.set_ads(false)


func _start_round() -> void:
	_phase = Phase.COUNTDOWN
	_mode_id = _ui.selected_mode if _ui.selected_mode != "" else "gridshot"
	_mode = AimModes.mode(_mode_id)
	_round_duration = float(_mode.get("duration", 60.0))
	_time_left = _round_duration
	_countdown_left = COUNTDOWN_SECONDS
	_count_label = "3"
	_elapsed = 0.0
	_score = 0.0
	_shots = 0
	_hits = 0
	_combo = 0
	_best_combo = 0
	_reaction_sum = 0.0
	_reaction_count = 0
	_spread = 0.0
	_track_beam = false
	_track_lock = 0.0
	_track_sample_timer = 0.0
	_track_pop_timer = 0.0
	_track_pop_score = 0.0
	_track_sfx_timer = 0.0
	_ads = false
	_last_combo_milestone = 0
	_reset_aim_dynamics()
	_reset_camera_feedback()
	_weapon.reset_pose()
	_weapon.set_ads(false)
	_hide_beam()
	_camera.rotation = Vector3.ZERO
	_camera.fov = float(_save.settings.get("fov", 75.0))
	_range.stop_round()
	_range.configure(_mode, _camera, float(_save.settings.get("target_scale", 1.0)))
	_ui.set_crosshair_ads(false)
	_ui.set_crosshair_spread(0.0)
	_ui.show_countdown(_mode)
	_ui.set_countdown("3", "准备")
	_ui.update_hud(_hud_snapshot())
	_sfx.play("count", 1.0, -5.0)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process_countdown(delta: float) -> void:
	_countdown_left -= delta
	var elapsed := COUNTDOWN_SECONDS - _countdown_left
	var label := "3"
	if elapsed >= 2.4:
		label = "GO"
	elif elapsed >= 1.6:
		label = "1"
	elif elapsed >= 0.8:
		label = "2"

	if label != _count_label:
		_count_label = label
		if label == "GO":
			_ui.set_countdown("GO", "开火")
			_sfx.play("go", 1.0, -3.0)
		else:
			_ui.set_countdown(label, "准备")
			_sfx.play("count", 1.0, -5.0)

	if _countdown_left <= 0.0:
		_begin_play()


func _begin_play() -> void:
	if _phase != Phase.COUNTDOWN:
		return
	_phase = Phase.PLAYING
	_range.start_round()
	_ui.show_hud(_mode)
	_update_hud(true)
	_sfx.play("go", 1.04, -2.0)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process_gameplay(delta: float) -> void:
	_time_left -= delta
	_elapsed += delta
	_camera.rotation = Vector3(_pitch, _yaw, 0.0)
	_ui.set_crosshair_spread(_spread)
	_range.update_round(delta, _elapsed)

	if _mode.get("spawn", "") == "track":
		_process_tracking(delta)

	if _autoplay and _autoplay_play:
		_process_autoplay(delta)

	_hud_timer += delta
	if _hud_timer >= 0.05:
		_update_hud()

	if _time_left <= 0.0:
		_finish_round()


func _finish_round() -> void:
	if _phase != Phase.PLAYING:
		return
	_phase = Phase.RESULTS
	_time_left = maxf(_time_left, 0.0)
	_range.stop_round()
	_hide_beam()
	_track_beam = false
	_weapon.set_ads(false)
	_ads = false
	_reset_camera_feedback()
	_ui.set_crosshair_ads(false)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var final_score := int(round(_score))
	var actual_duration := clampf(_round_duration - _time_left, 0.0, _round_duration)
	if actual_duration <= 0.01:
		actual_duration = _round_duration
	var avg_reaction := 0.0
	if _reaction_count > 0:
		avg_reaction = _reaction_sum / float(_reaction_count)

	var added := _save.session_summary(
		_mode_id,
		final_score,
		_hits,
		_shots,
		actual_duration,
		_best_combo
	)

	var summary := {
		"score": final_score,
		"rank": int(added.get("rank", 0)),
		"best": int(added.get("best", 0)),
		"previous_best": int(added.get("previous_best", 0)),
		"new_best": bool(added.get("new_best", false)),
		"accuracy": _accuracy(),
		"avg_reaction": avg_reaction,
		"best_streak": _best_combo,
		"hits": _hits,
		"shots": _shots,
		"duration": actual_duration,
		"history": _save.history_for(_mode_id),
	}
	_ui.show_results(summary, _mode)
	_sfx.play("finish", 1.0, -4.0)
	_autoplay_play = false
	if bool(added.get("new_best", false)):
		get_tree().create_timer(0.5).timeout.connect(_play_record_sting)


func _play_record_sting() -> void:
	if _phase == Phase.RESULTS:
		_sfx.play("record", 1.0, -2.0)


func _pause_round() -> void:
	if _phase != Phase.PLAYING:
		return
	_phase = Phase.PAUSED
	if _track_beam:
		_track_beam = false
		_sfx.play("beam_off", 1.0, -8.0)
	_hide_beam()
	_weapon.set_ads(false)
	_ads = false
	_reset_aim_dynamics()
	_ui.show_pause(_mode)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _resume_round() -> void:
	if _phase != Phase.PAUSED:
		return
	_phase = Phase.PLAYING
	_reset_aim_dynamics()
	_ui.show_hud(_mode)
	_update_hud(true)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _return_to_menu() -> void:
	_enter_menu()


func _on_start_requested() -> void:
	if _phase != Phase.MENU or _ui.current_screen != "menu":
		return
	_sfx.play("ui", 1.0, -8.0)
	_start_round()


func _on_mode_selected(mode_id: String) -> void:
	if _phase != Phase.MENU:
		return
	_mode_id = mode_id
	_mode = AimModes.mode(mode_id)
	_range.configure(_mode, _camera, float(_save.settings.get("target_scale", 1.0)))
	_range.start_preview()
	_menu_time = 0.0
	_camera.fov = float(_save.settings.get("fov", 75.0))


func _on_resume_requested() -> void:
	if _phase == Phase.PAUSED and _ui.current_screen == "pause":
		_sfx.play("ui", 1.0, -8.0)
		_resume_round()


func _on_restart_requested() -> void:
	if _phase == Phase.MENU or _ui.current_screen in ["settings", "stats"]:
		return
	_sfx.play("ui", 1.06, -8.0)
	_start_round()


func _on_abandon_requested() -> void:
	if _phase in [Phase.PAUSED, Phase.RESULTS]:
		_sfx.play("ui", 0.94, -8.0)
		_enter_menu()


func _on_quit_requested() -> void:
	if _phase != Phase.MENU:
		return
	_save.save_data()
	_sfx.play("ui", 0.9, -8.0)
	get_tree().quit(0)


func _on_settings_closed() -> void:
	if _phase == Phase.MENU:
		_range.configure(_mode, _camera, float(_save.settings.get("target_scale", 1.0)))
		_range.start_preview()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_setting_changed(key: String, value: Variant) -> void:
	_save.set_setting(key, value)
	_save.save_data()
	if key == "volume":
		_sfx.apply_volume(float(value))
	elif key == "fov":
		_camera.fov = float(value)
	elif key == "room_theme":
		_arena.set_theme(String(value))
	elif key == "target_scale" and _phase == Phase.MENU:
		_range.configure(_mode, _camera, float(value))
		_range.start_preview()


func _on_reset_settings_requested() -> void:
	_save.reset_settings()
	_ui.refresh_settings(_save.settings)
	_sfx.apply_volume(float(_save.settings.get("volume", 0.72)))
	_camera.fov = float(_save.settings.get("fov", 75.0))
	_arena.set_theme(String(_save.settings.get("room_theme", "dark")))
	if _phase == Phase.MENU:
		_range.configure(_mode, _camera, float(_save.settings.get("target_scale", 1.0)))
		_range.start_preview()
	_ui.toast("设置已恢复默认", AimModes.CYAN)


# --- shooting and tracking -------------------------------------------------

func _fire_click() -> void:
	if _phase != Phase.PLAYING:
		return
	if _mode.get("spawn", "") == "track":
		return
	var origin := _camera.global_position
	var direction := -_camera.global_transform.basis.z.normalized()
	_weapon.fire()
	_sfx.play_shot()
	_camera_punch(0.10)
	_spread = minf(_spread + 1.6, 8.0)
	var result := _range.shoot(origin, direction)
	var hit: bool = bool(result.get("hit", false))
	var far_point := origin + direction * 22.0

	if not hit:
		_shots += 1
		_combo = 0
		_last_combo_milestone = 0
		_sfx.play_miss()
		_range.spawn_shot_trace(_weapon.muzzle_position(), far_point, Color(1.0, 0.48, 0.28), false)
		return

	var point: Vector3 = result.get("position", far_point)
	var reaction: float = float(result.get("reaction", 0.0))
	var precision: float = float(result.get("precision", 0.0))
	var bullseye := precision >= 0.72
	var fast := reaction > 0.0 and reaction < 0.36
	var critical := bullseye or fast
	_shots += 1
	_hits += 1
	_combo += 1
	_best_combo = maxi(_best_combo, _combo)
	if reaction > 0.0:
		_reaction_sum += reaction
		_reaction_count += 1

	var multiplier := _multiplier()
	var speed_factor := clampf(1.0 - reaction / 1.3, 0.0, 1.0)
	var points := int(round((float(_mode.get("base", 100)) + float(_mode.get("bonus", 0)) * speed_factor) * multiplier))
	_score += float(points)
	_spread = minf(_spread + 1.1, 9.0)

	_ui.hit_feedback(critical, Color("#ffd36a") if bullseye else _mode_color())
	_sfx.play_impact(bullseye)
	_camera_punch(0.62 if bullseye else (0.38 if fast else 0.26))
	_range.spawn_shot_trace(_weapon.muzzle_position(), point, Color(1.0, 0.82, 0.54), true)

	var detail := "精准命中"
	if multiplier > 1.0:
		detail = "连击 ×%.2f" % multiplier
	if fast:
		detail = "瞬时反应"
	if bullseye:
		detail = "核心命中"
	var screen_position := _screen_position_for(point)
	_ui.pop_score("+%d" % points, detail, screen_position, _mode_color(), bullseye)
	if _combo >= 10 and _combo % 10 == 0 and _combo != _last_combo_milestone:
		_last_combo_milestone = _combo
		_sfx.play_combo(_combo)
		_ui.toast("连击 %d  ·  倍率 ×%.2f" % [_combo, multiplier], AimModes.LIME)
	_update_hud(true)


func _process_tracking(delta: float) -> void:
	var pressed := Input.is_action_pressed("fire")
	if pressed and not _track_beam:
		_track_beam = true
		_track_sample_timer = 0.0
		_track_pop_timer = 0.0
		_track_pop_score = 0.0
		_track_sfx_timer = 0.0
		_sfx.play("beam_on", 1.0, -8.0)
	elif not pressed and _track_beam:
		_track_beam = false
		_hide_beam()
		_sfx.play("beam_off", 1.0, -8.0)
		_track_lock = move_toward(_track_lock, 0.0, delta * 5.0)
		return

	if not _track_beam:
		_track_lock = move_toward(_track_lock, 0.0, delta * 5.0)
		return

	var origin := _camera.global_position
	var direction := -_camera.global_transform.basis.z.normalized()
	var target := _range.track_target(origin, direction)
	var beam_end := origin + direction * 18.0
	if target != null:
		beam_end = target.global_position
	_show_beam(_weapon.muzzle_position(), beam_end)

	var on_target := target != null
	if on_target:
		_track_lock = move_toward(_track_lock, 1.0, delta * 7.0)
		var track_gain := float(_mode.get("base", 120)) * delta * _track_score_multiplier()
		_score += track_gain
		_track_pop_score += track_gain
		_track_pop_timer += delta
		_track_sfx_timer += delta
		if _track_sfx_timer >= 0.33:
			_track_sfx_timer = 0.0
			_sfx.play("hit", 1.35, -19.0)
			_sfx.play("hit_body", 0.82, -25.0)
		if _track_pop_timer >= 0.45:
			_track_pop_timer = 0.0
			var pop := int(round(_track_pop_score))
			if pop > 0:
				_ui.pop_score("+%d" % pop, "光束锁定 ×%.2f" % _track_score_multiplier(), _screen_position_for(beam_end), AimModes.LIME)
				_track_pop_score = 0.0
	else:
		_track_lock = move_toward(_track_lock, 0.0, delta * 7.0)

	_track_sample_timer += delta
	while _track_sample_timer >= TRACK_SAMPLE_STEP:
		_track_sample_timer -= TRACK_SAMPLE_STEP
		_shots += 1
		if on_target:
			_hits += 1
			_combo = mini(_combo + 1, 999)
			_best_combo = maxi(_best_combo, _combo)
		else:
			_combo = 0


func _track_score_multiplier() -> float:
	# Tracking rewards an unbroken hold: the beam-lock term comes online almost
	# immediately, while the long combo term climbs across a clean 12 seconds.
	return 1.0 + 0.55 * clampf(_track_lock, 0.0, 1.0) + 0.45 * clampf(float(_combo) / 120.0, 0.0, 1.0)


func _on_target_missed(at: Vector3) -> void:
	if _phase != Phase.PLAYING:
		return
	_shots += 1
	_combo = 0
	_last_combo_milestone = 0
	_sfx.play("miss", 0.88, -12.0)
	_sfx.play("whiff", 0.80, -19.0)
	_ui.pop_score("MISS", "反应超时", _screen_position_for(at), AimModes.MAGENTA)
	_update_hud(true)


func _show_beam(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 0.02:
		_beam.visible = false
		return
	var direction := (to - from).normalized()
	var basis := Basis(Quaternion(Vector3.UP, direction))
	_beam.global_transform = Transform3D(basis, (from + to) * 0.5)
	_beam.scale = Vector3(1.0, length, 1.0)
	_beam.visible = true


func _hide_beam() -> void:
	if _beam != null:
		_beam.visible = false


func _process_autoplay(delta: float) -> void:
	_autoplay_timer -= delta
	if _autoplay_timer > 0.0:
		return
	_autoplay_timer = 0.15
	var candidates: Array[AimTarget] = []
	for target: AimTarget in _range.targets:
		if is_instance_valid(target) and target.active and not target.preview:
			candidates.append(target)
	if candidates.is_empty():
		return
	var target := candidates[randi() % candidates.size()]
	var point := target.global_position
	var direction := (point - _camera.global_position).normalized()
	_yaw = atan2(-direction.x, -direction.z)
	_pitch = asin(clampf(direction.y, -1.0, 1.0))
	_camera.rotation = Vector3(_pitch, _yaw, 0.0)
	_camera.force_update_transform()
	_fire_click()


# --- HUD helpers -----------------------------------------------------------

func _accuracy() -> float:
	if _shots <= 0:
		return 0.0
	return float(_hits) / float(_shots) * 100.0


func _multiplier() -> float:
	if _mode.get("spawn", "") == "track":
		return 1.0
	var steps := clampi(_combo - 1, 0, 10)
	return 1.0 + 0.1 * float(steps)


func _mode_color() -> Color:
	return _mode.get("color", AimModes.ORANGE)


func _hud_snapshot() -> Dictionary:
	return {
		"time": maxf(_time_left, 0.0),
		"score": int(round(_score)),
		"accuracy": _accuracy(),
		"hits": _hits,
		"shots": _shots,
		"combo": _combo if _mode.get("spawn", "") != "track" else 0,
		"multiplier": _multiplier(),
		"tracking": _track_lock,
		"best": _save.best_for(_mode_id),
		"fps": Engine.get_frames_per_second(),
	}


func _update_hud(force: bool = false) -> void:
	if _ui == null:
		return
	if not force and _hud_timer < 0.05:
		return
	_hud_timer = 0.0
	_ui.update_hud(_hud_snapshot())


func _screen_position_for(world_position: Vector3) -> Vector2:
	var screen := _camera.unproject_position(world_position)
	var view := get_viewport().get_visible_rect().size
	screen.x = clampf(screen.x, 80.0, view.x - 80.0)
	screen.y = clampf(screen.y, 60.0, view.y - 80.0)
	return screen


# --- input ----------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		_toggle_fullscreen()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("pause"):
		_handle_pause_input()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("restart"):
		if _phase in [Phase.PLAYING, Phase.PAUSED, Phase.RESULTS] and _ui.current_screen not in ["settings", "stats"]:
			_on_restart_requested()
			get_viewport().set_input_as_handled()
		return

	if _phase == Phase.MENU and _ui.current_screen == "menu" and _handle_menu_shortcut(event):
		get_viewport().set_input_as_handled()
		return

	if _phase != Phase.PLAYING:
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_aim(event.relative)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("fire") and not event.is_echo():
		if _mode.get("spawn", "") != "track":
			_fire_click()
		get_viewport().set_input_as_handled()


func _handle_menu_shortcut(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if key >= KEY_1 and key <= KEY_6:
			var index := int(key - KEY_1)
			_ui.select_mode(String(AimModes.MODES[index]["id"]))
			return true
		if key == KEY_KP_1:
			_ui.select_mode(String(AimModes.MODES[0]["id"]))
			return true
		if key == KEY_ENTER or key == KEY_KP_ENTER:
			var focus := get_viewport().gui_get_focus_owner()
			# A focused normal button owns Enter (quit/settings), but a drill card
			# should not require clicking START after choosing with the keyboard.
			if focus == null or focus is AimModeCard:
				_on_start_requested()
				return true
	elif event is InputEventMouseButton and event.pressed:
		var wheel := (event as InputEventMouseButton).button_index
		if wheel == MOUSE_BUTTON_WHEEL_UP or wheel == MOUSE_BUTTON_WHEEL_DOWN:
			var step := -1 if wheel == MOUSE_BUTTON_WHEEL_UP else 1
			var current := AimModes.mode_index(_ui.selected_mode)
			var next := posmod(current + step, AimModes.MODES.size())
			_ui.select_mode(String(AimModes.MODES[next]["id"]))
			return true
	return false


func _aim(relative: Vector2) -> void:
	var now := Time.get_ticks_usec()
	var motion_dt := 1.0 / 120.0
	if _last_motion_usec > 0:
		motion_dt = clampf(float(now - _last_motion_usec) / 1000000.0, 0.001, 0.12)
	var instant_speed := minf(relative.length() / motion_dt, 8000.0)
	if _aim_speed <= 0.0:
		_aim_speed = instant_speed
	else:
		_aim_speed = lerpf(_aim_speed, instant_speed, 0.35)
	_aim_distance = minf(_aim_distance + relative.length(), 2400.0)
	_last_motion_usec = now

	var sensitivity := float(_save.settings.get("sensitivity", 0.55))
	var curve_mode := String(_save.settings.get("sensitivity_mode", "fixed"))
	var factor := LOOK_SCALE * sensitivity
	factor *= _sensitivity_curve(curve_mode, _aim_speed, _aim_distance)
	if _ads:
		factor *= ADS_SENS_SCALE
	if _camera.fov > 0.0:
		factor *= _camera.fov / 75.0
	var invert := bool(_save.settings.get("invert_y", false))
	_yaw -= relative.x * factor * 0.01
	_pitch -= relative.y * factor * 0.01 * (-1.0 if invert else 1.0)
	_pitch = clampf(_pitch, deg_to_rad(-86.0), deg_to_rad(86.0))
	_weapon.add_look(relative)
	_camera.rotation = Vector3(_pitch, _yaw, 0.0)


func _sensitivity_curve(mode: String, speed: float, distance: float) -> float:
	match mode:
		"velocity":
			var speed_ratio := clampf(speed / SENS_SPEED_REFERENCE, 0.0, 1.0)
			return 1.0 + 0.85 * pow(speed_ratio, 1.15)
		"distance":
			var distance_ratio := clampf(distance / SENS_DISTANCE_REFERENCE, 0.0, 1.0)
			return 1.0 + 1.0 * pow(distance_ratio, 0.85)
	return 1.0


func _reset_aim_dynamics() -> void:
	_aim_speed = 0.0
	_aim_distance = 0.0
	_last_motion_usec = 0


func _handle_pause_input() -> void:
	if _ui.current_screen in ["settings", "stats"]:
		if _ui.close_current_modal():
			return
	match _phase:
		Phase.PLAYING:
			_sfx.play("ui", 0.92, -8.0)
			_pause_round()
		Phase.PAUSED:
			if _ui.current_screen == "pause":
				_resume_round()
		Phase.RESULTS:
			_sfx.play("ui", 0.92, -8.0)
			_return_to_menu()
		Phase.COUNTDOWN:
			_return_to_menu()
		Phase.MENU:
			pass


func _toggle_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _phase == Phase.PLAYING and not _autoplay and not _selftest and _ui != null:
			_pause_round()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _save != null:
			_save.save_data()


# --- automation ------------------------------------------------------------

func _remove_user_file(path: String) -> void:
	if FileAccess.file_exists(path):
		var absolute := ProjectSettings.globalize_path(path)
		var error := DirAccess.remove_absolute(absolute)
		if error != OK:
			push_warning("AIMFORGE: could not remove temporary save %s (error %d)" % [path, error])


func _run_selftest() -> void:
	var failures: Array[String] = []
	_selftest_checks = 0
	print("[selftest] AIMFORGE booting internal checks...")

	_expect(_save.settings.get("fov", 0.0) == 75.0, "default FOV is 75", failures)
	_expect(String(_save.settings.get("sensitivity_mode", "")) == "fixed", "default sensitivity curve is fixed", failures)
	_expect(String(_save.settings.get("room_theme", "")) == "dark", "default room theme is dark", failures)
	_save.set_setting("room_theme", "neon")
	_expect(String(_save.settings.get("room_theme", "")) == "dark", "invalid room theme falls back to dark", failures)
	_arena.set_theme("light")
	_expect(_arena.theme_id == "light", "arena rebuilds in light theme", failures)
	_expect(_arena.get_child_count() > 0, "light theme keeps generated geometry", failures)
	_arena.set_theme("dark")
	_expect(_arena.theme_id == "dark", "arena restores dark theme", failures)
	_save.set_setting("room_theme", "light")
	_save.save_data()
	var theme_reload := AimSave.new(_save.path)
	_expect(String(theme_reload.settings.get("room_theme", "")) == "light", "room theme persists", failures)
	_save.set_setting("room_theme", "dark")
	_expect(AimModes.SENSITIVITY_MODES.size() == 3, "three sensitivity curves registered", failures)
	_expect(is_equal_approx(_sensitivity_curve("fixed", 1800.0, 1100.0), 1.0), "fixed curve is linear", failures)
	_expect(is_equal_approx(_sensitivity_curve("velocity", 1800.0, 0.0), 1.85), "velocity curve reaches its cap", failures)
	_expect(is_equal_approx(_sensitivity_curve("distance", 0.0, 1100.0), 2.0), "distance curve reaches its cap", failures)
	_save.set_setting("sensitivity_mode", "not_a_curve")
	_expect(String(_save.settings.get("sensitivity_mode", "")) == "fixed", "invalid curve falls back to fixed", failures)
	_save.set_setting("sensitivity_mode", "fixed")
	_reset_aim_dynamics()
	_yaw = 0.0
	_pitch = 0.0
	_aim(Vector2(100.0, 0.0))
	var fixed_gain := absf(_yaw)
	_save.set_setting("sensitivity_mode", "velocity")
	_reset_aim_dynamics()
	_yaw = 0.0
	_pitch = 0.0
	_aim(Vector2(100.0, 0.0))
	_expect(absf(_yaw) > fixed_gain * 1.5, "velocity curve accelerates live aim", failures)
	_save.set_setting("sensitivity_mode", "distance")
	_save.save_data()
	var curve_reload := AimSave.new(_save.path)
	_expect(String(curve_reload.settings.get("sensitivity_mode", "")) == "distance", "sensitivity curve persists", failures)
	_save.set_setting("sensitivity_mode", "fixed")
	_reset_aim_dynamics()
	_yaw = 0.0
	_pitch = 0.0
	_camera.rotation = Vector3.ZERO
	_expect(_save.best_for("gridshot") == 0, "fresh profile has no PB", failures)
	_expect(AimModes.MODES.size() == 6, "six drills registered", failures)
	_expect(AimModes.format_number(1234567) == "1,234,567", "score formatting", failures)
	_expect(AimModes.rank_index(0, "gridshot") == 0, "zero score is ROOKIE", failures)
	_expect(AimModes.rank_index(999999, "gridshot") == 6, "high score is ASCENDANT", failures)

	var first := _save.session_summary("gridshot", 5000, 40, 55, 30.0, 8)
	_expect(bool(first.get("new_best", false)) == true, "first score becomes PB", failures)
	_expect(_save.best_for("gridshot") == 5000, "PB persisted in memory", failures)
	var second := _save.session_summary("gridshot", 4500, 36, 50, 30.0, 6)
	_expect(bool(second.get("new_best", false)) == false, "lower score does not replace PB", failures)
	_expect(_save.best_for("gridshot") == 5000, "PB unchanged", failures)
	_expect(_save.total_plays() == 2, "play count updated", failures)
	_expect(_save.save_data(), "save file writes to disk", failures)
	var reloaded := AimSave.new(_save.path)
	_expect(reloaded.loaded_from_disk, "saved profile reloads from disk", failures)
	_expect(reloaded.best_for("gridshot") == 5000, "reloaded PB survives restart", failures)
	var portable := AimSave.new("user://aimforge_path_test.cfg", "res://aimforge_selftest_fallback.cfg")
	portable.profile["plays"] = 3
	_expect(portable.save_data(), "save path is writable or falls back", failures)
	_expect(FileAccess.file_exists(portable.path), "save file exists on the chosen path", failures)
	_remove_user_file(portable.path)
	_save.reset_settings()
	_expect(_save.settings.get("fov", 0.0) == 75.0, "settings reset", failures)
	_expect(_save.best_for("gridshot") == 5000, "settings reset preserves PB", failures)

	var audio := AimAudio.new()
	for sound_name: String in ["shot", "hit", "hit_body", "crit", "combo", "whiff", "ambient"]:
		var stream: AudioStream = audio.get_sound(sound_name)
		_expect(stream != null and stream.get_length() > 0.05, "audio %s has body" % sound_name, failures)

	var preview := _save.history_for("gridshot")
	_expect(preview.size() == 2, "history records sessions", failures)
	_expect(_arena.get_child_count() > 0, "arena generated geometry", failures)
	_expect(_camera.current, "player camera is current", failures)

	var key_event := InputEventKey.new()
	key_event.pressed = true
	key_event.keycode = KEY_4
	var shortcut_handled := _handle_menu_shortcut(key_event)
	_expect(shortcut_handled and _ui.selected_mode == "motionshot", "number key selects a drill", failures)
	_ui.select_mode("gridshot")
	_track_lock = 1.0
	_combo = 120
	_expect(is_equal_approx(_track_score_multiplier(), 2.0), "tracking combo reaches double score", failures)
	_track_lock = 0.0
	_combo = 0

	# Exercise the target field with a real ray-sphere shot.
	var test_range := AimRange.new()
	add_child(test_range)
	test_range.configure(AimModes.mode("gridshot"), _camera, 1.0)
	test_range.start_round()
	_expect(test_range.alive_count() == 3, "gridshot spawns three targets", failures)
	_expect(test_range.targets.size() == 3, "range target list populated", failures)
	var shot_hit := false
	var precision_value := 0.0
	if test_range.targets.size() > 0:
		var target := test_range.targets[0]
		var point := target.global_position
		var direction := (point - _camera.global_position).normalized()
		var shot: Dictionary = test_range.shoot(_camera.global_position, direction)
		shot_hit = bool(shot.get("hit", false))
		precision_value = float(shot.get("precision", 0.0))
	_expect(shot_hit, "ray-sphere hit detection", failures)
	_expect(precision_value > 0.95, "bullseye reports center precision", failures)
	_expect(test_range.alive_count() >= 3, "targets respawn after a hit", failures)
	test_range.stop_round()
	test_range.queue_free()

	# Boot every drill once, so spawn, movement, tracking and timeout paths are
	# covered even when nobody is holding a mouse during automated verification.
	for mode_data: Dictionary in AimModes.MODES:
		var drill_id := String(mode_data["id"])
		var drill_range := AimRange.new()
		add_child(drill_range)
		drill_range.configure(mode_data, _camera, 1.0)
		drill_range.start_round()
		_expect(drill_range.alive_count() == int(mode_data["active"]), "%s spawns active targets" % drill_id, failures)
		var eye := _camera.global_position
		if String(mode_data["spawn"]) == "track":
			var track_target := drill_range.targets[0]
			var toward := (track_target.global_position - eye).normalized()
			_expect(drill_range.track_target(eye, toward) == track_target, "trackshot accepts a ray on the orb", failures)
			var track_before: Vector3 = track_target.global_position
			drill_range.update_round(0.55, 0.55)
			_expect(track_target.global_position.distance_to(track_before) > 0.01, "trackshot orb follows its path", failures)
		elif String(mode_data["spawn"]) == "motion":
			var motion_target := drill_range.targets[0]
			var motion_before: Vector3 = motion_target.global_position
			drill_range.update_round(0.55, 0.55)
			_expect(motion_target.global_position.distance_to(motion_before) > 0.01, "motionshot targets move", failures)
		elif String(mode_data["spawn"]) == "react":
			drill_range.update_round(1.6, 1.6)
			_expect(drill_range.alive_count() == 1, "reactshot respawns after timeout", failures)
		else:
			var target := drill_range.targets[0]
			var direction := (target.global_position - eye).normalized()
			var drill_shot: Dictionary = drill_range.shoot(eye, direction)
			_expect(bool(drill_shot.get("hit", false)), "%s ray hit scores" % drill_id, failures)
		drill_range.stop_round()
		drill_range.queue_free()

	_expect(_ui.current_screen == "menu", "UI boots into menu", failures)
	_ui.show_hud(AimModes.mode("gridshot"))
	_ui.update_hud({"time": 42.0, "score": 1234, "accuracy": 88.5, "hits": 31, "shots": 35, "combo": 4, "multiplier": 1.3, "tracking": 0.0, "best": 5000, "fps": 120})
	_expect(_ui.current_screen == "playing", "HUD screen opens", failures)
	_ui.show_countdown(AimModes.mode("gridshot"))
	_expect(_ui.current_screen == "countdown", "countdown screen opens", failures)
	_ui.show_pause(AimModes.mode("gridshot"))
	_expect(_ui.current_screen == "pause", "pause screen opens", failures)
	_ui.show_settings("pause")
	_expect(_ui.current_screen == "settings", "settings opens from pause", failures)
	_ui.close_current_modal()
	_expect(_ui.current_screen == "pause", "settings returns to pause", failures)
	_ui.show_stats()
	_expect(_ui.current_screen == "stats", "stats screen opens", failures)
	_ui.close_current_modal()
	_expect(_ui.current_screen == "menu", "stats returns to menu", failures)

	_ui.show_settings("menu")
	_ui._on_sensitivity_mode_pressed("velocity")
	_expect(String(_ui.settings.get("sensitivity_mode", "")) == "velocity", "settings UI selects velocity curve", failures)
	_ui._on_sensitivity_mode_pressed("fixed")
	_ui._on_room_theme_pressed("light")
	_expect(String(_ui.settings.get("room_theme", "")) == "light", "settings UI selects light room", failures)
	_expect(_arena.theme_id == "light", "settings UI applies light room", failures)
	_ui._on_room_theme_pressed("dark")
	_expect(_arena.theme_id == "dark", "settings UI restores dark room", failures)
	_ui.close_current_modal()

	var fake_history: Array = [1200, 2400, 1800, 4200, 3900, 5000]
	var fake_summary := {
		"score": 5000,
		"rank": 3,
		"best": 5000,
		"previous_best": 4200,
		"new_best": true,
		"accuracy": 82.4,
		"avg_reaction": 0.42,
		"best_streak": 12,
		"hits": 41,
		"shots": 50,
		"duration": 60.0,
		"history": fake_history,
	}
	_ui.show_results(fake_summary, AimModes.mode("gridshot"))
	_expect(_ui.current_screen == "results", "results screen opens", failures)
	_ui.show_menu()
	_expect(_ui.current_screen == "menu", "return to menu", failures)

	var best_before := _save.best_for("gridshot")
	_save.reset_defaults()
	_expect(_save.best_for("gridshot") == 0, "full profile reset clears PBs", failures)
	_save.best_for("gridshot")
	_expect(best_before == 5000, "test fixture retained local best", failures)

	if failures.is_empty():
		print("[selftest] PASS %d/%d AIMFORGE core systems" % [_selftest_checks, _selftest_checks])
	else:
		for failure: String in failures:
			print("[selftest] FAIL ", failure)
		print("[selftest] FAIL %d/%d checks" % [failures.size(), _selftest_checks])
	_remove_user_file(_save.path)
	_sfx.stop_all()
	AimAudio.clear_cache()
	await get_tree().create_timer(0.25).timeout
	AimAudio.clear_cache()
	await get_tree().process_frame
	get_tree().quit(0 if failures.is_empty() else 1)


func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	_selftest_checks += 1
	if condition:
		print("[selftest] ok  ", label)
	else:
		failures.append(label)
		print("[selftest] FAIL ", label)


func _run_autoplay() -> void:
	if DisplayServer.get_name() == "headless":
		print("[autoplay] SKIP headless display")
		get_tree().quit(0)
		return
	print("[autoplay] AIMFORGE capture run starting")
	_ui.show_menu()
	await _wait(0.7)
	await _save_screenshot("01-menu.png")

	_ui.select_mode("motionshot")
	await _wait(0.6)
	await _save_screenshot("02-menu-motionshot.png")

	_ui.show_settings("menu")
	await _wait(0.35)
	await _save_screenshot("03-settings.png")
	_ui.close_current_modal()
	await _wait(0.2)

	_ui.show_stats()
	await _wait(0.35)
	await _save_screenshot("04-stats.png")
	_ui.close_current_modal()
	await _wait(0.2)

	_ui.select_mode("gridshot")
	await _wait(0.3)
	_start_round()
	await _wait(0.7)
	await _save_screenshot("05-countdown.png")

	_autoplay_play = true
	_autoplay_timer = 0.1
	await _wait(3.0)
	await _save_screenshot("06-gameplay.png")
	await _wait(1.2)
	_pause_round()
	await _wait(0.35)
	await _save_screenshot("07-pause.png")
	_resume_round()
	await _wait(0.3)
	_autoplay_play = false
	if _phase == Phase.PLAYING:
		_time_left = 0.0
		_finish_round()
	await _wait(1.0)
	await _save_screenshot("08-results.png")

	# Light-room pass: the switch is part of the player-facing settings API.
	_enter_menu()
	await _wait(0.35)
	_ui._on_room_theme_pressed("light")
	await _wait(0.7)
	await _save_screenshot("09-menu-light.png")
	_ui.select_mode("gridshot")
	_start_round()
	await _wait(3.2)
	_autoplay_play = true
	await _wait(1.0)
	await _save_screenshot("10-gameplay-light.png")
	_autoplay_play = false
	print("[autoplay] PASS screenshots=10 score=%d" % int(round(_score)))
	_remove_user_file(_save.path)
	_sfx.stop_all()
	AimAudio.clear_cache()
	await _wait(0.2)
	get_tree().quit(0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _save_screenshot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var directory := ProjectSettings.globalize_path("res://artifacts")
	DirAccess.make_dir_recursive_absolute(directory)
	var path := directory.path_join(file_name)
	var error := image.save_png(path)
	print("[shot] %s err=%d size=%dx%d" % [path, error, image.get_width(), image.get_height()])
