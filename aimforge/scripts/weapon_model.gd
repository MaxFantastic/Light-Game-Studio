class_name AimWeapon
extends Node3D
## A compact sci-fi trainer rifle built from primitives and parented to the
## camera. Everything is local to the view model, so it never collides with the
## arena. The only exposed surface is `muzzle_position()`.

const HIP_POSITION := Vector3(0.285, -0.255, -0.560)
const ADS_POSITION := Vector3(0.0, -0.082, -0.440)
const HIP_ROTATION := Vector3(0.0, -0.045, 0.0)
const MODEL_SCALE := 0.54

var _ads_blend := 0.0
var _ads_target := 0.0
var _recoil := 0.0
var _look_velocity := Vector2.ZERO
var _flash_time := 0.0
var _idle_time := 0.0
var _muzzle: Marker3D
var _flash: Sprite3D
var _flash_light: OmniLight3D
var _flash_texture: Texture2D


func _ready() -> void:
	name = "WeaponModel"
	_build()


func _build() -> void:
	var dark := _metal(Color("#18222e"), 0.55, 0.32)
	var metal := _metal(Color("#33404d"), 0.82, 0.28)
	var grip := _metal(Color("#171d25"), 0.25, 0.65)
	var orange := _emissive(Color("#ff6a1a"), 2.6)
	var cyan := _emissive(Color("#38e8ff"), 2.1)
	var glass := _glass(Color("#38e8ff"))

	# Receiver, stock and handguard.
	_box(self, Vector3(0.142, 0.112, 0.335), Vector3(0.0, 0.0, -0.055), metal)
	_box(self, Vector3(0.118, 0.090, 0.125), Vector3(0.0, -0.002, 0.155), dark)
	_box(self, Vector3(0.122, 0.014, 0.018), Vector3(0.0, 0.002, 0.218), orange)
	_box(self, Vector3(0.082, 0.030, 0.265), Vector3(0.0, 0.069, -0.105), dark)
	for i in 4:
		_box(self, Vector3(0.090, 0.008, 0.022), Vector3(0.0, 0.087, -0.015 - i * 0.058), metal)
	_box(self, Vector3(0.077, 0.078, 0.185), Vector3(0.0, 0.012, -0.298), dark)
	_box(self, Vector3(0.083, 0.020, 0.180), Vector3(0.0, -0.036, -0.298), orange)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.010, 0.044, 0.155), Vector3(side * 0.071, 0.012, -0.292), metal)
		_box(self, Vector3(0.006, 0.012, 0.135), Vector3(side * 0.078, 0.010, -0.292), cyan)
		_box(self, Vector3(0.012, 0.035, 0.120), Vector3(side * 0.070, 0.036, -0.055), metal)

	# Barrel, muzzle brake and glowing heat rings.
	_cylinder(self, 0.017, 0.20, Vector3(0.0, 0.014, -0.425), Vector3(PI * 0.5, 0, 0), dark)
	_cylinder(self, 0.030, 0.060, Vector3(0.0, 0.014, -0.514), Vector3(PI * 0.5, 0, 0), metal)
	for i in 3:
		_torus(self, 0.023, 0.027, Vector3(0.0, 0.014, -0.465 - i * 0.022), orange)

	# Grip, trigger guard and magazine.
	_box(self, Vector3(0.072, 0.155, 0.086), Vector3(0.0, -0.118, 0.070), grip, Vector3(-0.24, 0, 0))
	_box(self, Vector3(0.050, 0.042, 0.075), Vector3(0.0, -0.045, 0.012), dark)
	_box(self, Vector3(0.055, 0.012, 0.070), Vector3(0.0, -0.115, -0.035), orange)
	_box(self, Vector3(0.062, 0.128, 0.100), Vector3(0.0, -0.102, -0.075), grip, Vector3(0.16, 0, 0))

	# Side-mounted energy cell.
	_cylinder(self, 0.031, 0.090, Vector3(0.093, -0.010, -0.118), Vector3(0, 0, PI * 0.5), dark)
	_cylinder(self, 0.022, 0.094, Vector3(0.096, -0.010, -0.118), Vector3(0, 0, PI * 0.5), cyan)
	_box(self, Vector3(0.012, 0.056, 0.060), Vector3(0.090, -0.010, -0.118), orange)

	# Optic: an open holographic frame with a tiny orange reticle dot.
	_box(self, Vector3(0.076, 0.022, 0.115), Vector3(0.0, 0.090, -0.090), dark)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.012, 0.115, 0.014), Vector3(side * 0.043, 0.154, -0.108), metal)
	_box(self, Vector3(0.098, 0.014, 0.016), Vector3(0.0, 0.208, -0.108), metal)
	_box(self, Vector3(0.086, 0.006, 0.006), Vector3(0.0, 0.198, -0.108), cyan)
	var lens := _box(self, Vector3(0.078, 0.086, 0.004), Vector3(0.0, 0.151, -0.110), glass)
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dot := MeshInstance3D.new()
	var dot_mesh := SphereMesh.new()
	dot_mesh.radius = 0.0032
	dot_mesh.height = 0.0064
	dot_mesh.radial_segments = 8
	dot_mesh.rings = 4
	dot.mesh = dot_mesh
	dot.material_override = orange
	dot.position = Vector3(0.0, 0.158, -0.113)
	add_child(dot)

	# A compact glove hugs the grip; the forearm stays off-screen so no bright
	# slabs or near-plane clipping enter the sight picture.
	var glove := _metal(Color("#232c36"), 0.18, 0.78)
	_box(self, Vector3(0.082, 0.105, 0.105), Vector3(0.012, -0.132, 0.038), glove, Vector3(-0.30, 0, 0))
	_box(self, Vector3(0.086, 0.030, 0.090), Vector3(0.010, -0.180, 0.050), glove, Vector3(-0.30, 0, 0))

	# Muzzle flash. The sprite is generated so the build stays asset-free.
	_flash = Sprite3D.new()
	_flash.name = "MuzzleFlash"
	_flash.texture = _make_flash_texture()
	_flash.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_flash.shaded = false
	_flash.no_depth_test = false
	_flash.pixel_size = 0.0022
	_flash.position = Vector3(0.0, 0.014, -0.555)
	_flash.visible = false
	add_child(_flash)

	_flash_light = OmniLight3D.new()
	_flash_light.name = "MuzzleLight"
	_flash_light.light_color = Color("#ff8a3d")
	_flash_light.light_energy = 0.0
	_flash_light.omni_range = 1.05
	_flash_light.shadow_enabled = false
	_flash_light.position = Vector3(0.0, 0.014, -0.50)
	add_child(_flash_light)

	_muzzle = Marker3D.new()
	_muzzle.name = "Muzzle"
	_muzzle.position = Vector3(0.0, 0.014, -0.545)
	add_child(_muzzle)

	position = HIP_POSITION
	rotation = HIP_ROTATION
	scale = Vector3.ONE * MODEL_SCALE


func update_weapon(delta: float) -> void:
	if not is_inside_tree():
		return
	_idle_time += delta
	_ads_blend = move_toward(_ads_blend, _ads_target, delta * 8.5)
	var base_position := HIP_POSITION.lerp(ADS_POSITION, _ads_blend)
	base_position += Vector3(sin(_idle_time * 0.71) * 0.0022, sin(_idle_time * 1.07 + 0.8) * 0.0018, 0.0) * lerpf(1.0, 0.25, _ads_blend)
	_look_velocity = _look_velocity.lerp(Vector2.ZERO, clampf(delta * 8.0, 0.0, 1.0))
	_look_velocity = _look_velocity.limit_length(28.0)
	var sway := Vector3(-_look_velocity.x * 0.0015, _look_velocity.y * 0.0015, 0.0)
	sway *= lerpf(1.0, 0.28, _ads_blend)
	_recoil = move_toward(_recoil, 0.0, delta * 4.8)
	var recoil_offset := Vector3(0.0, 0.006 * _recoil, 0.050 * _recoil)
	recoil_offset *= lerpf(1.0, 0.55, _ads_blend)
	position = base_position + sway + recoil_offset
	rotation = HIP_ROTATION.lerp(Vector3.ZERO, _ads_blend) + Vector3(0.10 * _recoil, -_look_velocity.x * 0.0009, _look_velocity.x * 0.0016)
	rotation.z *= lerpf(1.0, 0.15, _ads_blend)

	if _flash_time > 0.0:
		_flash_time -= delta
		if _flash_time <= 0.0:
			_flash.visible = false
			_flash_light.light_energy = 0.0


func add_look(relative: Vector2) -> void:
	_look_velocity += relative


func set_ads(enabled: bool) -> void:
	_ads_target = 1.0 if enabled else 0.0


func is_ads() -> bool:
	return _ads_blend > 0.55


func fire() -> void:
	_recoil = minf(_recoil + 0.62, 1.25)
	_flash_time = 0.035
	_flash.visible = true
	_flash.rotation.z = randf_range(-0.8, 0.8)
	_flash.scale = Vector3.ONE * randf_range(0.75, 1.15)
	_flash_light.light_energy = 1.7


func muzzle_position() -> Vector3:
	if _muzzle != null and is_inside_tree():
		return _muzzle.global_position
	return global_position


func reset_pose() -> void:
	_ads_blend = 0.0
	_ads_target = 0.0
	_recoil = 0.0
	_look_velocity = Vector2.ZERO
	position = HIP_POSITION
	rotation = HIP_ROTATION
	if _flash != null:
		_flash.visible = false
	if _flash_light != null:
		_flash_light.light_energy = 0.0


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.rotation = rot
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _cylinder(parent: Node3D, radius: float, height: float, at: Vector3, rot: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 18
	mesh.rings = 3
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.rotation = rot
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _torus(parent: Node3D, inner: float, outer: float, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 20
	mesh.ring_segments = 5
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.rotation = Vector3(PI * 0.5, 0, 0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _metal(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material


func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	material.roughness = 0.35
	return material


func _glass(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color.r, color.g, color.b, 0.20)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.35
	material.roughness = 0.15
	return material


func _make_flash_texture() -> Texture2D:
	if _flash_texture != null:
		return _flash_texture
	var size := 64
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var uv := Vector2((x + 0.5) / size - 0.5, (y + 0.5) / size - 0.5)
			var d := clampf(uv.length() * 2.0, 0.0, 1.0)
			var core := pow(maxf(1.0 - d, 0.0), 3.2)
			var star := pow(maxf(1.0 - absf(uv.x) * 8.0, 0.0), 2.0) * pow(maxf(1.0 - absf(uv.y) * 2.1, 0.0), 1.4)
			var star2 := pow(maxf(1.0 - absf(uv.y) * 8.0, 0.0), 2.0) * pow(maxf(1.0 - absf(uv.x) * 2.1, 0.0), 1.4)
			var alpha := clampf(core + (star + star2) * 0.85, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 0.86, 0.62, alpha))
	_flash_texture = ImageTexture.create_from_image(image)
	return _flash_texture
