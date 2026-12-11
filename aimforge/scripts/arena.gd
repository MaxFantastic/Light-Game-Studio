class_name AimArena
extends Node3D
## Procedural neon training hall. No imported meshes, textures or environment maps.
## The whole room is rebuilt from the same blueprint in either the dark neon
## "night" palette or a high-key daylight studio palette.

const ROOM_W := 22.0
const ROOM_D := 28.0
const ROOM_H := 7.4
const BACK_Z := -15.0

var theme_id := "dark"
var world_env: WorldEnvironment
var key_light: DirectionalLight3D
var dust: CPUParticles3D
var _built := false


func _ready() -> void:
	_build_all()


func set_theme(value: String) -> void:
	var next := "light" if value.to_lower() == "light" else "dark"
	if next == theme_id and _built:
		return
	theme_id = next
	if is_inside_tree():
		_build_all()


func _build_all() -> void:
	if _built:
		# The arena is a pure generated set; rebuilding is simpler and safer than
		# trying to recolor every material and light in place.
		for child: Node in get_children():
			child.free()
		world_env = null
		key_light = null
		dust = null
	_build_environment()
	_build_room()
	_build_lighting()
	_build_decor()
	_build_dust()
	_built = true


func _is_light() -> bool:
	return theme_id == "light"


func _pick(dark: Color, light: Color) -> Color:
	return light if _is_light() else dark


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.adjustment_enabled = true
	env.glow_enabled = true
	env.fog_enabled = true
	if _is_light():
		env.background_color = Color("#cbd8e2")
		env.ambient_light_color = Color("#eaf3fa")
		env.ambient_light_energy = 0.58
		env.tonemap_exposure = 0.72
		env.tonemap_white = 3.0
		env.glow_intensity = 0.26
		env.glow_strength = 0.48
		env.glow_bloom = 0.04
		env.glow_hdr_threshold = 1.25
		env.fog_light_color = Color("#d6e2eb")
		env.fog_light_energy = 0.55
		env.fog_density = 0.006
		env.fog_aerial_perspective = 0.22
		env.fog_sky_affect = 0.12
		env.ssao_radius = 1.4
		env.ssao_intensity = 0.85
		env.ssao_power = 1.2
		env.adjustment_contrast = 1.04
		env.adjustment_saturation = 1.03
	else:
		env.background_color = Color("#05090f")
		env.ambient_light_color = Color("#435571")
		env.ambient_light_energy = 0.55
		env.tonemap_exposure = 1.05
		env.tonemap_white = 6.0
		env.glow_intensity = 1.05
		env.glow_strength = 0.95
		env.glow_bloom = 0.12
		env.glow_hdr_threshold = 1.0
		env.fog_light_color = Color("#0b1826")
		env.fog_light_energy = 0.55
		env.fog_density = 0.011
		env.fog_aerial_perspective = 0.35
		env.fog_sky_affect = 0.2
		env.ssao_radius = 1.6
		env.ssao_intensity = 1.7
		env.ssao_power = 1.4
		env.adjustment_contrast = 1.08
		env.adjustment_saturation = 1.12
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)


func _build_room() -> void:
	var light := _is_light()
	# Floor slab with a world-space neon grid.
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(ROOM_W, 0.3, ROOM_D)
	var floor := MeshInstance3D.new()
	floor.name = "Floor"
	floor.mesh = floor_mesh
	floor.position = Vector3(0, -0.15, 0)
	floor.material_override = _grid_material()
	add_child(floor)

	# Ceiling and structural beams.
	var ceiling := _pick(Color("#080d13"), Color("#e3ebf1"))
	var beam := _pick(Color("#1a2531"), Color("#a9b8c5"))
	_box(Vector3(ROOM_W, 0.25, ROOM_D), Vector3(0, ROOM_H, 0), _mat(ceiling, 0.2, 0.9))
	for z: float in [-10.0, -3.5, 3.0, 9.5]:
		_box(Vector3(ROOM_W, 0.30, 0.36), Vector3(0, ROOM_H - 0.25, z), _mat(beam, 0.35, 0.45))
	var strip_albedo := _pick(Color("#7fd6ff"), Color("#ffffff"))
	var strip_emission := _pick(Color("#b9edff"), Color("#ffffff"))
	var strip_energy := 1.5 if not light else 0.55
	for x: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		_box(Vector3(0.10, 0.05, ROOM_D - 2.0), Vector3(x, ROOM_H - 0.42, 0.0),
			_emissive(strip_albedo, strip_emission, strip_energy, 1.0))

	# Back wall is a larger staged surface with a six-panel inset.
	var wall := _pick(Color("#111a25"), Color("#8499aa"))
	var panel := _pick(Color("#0c141d"), Color("#bccbd7"))
	_box(Vector3(ROOM_W, ROOM_H, 0.4), Vector3(0, ROOM_H * 0.5, BACK_Z),
		_mat(wall, 0.08 if light else 0.35, 0.55))
	var back_panel := _box(Vector3(13.0, 4.5, 0.18), Vector3(0, 2.7, BACK_Z + 0.23),
		_mat(panel, 0.04 if light else 0.5, 0.52 if light else 0.35))
	back_panel.name = "BackPanel"
	var grid_line := _pick(Color("#1f6f8e"), Color("#4e6a80"))
	var grid_glow := _pick(Color("#0b2835"), Color("#c7d6e1"))
	for i: int in 6:
		var px := -5.6 + i * 2.24
		_box(Vector3(0.035, 4.2, 0.02), Vector3(px, 2.7, BACK_Z + 0.335),
			_emissive(grid_line, grid_glow, 0.4 if not light else 0.08, 0.0))
	for row: int in 5:
		var y := 0.8 + row * 0.95
		_box(Vector3(12.8, 0.025, 0.02), Vector3(0, y, BACK_Z + 0.335),
			_emissive(grid_line, grid_glow, 0.25 if not light else 0.05, 0.0))
	# Back-wall frame trim.
	_frame(Vector2(13.6, 5.0), 2.7, BACK_Z + 0.37, Color("#ff6a1a"), 0.035)
	# Giant wordmark, kept faint so it reads as architecture rather than UI.
	var mark := Label3D.new()
	mark.name = "WallMark"
	mark.text = "AIMFORGE"
	mark.font_size = 220
	mark.pixel_size = 0.0075
	mark.modulate = Color(0.20, 0.30, 0.40, 0.26) if light else Color(0.42, 0.52, 0.63, 0.20)
	mark.outline_size = 0
	mark.position = Vector3(0, 5.95, BACK_Z + 0.34)
	mark.shaded = false
	add_child(mark)

	# Side walls: alternating ribs and tall accent strips.
	var side_wall := _pick(Color("#0d151e"), Color("#728a9d"))
	var trim := _pick(Color("#243446"), Color("#728a9d"))
	var side_glow := _pick(Color("#8de8ff"), Color("#ffffff"))
	var side_glow_energy := 1.4 if not light else 0.65
	for side: int in [-1, 1]:
		var x := side * ROOM_W * 0.5
		_box(Vector3(0.4, ROOM_H, ROOM_D), Vector3(x, ROOM_H * 0.5, 0),
			_mat(side_wall, 0.08 if light else 0.3, 0.6))
		for z: float in [-11.0, -7.0, -3.0, 1.0, 5.0, 9.0]:
			_box(Vector3(0.14, 4.2, 0.44), Vector3(x - side * 0.24, 2.5, z),
				_mat(trim, 0.35 if light else 0.6, 0.4))
			_box(Vector3(0.03, 2.8, 0.08), Vector3(x - side * 0.33, 2.4, z),
				_emissive(_pick(Color("#1b6d88"), Color("#2b9fbf")), side_glow, 0.75 if not light else 0.55, side_glow_energy))
		# Horizontal guide strip.
		_box(Vector3(0.035, 0.035, ROOM_D - 2.0), Vector3(x - side * 0.32, 0.32, 0),
			_emissive(Color("#ff6a1a"), Color("#ff9b5e"), 0.6 if not light else 0.35, 1.5))

	# Low side plinths / server blocks.
	var plinth := _pick(Color("#0b121a"), Color("#d7e2ea"))
	var plinth_top := _pick(Color("#101c26"), Color("#ffffff"))
	for side: int in [-1, 1]:
		for z: float in [-8.0, -1.0, 6.0]:
			var base := _box(Vector3(1.5, 0.75, 2.5), Vector3(side * 9.4, 0.375, z),
				_mat(plinth, 0.18 if light else 0.55, 0.38))
			base.name = "Plinth"
			_box(Vector3(1.3, 0.035, 2.2), Vector3(side * 9.4, 0.77, z),
				_emissive(plinth_top, Color("#3ce6ff"), 0.12, 0.8 if not light else 0.3))
			_box(Vector3(0.03, 0.36, 1.7), Vector3(side * 8.63, 0.45, z),
				_emissive(Color("#3ce6ff"), Color("#3ce6ff"), 0.4 if not light else 0.22, 1.0))

	# Front nook behind the player, mostly seen in the menu intro pan.
	var front_wall := _pick(Color("#0c141d"), Color("#728a9d"))
	var front_panel := _pick(Color("#172431"), Color("#d7e2ea"))
	_box(Vector3(ROOM_W, ROOM_H, 0.4), Vector3(0, ROOM_H * 0.5, 14.2), _mat(front_wall, 0.08 if light else 0.4, 0.5))
	for x: float in [-7.0, 0.0, 7.0]:
		_box(Vector3(1.7, 2.8, 0.15), Vector3(x, 1.5, 13.9), _mat(front_panel, 0.2, 0.4))
		_box(Vector3(1.5, 2.5, 0.03), Vector3(x, 1.5, 13.8),
			_emissive(_pick(Color("#13212d"), Color("#f7fbff")), Color("#38e8ff"), 0.30 if not light else 0.12, 0.6 if not light else 0.25))
	# The target lane is cleaner than the surroundings: a subtle ring on the floor.
	var ring := TorusMesh.new()
	var ring_mat := _emissive(Color("#7a3417"), Color("#ff6a1a"), 0.35 if not light else 0.22, 2.2)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(1.0, 0.4, 0.15, 0.28 if not light else 0.42)
	ring.inner_radius = 4.90
	ring.outer_radius = 4.95
	var ring_node := MeshInstance3D.new()
	ring_node.mesh = ring
	ring_node.material_override = ring_mat
	ring_node.position = Vector3(0, 0.012, -8.0)
	ring_node.rotation = Vector3(PI * 0.5, 0, 0)
	add_child(ring_node)
	# Floor accents near the shooting line.
	for x: float in [-6.4, 6.4]:
		_box(Vector3(0.06, 0.015, 3.2), Vector3(x, 0.012, 1.0),
			_emissive(Color("#ff6a1a"), Color("#ff6a1a"), 0.3 if not light else 0.2, 1.3))
	# Wall header beam with brand colour.
	_box(Vector3(ROOM_W, 0.08, 0.09), Vector3(0, 5.2, BACK_Z + 0.42),
		_emissive(Color("#ff6a1a"), Color("#ff9b5e"), 0.65 if not light else 0.38, 2.4))


func _build_lighting() -> void:
	var light := _is_light()
	key_light = DirectionalLight3D.new()
	key_light.name = "KeyLight"
	key_light.rotation_degrees = Vector3(-52, -35, 0) if light else Vector3(-42, -28, 0)
	key_light.light_color = Color("#fff2df") if light else Color("#a7c8ff")
	key_light.light_energy = 0.95 if light else 0.36
	key_light.shadow_enabled = true
	key_light.directional_shadow_max_distance = 34.0
	add_child(key_light)

	# Warm back wash separates the target plane from the wall.
	var back_light := OmniLight3D.new()
	back_light.name = "BackWash"
	back_light.position = Vector3(0, 4.3, BACK_Z + 2.2)
	back_light.light_color = Color("#ffb27a") if light else Color("#ff7330")
	back_light.light_energy = 0.95 if light else 4.0
	back_light.omni_range = 9.0
	back_light.shadow_enabled = false
	add_child(back_light)

	var cool_fill := OmniLight3D.new()
	cool_fill.name = "CoolFill"
	cool_fill.position = Vector3(0, 5.2, 1.0)
	cool_fill.light_color = Color("#d9ebff") if light else Color("#6dc9ff")
	cool_fill.light_energy = 0.70 if light else 2.5
	cool_fill.omni_range = 13.0
	cool_fill.shadow_enabled = false
	add_child(cool_fill)

	# Near-camera fill makes the procedural gun readable without a viewport.
	var gun_fill := OmniLight3D.new()
	gun_fill.name = "GunFill"
	gun_fill.position = Vector3(0.8, 2.4, 2.6)
	gun_fill.light_color = Color("#ffffff") if light else Color("#d8e7ff")
	gun_fill.light_energy = 0.55 if light else 1.8
	gun_fill.omni_range = 4.5
	gun_fill.shadow_enabled = false
	add_child(gun_fill)

	for x: float in [-7.5, -2.5, 2.5, 7.5]:
		var spot := SpotLight3D.new()
		spot.name = "CeilingSpot"
		spot.position = Vector3(x, ROOM_H - 0.55, -1.6)
		spot.rotation_degrees = Vector3(-90, 0, 0)
		spot.light_color = Color("#fff8ee") if light else Color("#bcdcff")
		spot.light_energy = 0.85 if light else 2.2
		spot.spot_range = 11.0
		spot.spot_angle = 48.0 if light else 43.0
		spot.shadow_enabled = false
		add_child(spot)


func _build_decor() -> void:
	var light := _is_light()
	# Holographic direction markers on the back wall, aligned with the grid.
	for i: int in 3:
		var x := -3.7 + i * 3.7
		var tag := Label3D.new()
		tag.text = "%02d" % (i + 1)
		tag.font_size = 44
		tag.pixel_size = 0.008
		tag.modulate = Color(0.24, 0.36, 0.46, 0.48) if light else Color(0.45, 0.68, 0.82, 0.55)
		tag.position = Vector3(x, 4.95, BACK_Z + 0.36)
		tag.shaded = false
		add_child(tag)
	# Thin floating side rails add depth to wide shots.
	for side: int in [-1, 1]:
		_box(Vector3(0.06, 0.06, 16.0), Vector3(side * 7.7, 5.45, -3.0),
			_emissive(_pick(Color("#24465a"), Color("#b8cbd9")), _pick(Color("#4be3ff"), Color("#e6f7ff")), 0.22 if not light else 0.10, 0.9))
	# Simple foreground console/desk silhouette at the shooting line.
	var console := _pick(Color("#0a1119"), Color("#f2f6f8"))
	var console_top := _pick(Color("#101b25"), Color("#ffffff"))
	for side: int in [-1, 1]:
		var base := _box(Vector3(1.4, 0.72, 0.8), Vector3(side * 5.8, 0.36, 1.8), _mat(console, 0.35 if light else 0.6, 0.32))
		base.name = "Console"
		_box(Vector3(1.2, 0.03, 0.58), Vector3(side * 5.8, 0.74, 1.8),
			_emissive(console_top, Color("#ff6a1a"), 0.2 if not light else 0.10, 1.2))
		_box(Vector3(0.7, 0.04, 0.4), Vector3(side * 5.8, 0.755, 1.62),
			_emissive(_pick(Color("#17242f"), Color("#f7fbff")), Color("#56dcff"), 0.18 if not light else 0.08, 0.8))


func _build_dust() -> void:
	dust = CPUParticles3D.new()
	dust.name = "Dust"
	dust.amount = 42 if _is_light() else 64
	dust.lifetime = 11.0
	dust.preprocess = 11.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(9.0, 3.4, 12.0)
	dust.position = Vector3(0, 3.4, -5.0)
	dust.direction = Vector3(0, 1, 0)
	dust.spread = 180.0
	dust.gravity = Vector3(0, 0.015, 0)
	dust.initial_velocity_min = 0.015
	dust.initial_velocity_max = 0.09
	dust.scale_amount_min = 0.5
	dust.scale_amount_max = 1.4
	dust.color = Color(0.35, 0.42, 0.48, 0.14) if _is_light() else Color(0.55, 0.78, 0.95, 0.24)
	var mote := SphereMesh.new()
	mote.radius = 0.012
	mote.height = 0.024
	mote.radial_segments = 4
	mote.rings = 2
	mote.material = _emissive(Color("#c7d2dc") if _is_light() else Color("#7fc9ff"),
		Color("#ffffff") if _is_light() else Color("#bfeaff"), 0.5 if _is_light() else 0.6, 1.5)
	dust.mesh = mote
	add_child(dust)


func _grid_material() -> ShaderMaterial:
	var light := _is_light()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.035, 0.06, 0.085);
uniform vec3 grid_color : source_color = vec3(0.16, 0.42, 0.56);
uniform vec3 accent_color : source_color = vec3(1.0, 0.40, 0.10);
uniform float cell = 1.0;
uniform float line_strength = 0.16;
uniform float major_strength = 0.04;
uniform float emission_strength = 1.0;
uniform float floor_roughness = 0.30;
uniform float floor_metallic = 0.55;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 coord = world_pos.xz / cell;
	vec2 grid = abs(fract(coord - 0.5) - 0.5) / fwidth(coord);
	float line = 1.0 - min(min(grid.x, grid.y), 1.0);
	float major = 1.0 - min(min(abs(fract(coord.x / 5.0 + 0.5) - 0.5) / fwidth(coord.x / 5.0) * 5.0,
								   abs(fract(coord.y / 5.0 + 0.5) - 0.5) / fwidth(coord.y / 5.0) * 5.0), 1.0);
	vec3 col = base_color + grid_color * line * line_strength;
	col += accent_color * major * major_strength;
	float lane = smoothstep(5.9, 6.0, abs(world_pos.x)) - smoothstep(6.0, 6.15, abs(world_pos.x));
	col += accent_color * lane * 0.012;
	ALBEDO = col;
	ROUGHNESS = floor_roughness;
	METALLIC = floor_metallic;
	EMISSION = (grid_color * line * 0.06 + accent_color * lane * 0.015) * emission_strength;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	if light:
		material.set_shader_parameter("base_color", Color("#b4c4d1"))
		material.set_shader_parameter("grid_color", Color("#526f85"))
		material.set_shader_parameter("accent_color", Color("#ff7a2f"))
		material.set_shader_parameter("line_strength", 0.24)
		material.set_shader_parameter("major_strength", 0.05)
		material.set_shader_parameter("emission_strength", 0.12)
		material.set_shader_parameter("floor_roughness", 0.28)
		material.set_shader_parameter("floor_metallic", 0.10)
	else:
		material.set_shader_parameter("base_color", Color("#0e1822"))
		material.set_shader_parameter("grid_color", Color("#2a6e8d"))
		material.set_shader_parameter("accent_color", Color("#ff6a1a"))
		material.set_shader_parameter("line_strength", 0.16)
		material.set_shader_parameter("major_strength", 0.04)
		material.set_shader_parameter("emission_strength", 1.0)
		material.set_shader_parameter("floor_roughness", 0.30)
		material.set_shader_parameter("floor_metallic", 0.55)
	return material


func _frame(size: Vector2, center_y: float, z: float, color: Color, thickness: float) -> void:
	var m := _emissive(color, color, 0.55 if not _is_light() else 0.38, 1.8)
	_box(Vector3(size.x + thickness, thickness, 0.06), Vector3(0, center_y + size.y * 0.5, z), m)
	_box(Vector3(size.x + thickness, thickness, 0.06), Vector3(0, center_y - size.y * 0.5, z), m)
	_box(Vector3(thickness, size.y, 0.06), Vector3(-size.x * 0.5, center_y, z), m)
	_box(Vector3(thickness, size.y, 0.06), Vector3(size.x * 0.5, center_y, z), m)


func _box(size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.rotation = rot
	node.material_override = material
	add_child(node)
	return node


func _mat(color: Color, metallic: float = 0.0, roughness: float = 0.6) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material


func _emissive(albedo: Color, emission: Color, energy: float = 1.0, albedo_energy: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = albedo
	material.emission_enabled = true
	material.emission = emission
	material.emission_energy_multiplier = maxf(energy, 0.0)
	if albedo_energy > 0.0:
		material.albedo_color = albedo * albedo_energy
	material.roughness = 0.45
	material.metallic = 0.15
	return material
