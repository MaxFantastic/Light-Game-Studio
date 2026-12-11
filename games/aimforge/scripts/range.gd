class_name AimRange
extends Node3D
## Owns the live targets and all the little pieces of feedback that fly out of
## them. The gameplay camera never moves, so target placement is expressed as
## yaw / pitch from the eye and converted into world space by `_aim_point`.

signal target_missed(at: Vector3)
signal target_spawned

const EYE_POSITION := Vector3(0.0, 1.65, 0.0)

## The nine-grid is intentionally wider than the screen centre so switching
## between corners is a real mouse movement instead of a wrist twitch.
const GRID_POINTS := [
	Vector3(-4.90, 0.95, -8.30), Vector3(0.0, 0.95, -8.30), Vector3(4.90, 0.95, -8.30),
	Vector3(-4.30, 2.25, -8.05), Vector3(0.0, 2.25, -8.05), Vector3(4.30, 2.25, -8.05),
	Vector3(-4.90, 3.55, -8.30), Vector3(0.0, 3.55, -8.30), Vector3(4.90, 3.55, -8.30),
]

const PREVIEW_POINTS := [
	Vector3(-5.6, 2.55, -10.4), Vector3(-3.1, 3.85, -11.2),
	Vector3(0.0, 2.10, -9.8), Vector3(3.1, 3.75, -11.2),
	Vector3(5.6, 2.50, -10.4), Vector3(0.0, 4.25, -11.8),
]

var mode: Dictionary = AimModes.MODES[0]
var camera: Camera3D
var target_scale := 1.0
var targets: Array[AimTarget] = []
var playing := false
var previewing := false

var _elapsed := 0.0
var _last_flick_side := 1
var _effects_root: Node3D


func _ready() -> void:
	_effects_root = Node3D.new()
	_effects_root.name = "Effects"
	add_child(_effects_root)


func configure(mode_data: Dictionary, camera_node: Camera3D, scale_value: float = 1.0) -> void:
	if mode_data.has("id"):
		mode = mode_data
	camera = camera_node
	target_scale = scale_value
	clear()
	playing = false
	previewing = false


func start_round() -> void:
	clear()
	playing = true
	previewing = false
	_elapsed = 0.0
	_last_flick_side = 1 if randf() < 0.5 else -1
	if String(mode.get("spawn", "")) == "track":
		_spawn_track()
	else:
		var count := int(mode.get("active", 1))
		for i in count:
			_spawn_next()


func stop_round(clear_targets: bool = true) -> void:
	playing = false
	if clear_targets:
		clear()


func start_preview() -> void:
	clear()
	playing = false
	previewing = true
	_elapsed = 0.0
	var tint: Color = mode.get("color", AimModes.ORANGE)
	for i in PREVIEW_POINTS.size():
		var target := AimTarget.new()
		target.name = "PreviewTarget%d" % i
		target.position = PREVIEW_POINTS[i]
		add_child(target)
		target.setup_preview(0.19 + float(i % 3) * 0.035, tint.lerp(AimModes.WHITE, 0.12 + 0.08 * (i % 2)), camera)
		targets.append(target)


func update_preview(delta: float, elapsed: float) -> void:
	if not previewing:
		return
	for target in targets:
		if is_instance_valid(target):
			target.update_target(delta, elapsed)


func update_round(delta: float, elapsed: float) -> void:
	if not playing:
		return
	_elapsed = elapsed
	var spawn_type := String(mode.get("spawn", ""))
	for target in targets.duplicate():
		if not is_instance_valid(target):
			continue
		if spawn_type == "motion":
			_move_motion(target, delta)
		elif spawn_type == "track":
			_move_track(target, elapsed)
		target.update_target(delta, elapsed)
		if target.timed and not target.active:
			var at: Vector3 = target.global_position
			_remove_target(target)
			_spawn_timeout_effect(at)
			target_missed.emit(at)
			_spawn_next()


func shoot(origin: Vector3, direction: Vector3) -> Dictionary:
	var best: AimTarget = null
	var best_distance := -1.0
	for target in targets:
		if not is_instance_valid(target) or not target.active:
			continue
		var distance := target.hit_distance(origin, direction)
		if distance > 0.0 and (best == null or distance < best_distance):
			best = target
			best_distance = distance
	if best == null:
		return {"hit": false}

	var point := origin + direction * best_distance
	var reaction := best.spawn_age
	var hit_radius := best.radius * maxf(best.scale.x, 0.05)
	var center := best.global_position
	# Precision is the ray's closest approach to the orb centre, not the
	# surface intersection point (which is always one radius from the centre).
	var ray_to_center := center - origin
	var closest := origin + direction.normalized() * ray_to_center.dot(direction.normalized())
	var precision := clampf(1.0 - closest.distance_to(center) / maxf(hit_radius * 0.96, 0.001), 0.0, 1.0)
	_remove_target(best)
	_spawn_burst(point, best.tint, hit_radius)
	_spawn_shockwave(point, best.tint, hit_radius)
	_spawn_impact_flash(point, best.tint)
	_spawn_next()
	return {
		"hit": true,
		"distance": best_distance,
		"position": point,
		"reaction": reaction,
		"radius": hit_radius,
		"center": center,
		"precision": precision,
	}


func track_target(origin: Vector3, direction: Vector3) -> AimTarget:
	var best: AimTarget = null
	var best_distance := -1.0
	for target in targets:
		if not is_instance_valid(target) or not target.active:
			continue
		var distance := target.hit_distance(origin, direction)
		if distance > 0.0 and (best == null or distance < best_distance):
			best = target
			best_distance = distance
	return best


func track_point(origin: Vector3, direction: Vector3, distance: float = 16.0) -> Vector3:
	var target := track_target(origin, direction)
	if target != null:
		return target.global_position
	return origin + direction * distance


func alive_count() -> int:
	var count := 0
	for target in targets:
		if is_instance_valid(target) and target.active:
			count += 1
	return count


func clear() -> void:
	for target in targets:
		if is_instance_valid(target):
			target.queue_free()
	targets.clear()
	playing = false
	if _effects_root != null:
		for child in _effects_root.get_children():
			child.queue_free()


func spawn_shot_trace(from: Vector3, to: Vector3, tint: Color = Color("#ffd3a1"), hit: bool = false) -> void:
	var length := from.distance_to(to)
	if length < 0.05:
		return
	var tracer := MeshInstance3D.new()
	tracer.name = "Trace"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.012, 0.012, length)
	tracer.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(tint.r, tint.g, tint.b, 0.55 if hit else 0.26)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 3.0 if hit else 1.2
	tracer.material_override = material
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_effects_root.add_child(tracer)
	tracer.global_position = (from + to) * 0.5
	if from.distance_squared_to(to) > 0.0001:
		tracer.look_at(to, Vector3.UP)
	_free_later(tracer, 0.075 if hit else 0.045)


func _spawn_next() -> void:
	if not playing:
		return
	match String(mode.get("spawn", "")):
		"grid":
			_spawn_grid()
		"micro":
			_spawn_micro()
		"flick":
			_spawn_flick()
		"motion":
			_spawn_motion()
		"react":
			_spawn_react()
		"track":
			if alive_count() == 0:
				_spawn_track()


func _spawn_grid() -> void:
	var used: Array[int] = []
	for target in targets:
		if is_instance_valid(target):
			used.append(int(target.get_meta("slot", -1)))
	var free: Array[int] = []
	for i in GRID_POINTS.size():
		if not used.has(i):
			free.append(i)
	if free.is_empty():
		return
	var slot: int = free[randi() % free.size()]
	var target := _make_target(GRID_POINTS[slot])
	target.set_meta("slot", slot)


func _spawn_micro() -> void:
	var yaw := randf_range(-13.0, 13.0)
	var pitch := randf_range(-4.5, 8.5)
	_make_target(_aim_point(yaw, pitch, randf_range(11.0, 13.5)))


func _spawn_flick() -> void:
	# Bias against repeating the same side, so the drill reads as a flick rather
	# than a succession of small centre-screen corrections.
	var side := -_last_flick_side if randf() < 0.72 else _last_flick_side
	_last_flick_side = side
	var yaw := float(side) * randf_range(17.0, 32.0)
	var pitch := randf_range(-4.5, 16.0)
	_make_target(_aim_point(yaw, pitch, randf_range(8.8, 11.0)))


func _spawn_react() -> void:
	var yaw := randf_range(-24.0, 24.0)
	var pitch := randf_range(-4.5, 14.0)
	var target := _make_target(_aim_point(yaw, pitch, randf_range(8.2, 10.6)))
	target.configure_timer(1.35)


func _spawn_motion() -> void:
	var point := _motion_point()
	for attempt in 14:
		var candidate := _motion_point()
		var too_close := false
		for target in targets:
			if is_instance_valid(target) and target.global_position.distance_to(candidate) < 1.45:
				too_close = true
				break
		if not too_close:
			point = candidate
			break
	var target := _make_target(point)
	var velocity := Vector3(randf_range(-1.65, 1.65), randf_range(-0.95, 0.95), randf_range(-0.30, 0.30))
	if absf(velocity.x) < 0.55:
		velocity.x = signf(velocity.x if absf(velocity.x) > 0.01 else randf_range(-1.0, 1.0)) * 0.65
	if absf(velocity.y) < 0.30:
		velocity.y = signf(randf_range(-1.0, 1.0)) * 0.42
	target.set_meta("velocity", velocity)


func _spawn_track() -> void:
	var target := _make_target(_track_point(0.0))
	target.set_meta("track", true)


func _make_target(at: Vector3) -> AimTarget:
	var target := AimTarget.new()
	target.position = at
	add_child(target)
	target.setup(mode, camera, target_scale)
	targets.append(target)
	target_spawned.emit()
	return target


func _remove_target(target: AimTarget) -> void:
	targets.erase(target)
	if is_instance_valid(target):
		target.consume()
		target.queue_free()


func _aim_point(yaw_degrees: float, pitch_degrees: float, distance: float) -> Vector3:
	var yaw := deg_to_rad(yaw_degrees)
	var pitch := deg_to_rad(pitch_degrees)
	var direction := Vector3(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
	return EYE_POSITION + direction * distance


func _motion_point() -> Vector3:
	return Vector3(
		randf_range(-4.7, 4.7),
		randf_range(0.95, 4.25),
		randf_range(-7.6, -10.9)
	)


func _move_motion(target: AimTarget, delta: float) -> void:
	var velocity: Vector3 = target.get_meta("velocity", Vector3.ZERO)
	target.position += velocity * delta
	if target.position.x < -5.0:
		target.position.x = -5.0
		velocity.x = absf(velocity.x)
	elif target.position.x > 5.0:
		target.position.x = 5.0
		velocity.x = -absf(velocity.x)
	if target.position.y < 0.85:
		target.position.y = 0.85
		velocity.y = absf(velocity.y)
	elif target.position.y > 4.45:
		target.position.y = 4.45
		velocity.y = -absf(velocity.y)
	if target.position.z < -11.3:
		target.position.z = -11.3
		velocity.z = absf(velocity.z)
	elif target.position.z > -7.25:
		target.position.z = -7.25
		velocity.z = -absf(velocity.z)
	target.set_meta("velocity", velocity)


func _track_point(elapsed: float) -> Vector3:
	var t := elapsed * 0.82
	return Vector3(
		4.15 * sin(t * 0.86 + 0.4),
		2.35 + 1.58 * sin(t * 1.23 + 1.1),
		-9.35 + 1.25 * cos(t * 0.57)
	)


func _move_track(target: AimTarget, elapsed: float) -> void:
	target.position = _track_point(elapsed)


func _spawn_burst(at: Vector3, tint: Color, hit_radius: float) -> void:
	var burst := CPUParticles3D.new()
	burst.name = "HitBurst"
	burst.amount = 30
	burst.lifetime = 0.66
	burst.one_shot = true
	burst.explosiveness = 0.96
	burst.randomness = 0.58
	burst.direction = Vector3(0, 0, 1)
	burst.spread = 180.0
	burst.initial_velocity_min = 2.4
	burst.initial_velocity_max = 7.0
	burst.gravity = Vector3(0, -7.0, 0)
	burst.scale_amount_min = 0.55
	burst.scale_amount_max = 1.7
	burst.color = tint.lerp(Color.WHITE, 0.35)
	var shard := BoxMesh.new()
	shard.size = Vector3.ONE * maxf(0.022, hit_radius * 0.075)
	burst.mesh = shard
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint.lerp(Color.WHITE, 0.2)
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 4.0
	burst.material_override = material
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_effects_root.add_child(burst)
	burst.global_position = at
	burst.emitting = true
	_free_later(burst, 1.1)
	_spawn_sparks(at, hit_radius)


func _spawn_sparks(at: Vector3, hit_radius: float) -> void:
	var sparks := CPUParticles3D.new()
	sparks.name = "HotSparks"
	sparks.amount = 12
	sparks.lifetime = 0.34
	sparks.one_shot = true
	sparks.explosiveness = 0.98
	sparks.randomness = 0.5
	sparks.direction = Vector3(0, 0, 1)
	sparks.spread = 180.0
	sparks.initial_velocity_min = 4.0
	sparks.initial_velocity_max = 9.0
	sparks.gravity = Vector3(0, -4.5, 0)
	sparks.scale_amount_min = 0.35
	sparks.scale_amount_max = 1.15
	sparks.color = Color("#fff4d6")
	var spark := BoxMesh.new()
	spark.size = Vector3.ONE * maxf(0.010, hit_radius * 0.035)
	sparks.mesh = spark
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("#fff8e8")
	material.emission_enabled = true
	material.emission = Color("#ffd9a0")
	material.emission_energy_multiplier = 7.0
	sparks.material_override = material
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_effects_root.add_child(sparks)
	sparks.global_position = at
	sparks.emitting = true
	_free_later(sparks, 0.7)


func _spawn_impact_flash(at: Vector3, tint: Color) -> void:
	var impact := Node3D.new()
	impact.name = "ImpactFlash"
	_effects_root.add_child(impact)
	impact.global_position = at

	var light := OmniLight3D.new()
	light.light_color = tint.lerp(Color.WHITE, 0.35)
	light.light_energy = 3.2
	light.omni_range = 2.2
	light.shadow_enabled = false
	impact.add_child(light)

	var glow := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.32
	sphere.radial_segments = 16
	sphere.rings = 8
	glow.mesh = sphere
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(tint.r, tint.g, tint.b, 0.72)
	material.emission_enabled = true
	material.emission = tint.lerp(Color.WHITE, 0.5)
	material.emission_energy_multiplier = 5.0
	material.no_depth_test = true
	glow.material_override = material
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	impact.add_child(glow)
	glow.scale = Vector3.ONE * 0.55

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(glow, "scale", Vector3.ONE * 2.3, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(material, "albedo_color", Color(tint.r, tint.g, tint.b, 0.0), 0.15)
	tween.tween_property(light, "light_energy", 0.0, 0.17)
	tween.chain().tween_callback(impact.queue_free)


func _spawn_shockwave(at: Vector3, tint: Color, hit_radius: float) -> void:
	var ring := MeshInstance3D.new()
	ring.name = "Shockwave"
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.16
	mesh.outer_radius = 0.19
	mesh.rings = 36
	mesh.ring_segments = 5
	ring.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(tint.r, tint.g, tint.b, 0.82)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 4.5
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_effects_root.add_child(ring)
	ring.global_position = at
	if camera != null:
		ring.look_at(camera.global_position, Vector3.UP)
	ring.scale = Vector3.ONE * maxf(1.0, hit_radius / 0.30)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3.ONE * maxf(4.0, hit_radius / 0.30 * 4.0), 0.33).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(material, "albedo_color", Color(tint.r, tint.g, tint.b, 0.0), 0.33)
	tween.chain().tween_callback(ring.queue_free)


func _spawn_timeout_effect(at: Vector3) -> void:
	var burst := CPUParticles3D.new()
	burst.name = "TimeoutBurst"
	burst.amount = 10
	burst.lifetime = 0.35
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.direction = Vector3(0, 1, 0)
	burst.spread = 70.0
	burst.initial_velocity_min = 0.4
	burst.initial_velocity_max = 1.5
	burst.gravity = Vector3(0, -1.5, 0)
	burst.color = Color("#ff4a4a")
	var shard := BoxMesh.new()
	shard.size = Vector3.ONE * 0.018
	burst.mesh = shard
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("#ff6a5a")
	material.emission_enabled = true
	material.emission = Color("#ff4a4a")
	material.emission_energy_multiplier = 3.0
	burst.material_override = material
	_effects_root.add_child(burst)
	burst.global_position = at
	burst.emitting = true
	_free_later(burst, 0.7)


func _free_later(node: Node, seconds: float) -> void:
	if not is_inside_tree() or not is_instance_valid(node):
		return
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = maxf(seconds, 0.05)
	timer.autostart = true
	node.add_child(timer)
	timer.timeout.connect(node.queue_free)
