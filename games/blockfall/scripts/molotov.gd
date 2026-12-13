class_name Molotov
extends RigidBody3D
## Thrown incendiary: shatters on the first thing it touches and leaves a
## burning pool behind.

const BODY_COLOR := Color(0.180, 0.250, 0.150)
const RAG_COLOR := Color(0.900, 0.470, 0.140)

var sfx: Sfx
var effects: Effects
var radius := 3.4
var duration := 7.0
var damage := 9.0

var _broken := false
var _life := 6.0


func launch(velocity: Vector3) -> void:
	linear_velocity = velocity
	angular_velocity = Vector3(randf_range(-7.0, 7.0), randf_range(-4.0, 4.0), randf_range(-7.0, 7.0))


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	mass = 0.55
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 3
	body_entered.connect(_on_body_entered)
	_build_mesh()


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0 and not _broken:
		_break()


func _build_mesh() -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.104, 0.300, 0.104)
	shape.shape = box
	shape.position = Vector3(0.0, 0.030, 0.0)
	add_child(shape)

	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(0.104, 0.230, 0.104)
	body.mesh = body_mesh
	var glass := StandardMaterial3D.new()
	glass.albedo_color = BODY_COLOR
	glass.roughness = 0.28
	glass.metallic = 0.05
	body.material_override = glass
	body.position = Vector3(0.0, 0.0, 0.0)
	add_child(body)

	var neck := MeshInstance3D.new()
	var neck_mesh := BoxMesh.new()
	neck_mesh.size = Vector3(0.052, 0.090, 0.052)
	neck.mesh = neck_mesh
	neck.material_override = glass
	neck.position = Vector3(0.0, 0.155, 0.0)
	add_child(neck)

	var rag := MeshInstance3D.new()
	var rag_mesh := BoxMesh.new()
	rag_mesh.size = Vector3(0.034, 0.110, 0.034)
	rag.mesh = rag_mesh
	var rag_mat := StandardMaterial3D.new()
	rag_mat.albedo_color = RAG_COLOR
	rag_mat.emission_enabled = true
	rag_mat.emission = Color(1.0, 0.55, 0.16)
	rag_mat.emission_energy_multiplier = 2.4
	rag_mat.roughness = 0.9
	rag.material_override = rag_mat
	rag.position = Vector3(0.0, 0.245, 0.0)
	add_child(rag)

	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.60, 0.24)
	glow.light_energy = 1.1
	glow.omni_range = 2.2
	glow.shadow_enabled = false
	glow.position = Vector3(0.0, 0.26, 0.0)
	add_child(glow)


func _on_body_entered(_other: Node) -> void:
	_break()


func _break() -> void:
	if _broken:
		return
	_broken = true
	var patch := FirePatch.new()
	patch.setup(radius, duration, damage)
	patch.sfx = sfx
	patch.effects = effects
	# Place the node BEFORE it enters the tree: FirePatch seeds its flames with
	# raycasts in _ready(), and those probes must start from the impact point.
	var where := global_position
	patch.position = get_parent().to_local(where)
	get_parent().add_child(patch)
	patch.global_position = where
	if sfx != null:
		sfx.play_at("glass", where, -3.0, randf_range(0.94, 1.08))
	queue_free()
