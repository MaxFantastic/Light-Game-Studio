class_name Grenade
extends RigidBody3D
## Thrown frag grenade: bounces off geometry, blinks faster as the fuse burns
## down, then deals radial damage with distance falloff.

const RADIUS := 0.075

var fuse := 4.0
var damage := 120.0
var blast_radius := 6.5
var sfx: Sfx
var effects: Effects

var _fuse_left := 4.0
var _exploded := false
var _blink := 0.0
var _beep_at := 4.0
var _mat: StandardMaterial3D
var _light: OmniLight3D


func launch(vel: Vector3, fuse_time: float, dmg: float, blast: float) -> void:
	linear_velocity = vel
	angular_velocity = Vector3(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0), randf_range(-6.0, 6.0))
	fuse = maxf(0.05, fuse_time)
	_fuse_left = fuse
	_beep_at = fuse
	damage = dmg
	blast_radius = maxf(0.5, blast)


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	continuous_cd = true
	var material_phys := PhysicsMaterial.new()
	material_phys.bounce = 0.34
	material_phys.friction = 0.72
	physics_material_override = material_phys

	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	shape.shape = sphere
	add_child(shape)

	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.235, 0.286, 0.196)
	_mat.roughness = 0.72
	_mat.emission_enabled = true
	_mat.emission = Color(1.0, 0.42, 0.16)
	_mat.emission_energy_multiplier = 0.0
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(0.13, 0.165, 0.13)
	body.mesh = body_mesh
	body.material_override = _mat
	add_child(body)

	var band := MeshInstance3D.new()
	var band_mesh := BoxMesh.new()
	band_mesh.size = Vector3(0.136, 0.030, 0.136)
	band.mesh = band_mesh
	var band_mat := StandardMaterial3D.new()
	band_mat.albedo_color = Color(0.180, 0.190, 0.176)
	band_mat.roughness = 0.55
	band_mat.metallic = 0.35
	band.material_override = band_mat
	band.position = Vector3(0.0, 0.020, 0.0)
	add_child(band)

	var spoon := MeshInstance3D.new()
	var spoon_mesh := BoxMesh.new()
	spoon_mesh.size = Vector3(0.020, 0.140, 0.012)
	spoon.mesh = spoon_mesh
	spoon.material_override = band_mat
	spoon.position = Vector3(0.048, 0.0, 0.058)
	spoon.rotation = Vector3(deg_to_rad(12.0), 0.0, deg_to_rad(-6.0))
	add_child(spoon)

	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.55, 0.25)
	_light.light_energy = 0.0
	_light.omni_range = 3.2
	add_child(_light)


func _physics_process(delta: float) -> void:
	if _exploded:
		return
	_fuse_left = maxf(0.0, _fuse_left - delta)
	var burn := 1.0 - _fuse_left / maxf(0.001, fuse)
	var speed := lerpf(7.0, 26.0, burn)
	_blink += delta * speed
	var on := sin(_blink) > 0.0
	_mat.emission_energy_multiplier = 3.4 if on else 0.0
	_light.light_energy = 2.2 if on else 0.0
	if _fuse_left <= _beep_at - 1.0:
		_beep_at -= 1.0
		if sfx != null:
			sfx.play("fuse", -12.0, 1.0 + (1.0 - burn) * 0.35)
	if _fuse_left <= 0.0:
		_explode()


func _explode() -> void:
	_exploded = true
	var space := get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = blast_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(), global_position)
	query.collision_mask = 1 | 4
	var hits := space.intersect_shape(query, 32)
	var origin := global_position
	for entry: Dictionary in hits:
		var collider: Object = entry.get("collider")
		if collider == null or not collider.has_method("apply_hit"):
			continue
		var body := collider as Node3D
		if body == null:
			continue
		var point := body.global_position + Vector3(0.0, 1.0, 0.0)
		var distance := origin.distance_to(point)
		var falloff := clampf(1.0 - distance / blast_radius, 0.0, 1.0)
		var mult := 1.0
		if collider.has_method("damage_multiplier"):
			mult = float(collider.call("damage_multiplier", point))
		collider.call("apply_hit", damage * (0.30 + 0.70 * falloff) * mult, point, (point - origin).normalized(), false)
	if effects != null:
		effects.explosion(origin, blast_radius)
	if sfx != null:
		sfx.play("explosion", 0.0, randf_range(0.94, 1.04))
	# Being near a blast rattles the camera; standing on top of it rocks it hard.
	var p := get_tree().get_first_node_in_group("player") as FpsPlayer
	if p != null:
		var dist := p.global_position.distance_to(origin)
		if dist < blast_radius * 1.6:
			p.add_trauma(clampf(1.0 - dist / (blast_radius * 1.6), 0.15, 0.95) * 0.95)
			p.punch_fov(2.0)
	queue_free()
