class_name AimTargetEmblem
extends Control
## Animated target reticle for the menu hero panel. Pure drawing, no textures.

var tint := Color("#ff6a1a")
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


func set_tint(color: Color) -> void:
	tint = color
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var base := minf(size.x, size.y) * 0.5
	var dim := Color(tint.r, tint.g, tint.b, 0.16)
	var mid := Color(tint.r, tint.g, tint.b, 0.42)
	var bright := Color(tint.r, tint.g, tint.b, 0.92)

	draw_circle(center, base * 0.70, Color(tint.r, tint.g, tint.b, 0.035))
	draw_arc(center, base * 0.68, 0.0, TAU, 64, dim, 1.0, true)
	draw_arc(center, base * 0.46, 0.0, TAU, 48, Color(tint.r, tint.g, tint.b, 0.20), 1.0, true)

	# Dashed outer ring rotates slowly.
	var segments := 16
	for i in segments:
		var start := _time * 0.12 + float(i) * TAU / float(segments)
		draw_arc(center, base * 0.84, start, start + TAU / float(segments) * 0.56, 8, mid, 2.0, true)

	# Gyroscopic ellipses: rotate a circle into two crossing orbital planes.
	for orbit in 2:
		var points := PackedVector2Array()
		var angle_offset := _time * (0.35 if orbit == 0 else -0.27)
		for i in 48:
			var theta := float(i) / 48.0 * TAU
			var x := cos(theta) * base * 0.55
			var y := sin(theta) * base * 0.22
			var rot := angle_offset + (0.55 if orbit == 0 else -0.55)
			points.append(center + Vector2(x * cos(rot) - y * sin(rot), x * sin(rot) + y * cos(rot)))
		draw_polyline(points, Color(tint.r, tint.g, tint.b, 0.30 if orbit == 0 else 0.18), 1.0, true)
		var dot_angle := _time * (0.9 if orbit == 0 else -0.75)
		var dx := cos(dot_angle) * base * 0.55
		var dy := sin(dot_angle) * base * 0.22
		var rot2 := angle_offset + (0.55 if orbit == 0 else -0.55)
		var dot_pos := center + Vector2(dx * cos(rot2) - dy * sin(rot2), dx * sin(rot2) + dy * cos(rot2))
		draw_circle(dot_pos, 3.2, Color(tint.r, tint.g, tint.b, 0.14))
		draw_circle(dot_pos, 1.7, bright)

	# Crosshair core.
	var unit := base * 0.16
	draw_line(center + Vector2(-unit * 1.8, 0), center + Vector2(-unit * 0.55, 0), bright, 1.6, true)
	draw_line(center + Vector2(unit * 0.55, 0), center + Vector2(unit * 1.8, 0), bright, 1.6, true)
	draw_line(center + Vector2(0, -unit * 1.8), center + Vector2(0, -unit * 0.55), bright, 1.6, true)
	draw_line(center + Vector2(0, unit * 0.55), center + Vector2(0, unit * 1.8), bright, 1.6, true)
	draw_circle(center, unit * 0.30, bright)
	draw_arc(center, unit * 1.15, 0.0, TAU, 32, Color(tint.r, tint.g, tint.b, 0.22), 1.0, true)
