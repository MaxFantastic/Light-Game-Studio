class_name AimImpactFX
extends Control
## A short, screen-space punctuation mark for every confirmed hit. It stays
## under the HUD so numbers remain readable, but above the 3D arena so the flash
## feels attached to the impact instead of the interface.

const DURATION := 0.26

var _time := 0.0
var _tint := Color("#ff6a1a")
var _critical := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS


func trigger(tint: Color, critical: bool = false) -> void:
	_tint = tint
	_critical = critical
	_time = DURATION
	queue_redraw()


func _process(delta: float) -> void:
	if _time <= 0.0:
		return
	_time = maxf(_time - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if _time <= 0.0:
		return
	var progress := clampf(1.0 - _time / DURATION, 0.0, 1.0)
	var fade := 1.0 - progress
	var center := size * 0.5
	var hot := Color("#fff4d7") if _critical else Color("#ffffff")
	var tint := Color("#ffc24a") if _critical else _tint

	if _critical:
		# A low, warm edge wash makes a core hit feel different from a graze.
		var edge := Color(tint.r, tint.g, tint.b, 0.10 * fade)
		draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), edge, false, 3.0)
		var bracket := Color(hot.r, hot.g, hot.b, 0.55 * fade)
		var inset := 28.0
		var arm := 24.0
		for corner: Vector2 in [Vector2(inset, inset), Vector2(size.x - inset, inset),
				Vector2(inset, size.y - inset), Vector2(size.x - inset, size.y - inset)]:
			var sx := 1.0 if corner.x < center.x else -1.0
			var sy := 1.0 if corner.y < center.y else -1.0
			draw_line(corner, corner + Vector2(arm * sx, 0), bracket, 1.5, true)
			draw_line(corner, corner + Vector2(0, arm * sy), bracket, 1.5, true)

	# Expanding confirmation ring.
	var ring_radius := 18.0 + progress * (126.0 if _critical else 92.0)
	var ring_alpha := fade * (0.65 if _critical else 0.42)
	draw_arc(center, ring_radius, 0.0, TAU, 64, Color(tint.r, tint.g, tint.b, ring_alpha), 2.0 if _critical else 1.4, true)
	draw_arc(center, ring_radius * 0.62, 0.0, TAU, 48, Color(hot.r, hot.g, hot.b, ring_alpha * 0.45), 1.0, true)

	# Radial shards were removed on purpose: the hit reads as a clean pulse,
	# not a starburst that covers the target lane.
	# White-hot centre.
	var core := maxf(1.0, 4.0 * fade)
	draw_circle(center, core + 1.0, Color(0, 0, 0, fade * 0.35))
	draw_circle(center, core, Color(hot.r, hot.g, hot.b, fade * 0.9))
