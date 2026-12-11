class_name AimTarget
extends Node3D
## One energy orb. Visuals are generated per target so each drill can change
## colour and size without shipping a single texture.

const RING_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(1.0, 0.42, 0.10, 1.0);
uniform float rim_power = 2.1;
void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - facing, rim_power);
	ALBEDO = tint.rgb * (0.20 + fres * 0.90);
	EMISSION = tint.rgb * (0.35 + fres * 2.25);
	ALPHA = clamp(0.06 + fres * 0.85, 0.0, 1.0);
}
"""

var radius := 0.3
var tint := Color("#ff6a1a")
var active := true
var preview := false
var track_mode := false
var spawn_age := 0.0
var lifetime := -1.0
var timed := false
var target_scale := 1.0
var camera: Camera3D

var _root_scale := 1.0
var _ring_pivot: Node3D
var _timer_ring: MeshInstance3D
var _label: Label3D
var _halo: Sprite3D
var _started := false
var _base_ring_scale := 1.0


func setup(mode: Dictionary, camera_node: Camera3D, scale_value: float = 1.0) -> void:
	radius = float(mode.get("radius", 0.3))
	tint = mode.get("color", Color("#ff6a1a"))
	camera = camera_node
	target_scale = scale_value
	track_mode = String(mode.get("spawn", "")) == "track"
	preview = false
	_build()


func setup_preview(preview_radius: float, preview_tint: Color, camera_node: Camera3D) -> void:
	radius = preview_radius
	tint = preview_tint
	camera = camera_node
	preview = true
	track_mode = false
	_build()


func _build() -> void:
	_root_scale = target_scale
	scale = Vector3.ONE * _root_scale

	var halo_texture := _halo_texture()
	_halo = Sprite3D.new()
	_halo.name = "Halo"
	_halo.texture = halo_texture
	_halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_halo.shaded = false
	_halo.no_depth_test = false
	_halo.pixel_size = radius * 5.4 / 64.0
	_halo.modulate = Color(tint.r, tint.g, tint.b, 0.42)
	add_child(_halo)

	var shell := MeshInstance3D.new()
	shell.name = "Shell"
	var shell_mesh := SphereMesh.new()
	shell_mesh.radius = radius * 1.03
	shell_mesh.height = radius * 2.06
	shell_mesh.radial_segments = 32
	shell_mesh.rings = 20
	shell.mesh = shell_mesh
	var shell_material := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = RING_SHADER
	shell_material.shader = shader
	shell_material.set_shader_parameter("tint", tint)
	shell_material.set_shader_parameter("rim_power", 2.0 if not track_mode else 1.6)
	shell.material_override = shell_material
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shell)

	var core := MeshInstance3D.new()
	core.name = "Core"
	var core_mesh := SphereMesh.new()
	core_mesh.radius = radius * (0.46 if not track_mode else 0.60)
	core_mesh.height = core_mesh.radius * 2.0
	core_mesh.radial_segments = 24
	core_mesh.rings = 14
	core.mesh = core_mesh
	var core_material := StandardMaterial3D.new()
	core_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_material.albedo_color = tint.lerp(Color.WHITE, 0.58)
	core_material.emission_enabled = true
	core_material.emission = tint.lerp(Color.WHITE, 0.55)
	core_material.emission_energy_multiplier = 2.8
	core.material_override = core_material
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(core)

	_ring_pivot = Node3D.new()
	_ring_pivot.name = "RingPivot"
	add_child(_ring_pivot)
	var outer_ring := MeshInstance3D.new()
	outer_ring.name = "OuterRing"
	var torus := TorusMesh.new()
	torus.inner_radius = radius * 1.20
	torus.outer_radius = radius * 1.255
	torus.rings = 48
	torus.ring_segments = 8
	outer_ring.mesh = torus
	var ring_material := StandardMaterial3D.new()
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_material.albedo_color = tint.lerp(Color.WHITE, 0.25)
	ring_material.emission_enabled = true
	ring_material.emission = tint.lerp(Color.WHITE, 0.20)
	ring_material.emission_energy_multiplier = 3.2
	outer_ring.material_override = ring_material
	outer_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring_pivot.add_child(outer_ring)

	var accent_ring := MeshInstance3D.new()
	accent_ring.name = "AccentRing"
	var accent_mesh := TorusMesh.new()
	accent_mesh.inner_radius = radius * 1.48
	accent_mesh.outer_radius = radius * 1.505
	accent_mesh.rings = 40
	accent_mesh.ring_segments = 6
	accent_ring.mesh = accent_mesh
	var accent_material := StandardMaterial3D.new()
	accent_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	accent_material.albedo_color = Color(tint.r, tint.g, tint.b, 0.52)
	accent_material.emission_enabled = true
	accent_material.emission = tint
	accent_material.emission_energy_multiplier = 1.6
	accent_ring.material_override = accent_material
	accent_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	accent_ring.rotation.x = PI * 0.5
	_ring_pivot.add_child(accent_ring)

	if track_mode:
		# Tracking targets get a second orbit ring to read rotation speed.
		var orbit := MeshInstance3D.new()
		var orbit_mesh := TorusMesh.new()
		orbit_mesh.inner_radius = radius * 1.75
		orbit_mesh.outer_radius = radius * 1.79
		orbit_mesh.rings = 56
		orbit_mesh.ring_segments = 5
		orbit.mesh = orbit_mesh
		orbit.material_override = accent_material
		orbit.rotation = Vector3(PI * 0.35, 0, PI * 0.18)
		orbit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ring_pivot.add_child(orbit)

	# A countdown ring and readout only exist for reaction mode targets.
	_timer_ring = MeshInstance3D.new()
	_timer_ring.name = "TimerRing"
	var timer_mesh := TorusMesh.new()
	timer_mesh.inner_radius = radius * 1.72
	timer_mesh.outer_radius = radius * 1.78
	timer_mesh.rings = 56
	timer_mesh.ring_segments = 6
	_timer_ring.mesh = timer_mesh
	var timer_material := StandardMaterial3D.new()
	timer_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	timer_material.albedo_color = Color("#ffcc66")
	timer_material.emission_enabled = true
	timer_material.emission = Color("#ffb347")
	timer_material.emission_energy_multiplier = 2.0
	timer_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_timer_ring.material_override = timer_material
	_timer_ring.rotation.x = PI * 0.5
	_timer_ring.visible = false
	_ring_pivot.add_child(_timer_ring)

	_label = Label3D.new()
	_label.name = "Countdown"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 34
	_label.pixel_size = 0.0055
	_label.modulate = Color("#ffd37a")
	_label.outline_size = 8
	_label.outline_modulate = Color(0.02, 0.02, 0.03, 0.9)
	_label.position = Vector3(0, radius * 1.9 + 0.12, 0)
	_label.visible = false
	add_child(_label)

	_spawn_tween()


func _spawn_tween() -> void:
	var from := 0.02 if not preview else 0.45
	scale = Vector3.ONE * _root_scale * from
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * _root_scale, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_started = true


func configure_timer(seconds: float) -> void:
	timed = true
	lifetime = seconds
	spawn_age = 0.0
	if _timer_ring != null:
		_timer_ring.visible = true
		_base_ring_scale = 1.35
		_timer_ring.scale = Vector3.ONE * _base_ring_scale
	if _label != null:
		_label.visible = true


func update_target(delta: float, elapsed: float) -> void:
	spawn_age += delta
	if not is_instance_valid(self):
		return
	if _ring_pivot != null and camera != null and is_instance_valid(camera):
		var to_camera := camera.global_position - global_position
		if to_camera.length_squared() > 0.001:
			_ring_pivot.look_at(camera.global_position, Vector3.UP)
	if preview:
		rotate_y(delta * 0.35)
		position.y += sin(elapsed * 1.1 + float(get_instance_id() % 7)) * delta * 0.08
		return
	if _halo != null:
		var pulse := 1.0 + sin(elapsed * 3.2 + float(get_instance_id() % 11)) * 0.035
		_halo.scale = Vector3.ONE * pulse
	if timed and lifetime > 0.0:
		var remaining := maxf(lifetime - spawn_age, 0.0)
		var t := clampf(remaining / lifetime, 0.0, 1.0)
		if _timer_ring != null:
			_timer_ring.scale = Vector3.ONE * lerpf(1.0, 1.55, t)
			var material := _timer_ring.material_override as StandardMaterial3D
			if material != null:
				material.albedo_color = Color("#ff4a4a").lerp(Color("#ffd36a"), t)
				material.emission = Color("#ff4a4a").lerp(Color("#ffd36a"), t)
		if _label != null:
			_label.text = "%.1f" % remaining
			_label.modulate = Color("#ff7a66").lerp(Color("#ffd37a"), t)
		if remaining <= 0.0:
			active = false


func hit_distance(origin: Vector3, direction: Vector3) -> float:
	if not active or preview:
		return -1.0
	var hit_radius := radius * maxf(scale.x, 0.05) * 0.96
	var center := global_position
	var oc := origin - center
	var b := oc.dot(direction)
	var c := oc.length_squared() - hit_radius * hit_radius
	var disc := b * b - c
	if disc < 0.0:
		return -1.0
	var t := -b - sqrt(disc)
	if t <= 0.05:
		t = -b + sqrt(disc)
		if t <= 0.05:
			return -1.0
	return t


func hit_point(origin: Vector3, distance: float, direction: Vector3) -> Vector3:
	return origin + direction * distance


func consume() -> void:
	active = false
	visible = false


func _halo_texture() -> Texture2D:
	return _shared_halo_texture()


static var _halo_cache: Texture2D


static func _shared_halo_texture() -> Texture2D:
	if _halo_cache != null:
		return _halo_cache
	var size := 64
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y: int in size:
		for x: int in size:
			var uv := Vector2((x + 0.5) / size - 0.5, (y + 0.5) / size - 0.5)
			var d := clampf(uv.length() * 2.0, 0.0, 1.0)
			var alpha := pow(maxf(1.0 - d, 0.0), 2.6) * 0.9
			alpha += pow(maxf(1.0 - d, 0.0), 8.0) * 0.5
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(alpha, 0.0, 1.0)))
	_halo_cache = ImageTexture.create_from_image(image)
	return _halo_cache
