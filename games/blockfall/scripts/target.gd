class_name Target
extends StaticBody3D
## Blocky practice dummy with a head hitbox and a respawn cycle.

signal destroyed(by_headshot: bool)

const MAX_HEALTH := 100.0
const RESPAWN_TIME := 3.5
const HEIGHT := 1.75
const HEAD_HEIGHT := 0.32

var health := MAX_HEALTH
var dead := false
var head_y := 1.42

var _body: MeshInstance3D
var _head: MeshInstance3D
var _collision: CollisionShape3D
var _hp_root: Node3D
var _hp_quad: QuadMesh
var _hp_mat: StandardMaterial3D

const HP_BAR_WIDTH := 0.60
const HP_BAR_HEIGHT := 0.075


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	set_meta("surface", "flesh")

	_collision = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.62, HEIGHT, 0.42)
	_collision.shape = shape
	_collision.position.y = HEIGHT * 0.5
	add_child(_collision)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.20, 0.18)
	mat.roughness = 0.85

	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(0.78, 0.72, 0.60)
	head_mat.roughness = 0.8

	var body_size := Vector3(0.62, HEIGHT - HEAD_HEIGHT, 0.42)
	var body_mesh := BoxMesh.new()
	body_mesh.size = body_size
	_body = MeshInstance3D.new()
	_body.mesh = body_mesh
	_body.material_override = mat
	_body.position.y = (HEIGHT - HEAD_HEIGHT) * 0.5
	add_child(_body)

	# Small trim so the target reads as a cut-out dummy: shoulder board, neck block
	# and a base plate, all still hard-edged boxes.
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.30, 0.31, 0.30)
	trim_mat.roughness = 0.85
	for spec in [
		{"size": Vector3(0.86, 0.10, 0.34), "y": HEIGHT - HEAD_HEIGHT - 0.05},
		{"size": Vector3(0.16, 0.12, 0.16), "y": HEIGHT - HEAD_HEIGHT + 0.04},
		{"size": Vector3(0.78, 0.07, 0.56), "y": 0.035},
	]:
		var piece := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = spec["size"]
		piece.mesh = pm
		piece.material_override = trim_mat
		piece.position.y = float(spec["y"])
		add_child(piece)

	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.34, HEAD_HEIGHT, 0.34)
	_head = MeshInstance3D.new()
	_head.mesh = head_mesh
	_head.material_override = head_mat
	_head.position.y = HEIGHT - HEAD_HEIGHT * 0.5
	add_child(_head)

	head_y = HEIGHT - HEAD_HEIGHT * 0.5
	_build_health_bar()
	_update_health_bar()


## Flat billboarded bar floating over the dummy's head.
func _build_health_bar() -> void:
	_hp_root = Node3D.new()
	_hp_root.name = "HealthBar"
	_hp_root.position = Vector3(0.0, HEIGHT + 0.30, 0.0)
	add_child(_hp_root)

	var back := MeshInstance3D.new()
	var back_quad := QuadMesh.new()
	back_quad.size = Vector2(HP_BAR_WIDTH + 0.03, HP_BAR_HEIGHT + 0.03)
	back.mesh = back_quad
	var back_mat := StandardMaterial3D.new()
	back_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	back_mat.albedo_color = Color(0.05, 0.05, 0.06, 0.85)
	back_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	back_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	back_mat.no_depth_test = false
	back.material_override = back_mat
	back.position = Vector3(0.0, 0.0, -0.004)
	_hp_root.add_child(back)

	var fill := MeshInstance3D.new()
	fill.name = "Fill"
	_hp_quad = QuadMesh.new()
	_hp_quad.size = Vector2(HP_BAR_WIDTH, HP_BAR_HEIGHT)
	fill.mesh = _hp_quad
	_hp_mat = StandardMaterial3D.new()
	_hp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hp_mat.albedo_color = Color(0.38, 0.86, 0.36)
	_hp_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fill.material_override = _hp_mat
	fill.position = Vector3(0.0, 0.0, -0.006)
	_hp_root.add_child(fill)


func _update_health_bar() -> void:
	if _hp_root == null or _hp_quad == null:
		return
	var ratio := clampf(health / MAX_HEALTH, 0.0, 1.0)
	var w := HP_BAR_WIDTH * ratio
	_hp_quad.size = Vector2(maxf(0.001, w), HP_BAR_HEIGHT)
	var fill := _hp_root.get_node_or_null("Fill") as MeshInstance3D
	if fill != null:
		# Grow from the left edge instead of the middle.
		fill.position.x = -HP_BAR_WIDTH * 0.5 + w * 0.5
	var mat := _hp_mat as StandardMaterial3D
	if mat != null:
		if ratio > 0.55:
			mat.albedo_color = Color(0.38, 0.86, 0.36)
		elif ratio > 0.28:
			mat.albedo_color = Color(0.94, 0.76, 0.26)
		else:
			mat.albedo_color = Color(0.92, 0.28, 0.22)
	_hp_root.visible = not dead


func health_ratio() -> float:
	return clampf(health / MAX_HEALTH, 0.0, 1.0)


func damage_multiplier(point: Vector3) -> float:
	var local_y := point.y - global_position.y
	if local_y > HEIGHT - HEAD_HEIGHT:
		return 2.0
	if local_y < HEIGHT * 0.55:
		return 0.85
	return 1.0


func apply_hit(amount: float, point: Vector3, _direction: Vector3, headshot: bool) -> float:
	if dead:
		return 0.0
	health = maxf(0.0, health - amount)
	_update_health_bar()
	var flash := _body.material_override as StandardMaterial3D
	if flash != null:
		flash.albedo_color = Color(1.0, 0.95, 0.8)
		var tween := create_tween()
		tween.tween_property(flash, "albedo_color", Color(0.55, 0.20, 0.18), 0.12)
	if health <= 0.0:
		_die(headshot)
	else:
		_lean(point)
	return amount


func _lean(point: Vector3) -> void:
	var dir := (global_position - point)
	dir.y = 0.0
	if dir.length() < 0.001:
		return
	dir = dir.normalized()
	var tween := create_tween()
	tween.tween_property(self, "rotation:x", clampf(-dir.z * 0.10, -0.10, 0.10), 0.05)
	tween.parallel().tween_property(self, "rotation:z", clampf(dir.x * 0.10, -0.10, 0.10), 0.05)
	tween.tween_property(self, "rotation:x", 0.0, 0.28)
	tween.parallel().tween_property(self, "rotation:z", 0.0, 0.28)


func _die(headshot: bool) -> void:
	dead = true
	_update_health_bar()
	destroyed.emit(headshot)
	_collision.set_deferred("disabled", true)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3(1.1, 0.05, 1.1), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(RESPAWN_TIME, false).timeout
	_respawn()


func _respawn() -> void:
	health = MAX_HEALTH
	dead = false
	_update_health_bar()
	scale = Vector3.ONE
	_collision.set_deferred("disabled", false)
	var mat := _body.material_override as StandardMaterial3D
	if mat != null:
		mat.albedo_color = Color(0.55, 0.20, 0.18)
	var tween := create_tween()
	scale = Vector3(0.2, 0.2, 0.2)
	tween.tween_property(self, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
