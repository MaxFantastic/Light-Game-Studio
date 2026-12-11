class_name AimScreenFX
extends ColorRect
## Vignette + scanline treatment shared by every screen. It is intentionally
## subtle in the HUD and heavier in the menu, where it helps the 3D arena read as
## a background instead of competing with the interface.

const FX_SHADER := """
shader_type canvas_item;
render_mode unshaded;

uniform float intensity = 0.55;
uniform float scan_amount : hint_range(0.0, 1.0) = 0.35;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 p = (uv - 0.5) * vec2(1.0, 1.32);
	float vignette = smoothstep(0.30, 0.82, length(p));
	float scan = (sin(uv.y * 1500.0) * 0.5 + 0.5) * 0.022 * scan_amount;
	float grain = (hash12(uv * vec2(1280.0, 720.0) + TIME * 9.0) - 0.5) * 0.016;
	float edge = smoothstep(0.46, 0.70, max(abs(uv.x - 0.5), abs(uv.y - 0.5)));
	float a = (vignette * 0.48 + scan + grain * 0.55 + edge * 0.06) * intensity;
	COLOR = vec4(0.0, 0.004, 0.008, clamp(a, 0.0, 0.85));
}
"""

var _material: ShaderMaterial


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader := Shader.new()
	shader.code = FX_SHADER
	_material = ShaderMaterial.new()
	_material.shader = shader
	material = _material
	process_mode = Node.PROCESS_MODE_ALWAYS


func set_intensity(value: float, scan: float = 0.35) -> void:
	if _material == null:
		return
	_material.set_shader_parameter("intensity", clampf(value, 0.0, 1.5))
	_material.set_shader_parameter("scan_amount", clampf(scan, 0.0, 1.0))
