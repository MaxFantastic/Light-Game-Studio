class_name Weapon
extends Node
## Holds the three weapon slots, the active gun's state, and all shooting rules.
## Every number that differs between guns lives in WeaponData.

signal fired(shot_index: int, gun_id: String)
signal dry_fired
signal hit_confirmed(headshot: bool)
signal reload_started(duration: float, from_empty: bool)
signal reload_finished
signal inspect_started(duration: float)
signal inspect_finished
signal ammo_changed(mag: int, reserve: int)
signal weapon_changed(gun_id: String, display_name: String)
signal reload_interrupted
signal melee_swing(index: int, heavy: bool)
signal damage_dealt(amount: float, world_pos: Vector3, headshot: bool)
signal grenade_pulled
signal grenade_thrown
signal bolt_started(duration: float)
signal bolt_finished

const INSPECT_DURATION := 2.60
const SWITCH_HOLSTER := 0.26
const SWITCH_DRAW := 0.36
## How long the knife stays "busy" after the hit window before the next swing.
const MELEE_GRACE := 0.08
const THROW_ANIM := 0.34
const FIRE_BUFFER := 0.08
const ACCURATE_SPEED_FRACTION := 0.34
const MAG_RELOAD_SOUNDS := [[0.14, "mag_out", -7.0], [0.72, "mag_in", -5.0], [0.90, "bolt", -7.0]]
const SHELL_RELOAD_SOUNDS := [[0.28, "mag_in", -8.0], [0.52, "mag_in", -8.0], [0.74, "mag_in", -7.0], [0.94, "bolt", -6.0]]

var slots: Array = []
var slot := 0
var data: WeaponData

var mag := 0
var reserve := 0
var spread := 0.55
var shot_index := 0
var active := true

var player: FpsPlayer
var camera: Camera3D
var effects: Effects
var sfx: Sfx

var _mag_by_slot: Array = []
var _reserve_by_slot: Array = []
var _cooldown := 0.0
var _since_shot := 10.0
var _spread_bloom := 0.0
var _spray_round := 0.0
var _recovery_duration := 0.14
var _reload_was_held := false
var _inspect_was_held := false
var _fire_was_held := false
var _fire_buffer_left := 0.0
var _fire_blocked_until_release := false
var _heavy_was_held := false
var _reloading := false
var _reload_left := 0.0
var _reload_duration := 0.0
var _inspect_left := 0.0
var _switch_phase := 0
var _switch_left := 0.0
var _pending_slot := -1
var _switch_held: Dictionary = {}
var _quick_return := -1
var _ads_t := 0.0
var _bolt_left := 0.0
var _bolt_total := 0.0

# Melee: 0 idle, 1 windup, 2 swing (hit window), 3 recover.
var _melee_phase := 0
var _melee_left := 0.0
var _melee_index := 0
var _melee_heavy := false
var _melee_hit_done := false
var _melee_total := 0.0
var _melee_elapsed := 0.0
var _combo_timer := 0.0
var _combo_next := 0

# Throwable.
var grenades := 0
var _pin_pulled := false
var _throw_left := 0.0
var _fuse_left := 0.0


func setup(owner_player: FpsPlayer, effects_node: Effects) -> void:
	player = owner_player
	camera = owner_player.camera
	effects = effects_node
	slots = []
	_mag_by_slot = []
	_reserve_by_slot = []
	apply_loadout(WeaponData.default_loadout())


## Rebuilds the loadout from a list of weapon ids. The player carries exactly
## three slots (primary / secondary / item): an id that does not fit its slot's
## bucket is replaced by that bucket's default. Ammo is carried over for slots
## that still hold the same weapon, so swapping one gun never resets the rest.
func apply_loadout(ids: Array) -> void:
	var old_ids: Array[String] = []
	for entry: WeaponData in slots:
		old_ids.append(entry.id)
	var old_mag := _mag_by_slot.duplicate()
	var old_reserve := _reserve_by_slot.duplicate()
	var new_slots: Array = []
	var new_mag: Array = []
	var new_reserve: Array = []
	var defaults := WeaponData.default_loadout()
	for bucket in WeaponData.SLOT_KINDS.size():
		var want: String = WeaponData.SLOT_KINDS[bucket]
		var fresh: WeaponData = null
		if bucket < ids.size():
			fresh = WeaponData.by_id(String(ids[bucket]))
		if fresh == null or fresh.slot_kind != want:
			fresh = WeaponData.by_id(defaults[bucket])
		if fresh == null:
			continue
		var reuse := bucket < old_ids.size() and old_ids[bucket] == fresh.id
		new_slots.append(fresh)
		new_mag.append(old_mag[bucket] if reuse and bucket < old_mag.size() else fresh.mag_size)
		new_reserve.append(old_reserve[bucket] if reuse and bucket < old_reserve.size() else fresh.reserve_start)
	if new_slots.is_empty():
		return
	var equipped := clampi(slot, 0, new_slots.size() - 1)
	slots = new_slots
	_mag_by_slot = new_mag
	_reserve_by_slot = new_reserve
	_equip(equipped, true)


func loadout_ids() -> Array[String]:
	var ids: Array[String] = []
	for entry: WeaponData in slots:
		ids.append(entry.id)
	return ids


func _equip(index: int, announce := true) -> void:
	if index < 0 or index >= slots.size():
		return
	if data != null and data.id != slots[index].id:
		_cancel_reload()
	slot = index
	data = slots[index]
	mag = _mag_by_slot[index]
	reserve = _reserve_by_slot[index]
	spread = data.spread_base
	_spread_bloom = 0.0
	_spray_round = 0.0
	_since_shot = 10.0
	grenades = data.grenade_count if data.kind == "throwable" else 0
	if player != null:
		player.weapon_speed_scale = data.speed_mult
	_melee_phase = 0
	_melee_left = 0.0
	_combo_timer = 0.0
	_pin_pulled = false
	_throw_left = 0.0
	_fuse_left = 0.0
	_ads_t = 0.0
	_bolt_left = 0.0
	_bolt_total = 0.0
	ammo_changed.emit(mag, reserve)
	if announce:
		weapon_changed.emit(data.id, data.display_name)


## 0 = fully raised, 1 = fully lowered. Drives the holster / draw animation.
func switch_offset() -> float:
	if _switch_phase == 1:
		return 1.0 - clampf(_switch_left / SWITCH_HOLSTER, 0.0, 1.0)
	if _switch_phase == 2:
		return clampf(_switch_left / SWITCH_DRAW, 0.0, 1.0)
	return 0.0


func is_switching() -> bool:
	return _switch_phase != 0


func switch_to(index: int) -> bool:
	if index == slot or index < 0 or index >= slots.size():
		return false
	if _switch_phase == 1:
		return false
	cancel_inspect()
	_cancel_reload()
	_fire_was_held = true
	_fire_buffer_left = 0.0
	_pending_slot = index
	_switch_phase = 1
	_switch_left = SWITCH_HOLSTER
	return true


func cycle(direction: int) -> void:
	var next := (slot + direction + slots.size()) % slots.size()
	switch_to(next)


func _cancel_reload() -> void:
	if not _reloading:
		return
	_reloading = false
	_reload_left = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("fire"):
		_fire_blocked_until_release = false
	if not event.is_action_pressed("fire") or _fire_blocked_until_release:
		return
	if active and player != null and player.input_enabled and data.kind == "gun" and not is_switching():
		_fire_buffer_left = FIRE_BUFFER


func clear_fire_input() -> void:
	_fire_buffer_left = 0.0
	_fire_blocked_until_release = Input.is_action_pressed("fire")
	_fire_was_held = _fire_blocked_until_release


func _process(delta: float) -> void:
	var cadence_credit := maxf(0.0, delta - _cooldown) if _cooldown > 0.0 else 0.0
	_cooldown = maxf(0.0, _cooldown - delta)
	_tick_inspect(delta)
	_tick_switch(delta)
	_poll_switch_input()
	_tick_melee(delta)
	_tick_throw(delta)
	_update_ads(delta)
	_tick_bolt(delta)
	_tick_reload(delta)

	update_spread(delta)

	if not active or player == null or not player.input_enabled:
		clear_fire_input()
		return

	var reload_held := Input.is_action_pressed("reload")
	if reload_held and not _reload_was_held:
		try_reload()
	_reload_was_held = reload_held

	var inspect_held := Input.is_action_pressed("inspect")
	if inspect_held and not _inspect_was_held:
		try_inspect()
	_inspect_was_held = inspect_held

	var fire_held := Input.is_action_pressed("fire")
	if not fire_held:
		_fire_blocked_until_release = false
	fire_held = fire_held and not _fire_blocked_until_release
	var heavy_held := Input.is_action_pressed("aim")

	if is_switching():
		_fire_was_held = fire_held
		_heavy_was_held = heavy_held
		return

	if data.kind == "throwable":
		if data.throw_style == "impact":
			# Molotov: one click throws it, no pin to hold.
			if fire_held and not _fire_was_held:
				try_fire()
		# Grenade: hold to pull the pin, release to throw.
		elif _pin_pulled and not fire_held:
			_throw_grenade()
		elif fire_held and not _fire_was_held:
			try_fire()
	elif data.kind == "melee":
		if fire_held and not _fire_was_held:
			try_fire()
		if heavy_held and not _heavy_was_held:
			try_heavy()
	else:
		_tick_gun_trigger(fire_held, delta, cadence_credit)
	_fire_was_held = fire_held
	_heavy_was_held = heavy_held


func _tick_gun_trigger(held: bool, delta: float, cadence_credit: float) -> void:
	if held and not _fire_was_held:
		_fire_buffer_left = FIRE_BUFFER
	var continuing := data.auto and held and mag > 0 and not _reloading
	if (_fire_buffer_left > 0.0 or continuing) and _cooldown <= 0.0 and _bolt_left <= 0.0:
		if not _reloading or mag > 0:
			_fire_buffer_left = 0.0
			if try_fire() and continuing and _fire_was_held:
				# Carry the sub-frame remainder forward so automatic fire keeps its rate.
				_cooldown -= minf(cadence_credit, data.fire_interval * 0.5)
	_fire_buffer_left = maxf(0.0, _fire_buffer_left - delta)


## Polls the slot keys with explicit edge detection so scripted `Input.action_press`
## works the same as real key presses.
func _poll_switch_input() -> void:
	if player == null or not player.input_enabled or not active:
		return
	var slot_actions := ["weapon_1", "weapon_2", "weapon_3", "weapon_4", "weapon_5", "weapon_6", "weapon_7", "weapon_8"]
	# Only poll as many keys as there are slots: adding a weapon must not require
	# remembering to edit a second hardcoded list.
	var count := mini(slot_actions.size(), slots.size())
	for i in count:
		var action: String = slot_actions[i]
		var held := Input.is_action_pressed(action)
		if held and not bool(_switch_held.get(action, false)):
			switch_to(i)
		_switch_held[action] = held
	var quick := Input.is_action_pressed("quick_grenade")
	if quick and not bool(_switch_held.get("quick_grenade", false)):
		# G jumps to the item slot: if it holds a throwable that is exactly the
		# old quick-grenade behaviour, and if it holds the knife it is just a
		# fast melee draw.
		var item_slot := -1
		for i in slots.size():
			if slots[i] != null and slots[i].slot_kind == WeaponData.SLOT_ITEM:
				item_slot = i
				break
		if item_slot >= 0:
			if slot == item_slot:
				switch_to(_quick_return if _quick_return >= 0 else 0)
			else:
				_quick_return = slot
				switch_to(item_slot)
	_switch_held["quick_grenade"] = quick
	var nxt := Input.is_action_pressed("weapon_next")
	if nxt and not bool(_switch_held.get("weapon_next", false)):
		cycle(1)
	_switch_held["weapon_next"] = nxt
	var prev := Input.is_action_pressed("weapon_prev")
	if prev and not bool(_switch_held.get("weapon_prev", false)):
		cycle(-1)
	_switch_held["weapon_prev"] = prev


func _tick_switch(delta: float) -> void:
	if _switch_phase == 0:
		return
	_switch_left -= delta
	if _switch_left > 0.0:
		return
	if _switch_phase == 1:
		_save_ammo()
		_equip(_pending_slot)
		_pending_slot = -1
		_switch_phase = 2
		_switch_left = SWITCH_DRAW
	else:
		_switch_phase = 0
		_switch_left = 0.0


func _save_ammo() -> void:
	if slot >= 0 and slot < _mag_by_slot.size():
		_mag_by_slot[slot] = mag
		_reserve_by_slot[slot] = reserve


func _tick_inspect(delta: float) -> void:
	if _inspect_left <= 0.0:
		return
	_inspect_left = maxf(0.0, _inspect_left - delta)
	if _inspect_left <= 0.0:
		inspect_finished.emit()


## Plays the weapon-inspection flourish. Aiming or firing cancels it.
func try_inspect() -> bool:
	if not active or _reloading or _inspect_left > 0.0 or is_switching():
		return false
	if player == null or not player.input_enabled:
		return false
	_inspect_left = INSPECT_DURATION
	inspect_started.emit(INSPECT_DURATION)
	return true


func cancel_inspect() -> void:
	if _inspect_left <= 0.0:
		return
	_inspect_left = 0.0
	inspect_finished.emit()


func is_inspecting() -> bool:
	return _inspect_left > 0.0


func inspect_progress() -> float:
	if _inspect_left <= 0.0:
		return 0.0
	return clampf(1.0 - _inspect_left / INSPECT_DURATION, 0.0, 1.0)


func update_spread(delta: float) -> void:
	_since_shot += delta
	var base := data.spread_base
	var movement := 0.0
	if player != null:
		var speed_ratio := player.horizontal_speed / player.max_aim_move_speed()
		movement = data.spread_moving * smoothstep(ACCURATE_SPEED_FRACTION, 1.0, speed_ratio)
		if not player.is_on_floor():
			var vertical_speed := clampf(absf(player.velocity.y) / FpsPlayer.JUMP_VELOCITY, 0.0, 1.0)
			movement += data.spread_air * lerpf(0.46, 1.0, sqrt(vertical_speed))
		elif player.sliding:
			movement = maxf(movement, data.spread_sprint * data.spread_slide_mult)
		elif player.sprinting:
			movement = lerpf(movement, data.spread_sprint, smoothstep(1.0, 1.6, speed_ratio))
		elif player.crouching:
			base *= data.spread_crouch_mult

	var bloom := _spread_bloom * _recoil_remaining()
	var scoped := smoothstep(0.45, 1.0, _ads_t)
	spread = lerpf(base, data.ads_spread_base, scoped) + movement + bloom


func _recoil_remaining() -> float:
	return 1.0 - smoothstep(data.recovery_delay, data.recovery_delay + _recovery_duration, _since_shot)


## Blends the aim-down-sights state for weapons that have a scope.
func _update_ads(delta: float) -> void:
	var target := 0.0
	if data != null and data.kind == "gun" and data.ads_fov > 0.0:
		if active and player != null and player.input_enabled and not is_switching() and not is_cycling_bolt() and not _reloading:
			if Input.is_action_pressed("aim"):
				target = 1.0
	var step := delta / maxf(0.05, data.ads_time if data != null else 0.2)
	var was := _ads_t
	_ads_t = move_toward(_ads_t, target, step)
	if sfx != null and ((was < 0.5 and _ads_t >= 0.5) or (was > 0.5 and _ads_t <= 0.5)):
		sfx.play("mag_in", -14.0, 1.55 if target > 0.5 else 1.35)
	if player != null and data != null:
		player.set_ads(_ads_t, data.ads_fov, data.ads_sens, data.ads_speed_mult)


func ads_amount() -> float:
	return _ads_t


func is_scoped() -> bool:
	return _ads_t > 0.55


## 0..1 while the bolt is being cycled, -1 when there is nothing to cycle.
func bolt_progress() -> float:
	if _bolt_total <= 0.0 or _bolt_left <= 0.0:
		return -1.0
	return clampf(1.0 - _bolt_left / _bolt_total, 0.0, 1.0)


func is_cycling_bolt() -> bool:
	return _bolt_left > 0.0


func _tick_bolt(delta: float) -> void:
	if _bolt_left <= 0.0:
		return
	_bolt_left = maxf(0.0, _bolt_left - delta)
	if _bolt_left <= 0.0:
		if sfx != null:
			sfx.play("bolt", -8.0, randf_range(0.95, 1.05))
		bolt_finished.emit()


func try_fire() -> bool:
	if _cooldown > 0.0 or is_switching() or _melee_phase != 0 or _bolt_left > 0.0:
		return false
	# Pulling the trigger during a reload aborts it instead of being blocked.
	if _reloading:
		if mag <= 0:
			return false
		_cancel_reload()
		reload_interrupted.emit()
	cancel_inspect()
	if data.kind == "melee":
		return _start_swing(false)
	if data.kind == "throwable":
		if data.throw_style == "impact":
			return _throw_impact()
		return _pull_pin()
	return _fire_shot()


## Heavy attack (right mouse) for melee weapons.
func try_heavy() -> bool:
	if data == null or data.kind != "melee":
		return false
	if _cooldown > 0.0 or is_switching() or _melee_phase != 0:
		return false
	if _reloading:
		_cancel_reload()
		reload_interrupted.emit()
	cancel_inspect()
	return _start_swing(true)


func _fire_shot() -> bool:
	if mag <= 0:
		if _cooldown <= 0.0:
			if sfx != null:
				sfx.play("dry", -7.0, randf_range(0.96, 1.05))
			dry_fired.emit()
			_cooldown = 0.22
		return false

	mag -= 1
	shot_index += 1
	_cooldown = data.fire_interval
	ammo_changed.emit(mag, reserve)

	var remaining := _recoil_remaining()
	var round_index := _spray_round * remaining
	var recoil := data.spray_offset(round_index)
	update_spread(0.0)
	_shoot_ray(player.shot_basis(recoil))
	var last_round := float(data.mag_size)
	if not data.spray_pattern.is_empty():
		last_round = data.spray_pattern[-1].x
	_spray_round = minf(last_round, round_index + 1.0)
	_spread_bloom = minf(data.spread_max - data.spread_base, _spread_bloom * remaining + data.spread_per_shot)
	_recovery_duration = lerpf(data.recovery_short, data.recovery_long, smoothstep(2.0, 12.0, _spray_round))
	_since_shot = 0.0
	update_spread(0.0)

	if sfx != null:
		sfx.play_gunshot(data.id)
	var recoil_step := data.spray_offset(_spray_round) - recoil
	var view_yaw := clampf(-0.24 * recoil_step.y, -data.recoil_yaw, data.recoil_yaw)
	player.kick_shot(data.recoil_pitch, view_yaw)
	fired.emit(shot_index, data.id)
	if data.bolt_time > 0.0:
		# Bolt action: the shot is spent until the handle has been worked.
		_bolt_total = data.bolt_time
		_bolt_left = data.bolt_time
		bolt_started.emit(data.bolt_time)
	return true


func _shoot_ray(aim_basis: Basis) -> void:
	if camera == null:
		return
	var origin := camera.global_position
	var base_dir := -aim_basis.z
	var muzzle := camera.global_transform * Vector3(0.17, -0.13, -0.46)
	var any_hit := false
	var any_head := false
	var first_end := origin + base_dir * data.range_m

	for i in maxi(1, data.pellets):
		var dir := _apply_spread(aim_basis)
		var to := origin + dir * data.range_m
		var query := PhysicsRayQueryParameters3D.create(origin, to, 1 | 4, [player.get_rid()] if player != null else [])
		var space := camera.get_world_3d().direct_space_state
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			if i == 0:
				first_end = to
			continue

		var hit_pos: Vector3 = hit["position"]
		if i == 0:
			first_end = hit_pos
		var collider: Object = hit["collider"]
		var surface := "concrete"
		if collider != null and collider.has_method("get_meta") and collider.has_meta("surface"):
			surface = str(collider.get_meta("surface"))
		if collider != null and collider.has_method("apply_hit"):
			var mult := 1.0
			if collider.has_method("damage_multiplier"):
				mult = collider.call("damage_multiplier", hit_pos)
			var headshot := mult > 1.01
			var dealt: float = collider.call("apply_hit", data.damage * mult, hit_pos, dir, headshot)
			if dealt > 0.0:
				damage_dealt.emit(dealt, hit_pos, headshot)
				any_hit = true
				any_head = any_head or headshot
		if effects != null:
			effects.impact(hit_pos, hit["normal"], surface)

	if effects != null:
		effects.tracer(muzzle, first_end)
		effects.muzzle_smoke(muzzle, base_dir)
	if any_hit:
		hit_confirmed.emit(any_head)


func _apply_spread(aim_basis: Basis) -> Vector3:
	var spread_rad := deg_to_rad(spread)
	if spread_rad <= 0.0001:
		return -aim_basis.z
	var angle := randf() * TAU
	var radius := sqrt(randf()) * tan(spread_rad)
	return (aim_basis * Vector3(cos(angle) * radius, sin(angle) * radius, -1.0)).normalized()


func try_reload() -> bool:
	if data.kind != "gun":
		return false
	if _reloading or mag >= data.mag_size or reserve <= 0 or is_switching():
		return false
	cancel_inspect()
	var from_empty := mag <= 0
	_reloading = true
	_reload_duration = data.reload_empty if from_empty else data.reload_tactical
	_reload_left = _reload_duration
	reload_started.emit(_reload_duration, from_empty)
	return true


func _tick_reload(delta: float) -> void:
	if not _reloading:
		return
	var before := reload_progress()
	_reload_left -= delta
	if sfx != null:
		var after := reload_progress()
		var cues := SHELL_RELOAD_SOUNDS if data.reload_style == "shell" else MAG_RELOAD_SOUNDS
		for cue: Array in cues:
			var at: float = cue[0]
			if before < at and after >= at:
				sfx.play(cue[1], cue[2], randf_range(0.95, 1.06))
	if _reload_left <= 0.0:
		_finish_reload()


func _finish_reload() -> void:
	var needed := data.mag_size - mag
	var taken := mini(needed, reserve)
	mag += taken
	reserve -= taken
	_reloading = false
	ammo_changed.emit(mag, reserve)
	reload_finished.emit()


func reload_progress() -> float:
	if not _reloading or _reload_duration <= 0.0:
		return 0.0
	return clampf(1.0 - _reload_left / _reload_duration, 0.0, 1.0)


func is_reloading() -> bool:
	return _reloading


func display_name() -> String:
	return data.display_name if data != null else ""


# ============================================================================
#  melee: three light swings in a row, plus one heavy overhead
# ============================================================================
func _melee_windup() -> float:
	return data.stab_windup if _melee_heavy else data.slash_windup


func _melee_swing_time() -> float:
	return data.stab_swing if _melee_heavy else data.slash_swing


func _melee_recover_time() -> float:
	return data.stab_recover if _melee_heavy else data.slash_recover


func _melee_damage() -> float:
	return data.stab_damage if _melee_heavy else data.slash_damage


func _start_swing(heavy: bool) -> bool:
	# heavy == the secondary button: a stab instead of a slash.
	_melee_heavy = heavy
	_melee_index = 1 if heavy else 0
	_melee_left = _melee_windup()
	_melee_total = _melee_windup() + _melee_swing_time() + _melee_recover_time()
	_melee_phase = 1
	_melee_elapsed = 0.0
	_melee_hit_done = false
	_combo_timer = 0.0
	_cooldown = 0.0
	melee_swing.emit(_melee_index, heavy)
	if sfx != null:
		sfx.play("swing", -9.0 if not heavy else -7.0, randf_range(0.92, 1.08) * (0.82 if heavy else 1.0))
	return true


func _tick_melee(delta: float) -> void:
	_combo_timer = maxf(0.0, _combo_timer - delta)
	if _melee_phase == 0:
		return
	_melee_left -= delta
	_melee_elapsed += delta
	if _melee_left > 0.0:
		return
	match _melee_phase:
		1:
			_melee_phase = 2
			_melee_left = _melee_swing_time()
			_apply_melee_hit()
		2:
			_melee_phase = 3
			_melee_left = _melee_recover_time()
		3:
			_melee_phase = 0
			_melee_left = 0.0
			_melee_index = 0


func _apply_melee_hit() -> void:
	if camera == null:
		return
	_melee_hit_done = true
	var space := camera.get_world_3d().direct_space_state
	var origin := camera.global_position
	var fwd := -camera.global_transform.basis.z
	# Three overlapping spheres from just past the face out to the reach. A single
	# sphere parked at 60% of the reach used to leave a blind spot right in front
	# of the player, so a knife pressed against a target simply missed.
	var seen := {}
	var found: Array = []
	for step in 3:
		var dist := 0.26 + float(step) * (data.melee_reach * 0.52)
		var shape := SphereShape3D.new()
		shape.radius = 0.80
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = shape
		query.transform = Transform3D(Basis(), origin + fwd * dist)
		query.collision_mask = 1 | 4
		if player != null:
			query.exclude = [player.get_rid()]
		for entry: Dictionary in space.intersect_shape(query, 16):
			var col: Object = entry.get("collider")
			if col == null or not col.has_method("apply_hit"):
				continue
			var key: int = col.get_instance_id()
			if seen.has(key):
				continue
			seen[key] = true
			found.append(col)
	var base_damage := _melee_damage()
	var any_hit := false
	var any_head := false
	var any_back := false
	var half_arc := deg_to_rad(data.melee_arc * 0.5)
	for collider: Object in found:
		var body := collider as Node3D
		if body == null:
			continue
		# Aim at chest height rather than the collider origin (targets stand on the floor).
		var point := body.global_position + Vector3(0.0, 1.05, 0.0)
		var to_target := point - origin
		# Near the target the swing cannot miss: past arm's length it has to be aimed,
		# and the arc is measured on the ground plane so looking down does not reject
		# a target standing right in front of you.
		if to_target.length() > 0.9:
			var flat := Vector3(to_target.x, 0.0, to_target.z)
			var flat_fwd := Vector3(fwd.x, 0.0, fwd.z)
			if flat.length() > 0.01 and flat_fwd.length() > 0.01:
				if absf(flat_fwd.normalized().angle_to(flat.normalized())) > half_arc:
					continue
		var mult := 1.0
		if collider.has_method("damage_multiplier"):
			mult = float(collider.call("damage_multiplier", point))
		var headshot := mult > 1.01
		var back := _is_backstab(body, origin)
		if back:
			mult *= data.backstab_mult
			any_back = true
		var dealt: float = collider.call("apply_hit", base_damage * mult, point, fwd, headshot)
		if dealt > 0.0:
			damage_dealt.emit(dealt, point, headshot)
		any_hit = true
		any_head = any_head or headshot
		if effects != null:
			var surface := "flesh"
			if collider.has_meta("surface"):
				surface = str(collider.get_meta("surface"))
			effects.impact(point, -fwd, surface)
	if any_hit:
		hit_confirmed.emit(any_head)
		if player != null:
			# A landed knife hit needs its own thump, not a camera nudge.
			player.add_trauma(0.30 if _melee_heavy else 0.17)
		if sfx != null:
			sfx.play("impact_flesh", -2.0 if not any_back else 0.0, randf_range(0.94, 1.06) * (0.86 if any_back else 1.0))
	if _melee_heavy and player != null:
		player.add_recoil(-1.5, randf_range(-1.0, 1.0))


## True when the attacker stands inside the cone behind the target's forward axis.
func _is_backstab(body: Node3D, attacker_pos: Vector3) -> bool:
	var to_attacker := attacker_pos - body.global_position
	to_attacker.y = 0.0
	var target_fwd := -body.global_transform.basis.z
	target_fwd.y = 0.0
	if to_attacker.length() < 0.05 or target_fwd.length() < 0.05:
		return false
	var behind := target_fwd.normalized().dot(to_attacker.normalized())
	return behind < -cos(deg_to_rad(data.backstab_angle))


func is_melee_swinging() -> bool:
	return _melee_phase != 0


func melee_progress() -> float:
	if _melee_total <= 0.0:
		return 0.0
	return clampf(_melee_elapsed / _melee_total, 0.0, 1.0)


func melee_index() -> int:
	return _melee_index


func melee_is_heavy() -> bool:
	return _melee_heavy


func combo_step() -> int:
	return 0


# ============================================================================
#  throwable: pull pin, release to throw
# ============================================================================
func _pull_pin() -> bool:
	if _pin_pulled:
		return false
	if grenades <= 0:
		if sfx != null:
			sfx.play("dry", -7.0)
		dry_fired.emit()
		return false
	_pin_pulled = true
	_fuse_left = data.fuse_time
	grenade_pulled.emit()
	if sfx != null:
		sfx.play("pin", -8.0, randf_range(0.96, 1.06))
	return true


func _tick_throw(delta: float) -> void:
	_throw_left = maxf(0.0, _throw_left - delta)
	# The fuse runs from the moment the pin comes out, not from the throw: cooking
	# a grenade in your hand has to be able to kill you.
	if not _pin_pulled:
		return
	_fuse_left = maxf(0.0, _fuse_left - delta)
	if _fuse_left <= 0.0:
		_cook_off()


func _cook_off() -> void:
	_pin_pulled = false
	_fuse_left = 0.0
	if grenades <= 0:
		return
	grenades -= 1
	ammo_changed.emit(grenades, 0)
	grenade_thrown.emit()
	_spawn_grenade(0.02, 0.35, Vector3.ZERO, false)
	if grenades <= 0:
		get_tree().create_timer(0.55).timeout.connect(_auto_swap_after_throw)


func _spawn_grenade(fuse_time: float, forward_offset: float, velocity: Vector3, play_throw: bool) -> void:
	var g := Grenade.new()
	var origin := camera.global_position if camera != null else Vector3.ZERO
	var fwd := -camera.global_transform.basis.z if camera != null else Vector3.FORWARD
	# Parent first, then place: global_position is only meaningful inside the tree.
	get_parent().add_child(g)
	g.global_position = origin + fwd * forward_offset - Vector3(0.0, 0.12, 0.0)
	g.sfx = sfx
	g.effects = effects
	g.launch(velocity, fuse_time, data.damage, data.blast_radius)
	if play_throw and sfx != null:
		sfx.play("throw", -8.0, randf_range(0.96, 1.05))


func _throw_grenade() -> bool:
	if not _pin_pulled or grenades <= 0:
		_pin_pulled = false
		return false
	_pin_pulled = false
	grenades -= 1
	_throw_left = THROW_ANIM
	ammo_changed.emit(grenades, 0)
	grenade_thrown.emit()
	var carry := Vector3.ZERO
	var fwd := -camera.global_transform.basis.z if camera != null else Vector3.FORWARD
	if player != null:
		carry = player.velocity * 0.55
	# Hand the remaining fuse to the projectile so cooking it shortens the flight.
	var fuse := clampf(_fuse_left, 0.05, data.fuse_time)
	_fuse_left = 0.0
	_spawn_grenade(fuse, 0.45, fwd * data.throw_speed + Vector3.UP * data.throw_lift + carry, true)
	if grenades <= 0:
		get_tree().create_timer(0.65).timeout.connect(_auto_swap_after_throw)
	return true


func _auto_swap_after_throw() -> void:
	if data != null and data.kind == "throwable" and grenades <= 0:
		switch_to(0)


func _throw_impact() -> bool:
	# Impact fused throwables (molotov) have no pin: the click is the throw.
	if grenades <= 0:
		if sfx != null:
			sfx.play("dry", -7.0)
		dry_fired.emit()
		return false
	if _throw_left > 0.0 or _switch_left > 0.0:
		return false
	grenades -= 1
	_throw_left = THROW_ANIM
	ammo_changed.emit(grenades, 0)
	grenade_thrown.emit()
	var m := Molotov.new()
	m.sfx = sfx
	m.effects = effects
	m.radius = data.blast_radius
	m.duration = data.fuse_time
	m.damage = data.damage
	var origin := camera.global_position if camera != null else Vector3.ZERO
	var fwd := -camera.global_transform.basis.z if camera != null else Vector3.FORWARD
	# Parent first, then place: global_position is only meaningful inside the tree.
	get_parent().add_child(m)
	m.global_position = origin + fwd * 0.45 - Vector3(0.0, 0.10, 0.0)
	var carry := Vector3.ZERO
	if player != null:
		carry = player.velocity * 0.45
	m.launch(fwd * data.throw_speed + Vector3.UP * data.throw_lift + carry)
	if sfx != null:
		sfx.play("throw", -7.0, randf_range(0.94, 1.06))
	if grenades <= 0:
		get_tree().create_timer(0.65).timeout.connect(_auto_swap_after_throw)
	return true


func pin_pulled() -> bool:
	return _pin_pulled


func fuse_left() -> float:
	return _fuse_left


func throw_progress() -> float:
	if _throw_left <= 0.0:
		return 0.0
	return 1.0 - _throw_left / THROW_ANIM
