class_name Effects
extends Node3D
## Impact sparks, bullet decals, tracers and muzzle light pulses.

const DECAL_LIFETIME := 7.0
const DECAL_FADE := 1.6
const DECAL_ALPHA := 0.95
const MAX_DECALS := 28

var _decals: Array[Dictionary] = []
var _spark_seq := 0
var _spark_mat: StandardMaterial3D
var _tracer_mat: StandardMaterial3D
var _decal_mat: StandardMaterial3D
var _smoke: CPUParticles3D = null

var sfx: Sfx


func _ready() -> void:
	_spark_mat = StandardMaterial3D.new()
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_spark_mat.vertex_color_use_as_albedo = true
	_spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_tracer_mat = StandardMaterial3D.new()
	_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_mat.albedo_color = Color(1.0, 0.86, 0.45, 0.85)
	_tracer_mat.emission_enabled = true
	_tracer_mat.emission = Color(1.0, 0.8, 0.35)
	_tracer_mat.emission_energy_multiplier = 3.0
	_tracer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracer_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_decal_mat = StandardMaterial3D.new()
	_decal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_decal_mat.albedo_texture = ProcTex.hole_texture()
	_decal_mat.albedo_color = Color(1.0, 1.0, 1.0, DECAL_ALPHA)
	_decal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_build_smoke()
	_decal_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_decal_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS


func _process(delta: float) -> void:
	age_decals(delta)


## Advances every bullet hole's age, fading then removing the expired ones.
## Split out from _process so tests can fast-forward without waiting.
func age_decals(delta: float) -> void:
	if _decals.is_empty():
		return
	for i in range(_decals.size() - 1, -1, -1):
		var entry: Dictionary = _decals[i]
		entry["age"] = float(entry["age"]) + delta
		var node: MeshInstance3D = entry["node"]
		if not is_instance_valid(node):
			_decals.remove_at(i)
			continue
		var age: float = entry["age"]
		if age >= DECAL_LIFETIME:
			node.queue_free()
			_decals.remove_at(i)
			continue
		var fade_start := DECAL_LIFETIME - DECAL_FADE
		if age > fade_start:
			var k := clampf(1.0 - (age - fade_start) / DECAL_FADE, 0.0, 1.0)
			var mat: StandardMaterial3D = entry["mat"]
			mat.albedo_color.a = DECAL_ALPHA * k
			node.visible = k > 0.02


func decal_count() -> int:
	return _decals.size()


func impact(position: Vector3, normal: Vector3, surface: String = "concrete") -> void:
	_spawn_sparks(position, normal)
	_spawn_decal(position, normal)
	if sfx != null:
		sfx.play_impact(position, surface)


func _spawn_sparks(position: Vector3, normal: Vector3) -> void:
	var p := CPUParticles3D.new()
	_spark_seq += 1
	p.name = "Spark_%d" % _spark_seq
	var quad := QuadMesh.new()
	quad.size = Vector2(0.062, 0.062)
	p.mesh = quad
	p.material_override = _spark_mat
	p.amount = 10
	p.lifetime = 0.42
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = normal
	p.spread = 32.0
	p.initial_velocity_min = 2.2
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0.0, -14.0, 0.0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	p.color = Color(1.0, 0.78, 0.42)
	# Two belts and braces so the burst can never bake at the parent origin:
	#   * place the node BEFORE it enters the tree (a CPUParticles3D starts
	#     emitting the moment it is added, at whatever transform it has then);
	#   * keep particles in LOCAL space, so the burst follows the node even if
	#     the transform is written a frame later.
	p.local_coords = true
	p.position = to_local(position)
	add_child(p)
	p.global_position = position
	p.emitting = true
	get_tree().create_timer(0.9, false).timeout.connect(p.queue_free)


func _spawn_decal(position: Vector3, normal: Vector3) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.11, 0.11)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	var mat := _decal_mat.duplicate() as StandardMaterial3D
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = position + normal * 0.012
	var up := Vector3.UP if absf(normal.y) < 0.98 else Vector3.FORWARD
	mi.look_at(position - normal, up)

	_decals.append({"node": mi, "mat": mat, "age": 0.0})
	while _decals.size() > MAX_DECALS:
		var old: Dictionary = _decals.pop_front()
		var old_node: MeshInstance3D = old["node"]
		if is_instance_valid(old_node):
			old_node.queue_free()


func tracer(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 0.05:
		return
	var bm := BoxMesh.new()
	bm.size = Vector3(0.014, 0.014, length)
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	var mat := _tracer_mat.duplicate() as StandardMaterial3D
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 0.88, 0.62, 0.42)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = (from + to) * 0.5
	mi.look_at(to, Vector3.UP if absf((to - from).normalized().y) < 0.98 else Vector3.FORWARD)

	var tween := create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.07)
	tween.tween_callback(mi.queue_free)


func muzzle_world_flash(position: Vector3) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.82, 0.5)
	light.light_energy = 6.0
	light.omni_range = 7.0
	add_child(light)
	light.global_position = position
	var tween := create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.08)
	tween.tween_callback(light.queue_free)


## A puff of muzzle smoke that follows the shot. One emitter is reused for every
## shot instead of allocating a node per bullet.
func _build_smoke() -> void:
	_smoke = CPUParticles3D.new()
	_smoke.name = "MuzzleSmoke"
	_smoke.amount = 7
	_smoke.lifetime = 0.42
	_smoke.one_shot = true
	_smoke.explosiveness = 0.92
	_smoke.local_coords = false
	_smoke.emitting = false
	_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var quad := QuadMesh.new()
	quad.size = Vector2(0.135, 0.135)
	_smoke.mesh = quad

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = ProcTex.smoke_texture()
	mat.albedo_color = Color(0.94, 0.93, 0.90, 0.44)
	mat.vertex_color_use_as_albedo = true
	_smoke.material_override = mat

	_smoke.direction = Vector3(0.0, 0.0, 1.0)
	_smoke.spread = 26.0
	_smoke.initial_velocity_min = 0.5
	_smoke.initial_velocity_max = 1.5
	_smoke.damping_min = 1.2
	_smoke.damping_max = 2.4
	_smoke.gravity = Vector3(0.0, 0.45, 0.0)
	_smoke.scale_amount_min = 0.7
	_smoke.scale_amount_max = 1.6
	_smoke.color = Color(0.94, 0.93, 0.90, 0.44)
	add_child(_smoke)


func muzzle_smoke(position: Vector3, forward: Vector3) -> void:
	if _smoke == null:
		return
	_smoke.global_position = position
	if forward.length_squared() > 0.0001:
		var up := Vector3.UP if absf(forward.normalized().y) < 0.95 else Vector3.RIGHT
		_smoke.look_at(position + forward.normalized(), up)
	_smoke.restart()
	_smoke.emitting = true


## Grenade blast: a fireball shell that expands to the blast radius, a flash
## light and a burst of debris cubes that fall under gravity.
func explosion(position: Vector3, radius: float) -> void:
	var shell := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 14
	sphere.rings = 7
	shell.mesh = sphere
	var shell_mat := StandardMaterial3D.new()
	shell_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shell_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shell_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	shell_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	shell_mat.albedo_color = Color(1.0, 0.74, 0.36, 0.9)
	shell.material_override = shell_mat
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shell)
	shell.global_position = position
	shell.scale = Vector3.ONE * 0.25
	var shell_tween := create_tween()
	shell_tween.set_parallel(true)
	shell_tween.tween_property(shell, "scale", Vector3.ONE * radius * 0.95, 0.26)
	shell_tween.tween_property(shell_mat, "albedo_color:a", 0.0, 0.26)
	shell_tween.chain().tween_callback(shell.queue_free)

	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.70, 0.35)
	flash.light_energy = 11.0
	flash.omni_range = radius * 2.4
	add_child(flash)
	flash.global_position = position
	var flash_tween := create_tween()
	flash_tween.tween_property(flash, "light_energy", 0.0, 0.32)
	flash_tween.tween_callback(flash.queue_free)

	var debris := CPUParticles3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3(0.075, 0.075, 0.075)
	debris.mesh = cube
	var debris_mat := StandardMaterial3D.new()
	debris_mat.vertex_color_use_as_albedo = true
	debris_mat.albedo_color = Color(0.34, 0.32, 0.29)
	debris.material_override = debris_mat
	debris.amount = 22
	debris.lifetime = 1.1
	debris.one_shot = true
	debris.explosiveness = 0.96
	debris.direction = Vector3.UP
	debris.spread = 78.0
	debris.initial_velocity_min = 5.0
	debris.initial_velocity_max = 13.0
	debris.gravity = Vector3(0.0, -18.0, 0.0)
	debris.angular_velocity_min = -420.0
	debris.angular_velocity_max = 420.0
	debris.scale_amount_min = 0.5
	debris.scale_amount_max = 1.5
	debris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(debris)
	debris.global_position = position
	debris.emitting = true
	get_tree().create_timer(1.6, false).timeout.connect(debris.queue_free)
