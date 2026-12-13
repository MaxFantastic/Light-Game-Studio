class_name FirePatch
extends Node3D
## Burning ground left by a molotov: seven seconds of flames, light and damage
## ticks inside a radius.
##
## There is deliberately no scorched decal here: a single flat disc under the
## flames always reads as "a black circle pasted on the floor". Instead the
## flames are scattered as small clusters that climb on whatever surface the
## bottle actually hit - ground, crate tops, walls - by raycasting down from
## above the impact point.

const TICK := 0.45
const CLUSTERS := 13

var radius := 3.4
var duration := 7.0
var damage := 9.0
var sfx: Sfx
var effects: Effects
var burn_surface := "concrete"

var _left := 0.0
var _tick_left := 0.0
var _light: OmniLight3D
var _emitters: Array[CPUParticles3D] = []
var _crackle := 0.0
var _time := 0.0
var _touched := {}
var _flame_mat: StandardMaterial3D
var _flame_quad: QuadMesh
var _ember_mat: StandardMaterial3D
var _ember_quad: QuadMesh


func setup(blast_radius: float, seconds: float, tick_damage: float) -> void:
	radius = maxf(0.8, blast_radius)
	duration = maxf(0.5, seconds)
	damage = tick_damage


func _ready() -> void:
	_left = duration
	_tick_left = 0.15

	_flame_mat = StandardMaterial3D.new()
	_flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flame_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flame_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_flame_mat.vertex_color_use_as_albedo = true
	_flame_mat.albedo_texture = ProcTex.flame_texture()
	_flame_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS

	_flame_quad = QuadMesh.new()
	_flame_quad.size = Vector2(0.46, 0.62)

	_ember_mat = _flame_mat
	_ember_quad = QuadMesh.new()
	_ember_quad.size = Vector2(0.085, 0.085)

	# Seed the flame clusters one frame later: physics queries from _ready() can
	# run before the impact position has been written, and every probe would then
	# start from the origin.
	call_deferred("_scatter_flames")

	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.58, 0.24)
	_light.light_energy = 3.0
	_light.omni_range = maxf(3.0, radius * 1.8)
	_light.position = Vector3(0.0, 0.55, 0.0)
	_light.shadow_enabled = false
	add_child(_light)

	if sfx != null:
		sfx.play_at("fire_ignite", global_position, -4.0, randf_range(0.94, 1.06))


## Drop a handful of small flame clusters onto the surfaces inside the radius.
func _scatter_flames() -> void:
	var space := get_world_3d().direct_space_state
	var hits := 0

	# Golden-angle spiral keeps the seeds evenly spread instead of clumping.
	for i in CLUSTERS:
		var f := float(i) / float(CLUSTERS)
		var spread := sqrt(f) * radius * 0.94
		var angle := float(i) * 2.39996
		var offset := Vector3(cos(angle) * spread, 0.0, sin(angle) * spread)
		var hit := _probe_surface(space, offset)
		if hit.is_empty():
			continue
		hits += 1
		_add_cluster(hit["position"], hit["normal"])

	# Always burn at least at the impact point itself.
	var self_hit := _probe_surface(space, Vector3.ZERO)
	if self_hit.is_empty():
		_add_cluster(global_position + Vector3(0.0, 0.06, 0.0), Vector3.UP)
	else:
		hits += 1
		_add_cluster(self_hit["position"], self_hit["normal"])


func _probe_surface(space: PhysicsDirectSpaceState3D, offset: Vector3) -> Dictionary:
	var from := global_position + offset + Vector3(0.0, 2.4, 0.0)
	var to := global_position + offset + Vector3(0.0, -2.6, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 1 | 4
	var hit := space.intersect_ray(query)
	return hit


func _add_cluster(at: Vector3, normal: Vector3) -> void:
	var root := Node3D.new()
	root.position = to_local(at + normal * 0.05)
	add_child(root)

	var flames := CPUParticles3D.new()
	flames.mesh = _flame_quad
	flames.material_override = _flame_mat
	# Flames must never cast shadows: a cluster of quads would stamp a big dark
	# blob on the ground, which reads exactly like the scorch decal we removed.
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flames.amount = 13
	flames.lifetime = 0.72
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = 0.20
	flames.direction = Vector3.UP
	flames.spread = 26.0
	flames.initial_velocity_min = 0.35
	flames.initial_velocity_max = 1.35
	flames.gravity = Vector3(0.0, 1.35, 0.0)
	flames.scale_amount_min = 0.7
	flames.scale_amount_max = 1.5
	flames.color = Color(1.0, 0.62, 0.22)
	flames.color_ramp = _fire_ramp()
	flames.position = Vector3(0.0, 0.06, 0.0)
	root.add_child(flames)
	_emitters.append(flames)

	var embers := CPUParticles3D.new()
	embers.mesh = _ember_quad
	embers.material_override = _ember_mat
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	embers.amount = 4
	embers.lifetime = 1.4
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 0.16
	embers.direction = Vector3.UP
	embers.spread = 34.0
	embers.initial_velocity_min = 1.0
	embers.initial_velocity_max = 2.6
	embers.gravity = Vector3(0.0, 1.1, 0.0)
	embers.scale_amount_min = 0.5
	embers.scale_amount_max = 1.0
	embers.color = Color(1.0, 0.82, 0.40)
	embers.position = Vector3(0.0, 0.08, 0.0)
	root.add_child(embers)
	_emitters.append(embers)


func _fire_ramp() -> Gradient:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.35, 0.75, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.0, 0.92, 0.62, 0.0),
		Color(1.0, 0.72, 0.30, 0.95),
		Color(0.92, 0.34, 0.10, 0.70),
		Color(0.16, 0.12, 0.10, 0.0),
	])
	return ramp


func emitter_count() -> int:
	return _emitters.size()


func _process(delta: float) -> void:
	_time += delta
	_left -= delta
	_tick_left -= delta
	_crackle -= delta

	# Flicker: two out of phase sines and a little noise read as flame, not a bulb.
	if _light != null:
		var alive := clampf(_left / maxf(0.35, duration * 0.35), 0.0, 1.0)
		var flicker := 0.72 + 0.28 * sin(_time * 17.0) + 0.16 * sin(_time * 41.0 + 1.7)
		_light.light_energy = 3.0 * alive * flicker

	var burning := _left > 0.35
	for emitter in _emitters:
		if is_instance_valid(emitter):
			emitter.emitting = burning

	if _crackle <= 0.0 and sfx != null and _left > 0.4:
		sfx.play_at("burn", global_position, -12.0, randf_range(0.9, 1.14))
		_crackle = randf_range(0.55, 0.95)

	if _tick_left <= 0.0:
		_tick_left = TICK
		_burn()

	if _left <= 0.0:
		queue_free()


func _burn() -> void:
	var space := get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(), global_position + Vector3(0.0, 0.6, 0.0))
	query.collision_mask = 1 | 4
	_touched.clear()
	for entry: Dictionary in space.intersect_shape(query, 24):
		var collider: Object = entry.get("collider")
		if collider == null or not collider.has_method("apply_hit"):
			continue
		var body := collider as Node3D
		if body == null or _touched.has(body.get_instance_id()):
			continue
		_touched[body.get_instance_id()] = true
		var flat := Vector3(body.global_position.x - global_position.x, 0.0, body.global_position.z - global_position.z)
		var falloff := clampf(1.0 - flat.length() / radius, 0.15, 1.0)
		var point := body.global_position + Vector3(0.0, 1.0, 0.0)
		var mult := 1.0
		if collider.has_method("damage_multiplier"):
			mult = float(collider.call("damage_multiplier", point))
		collider.call("apply_hit", damage * falloff * mult, point, Vector3.UP, false)
