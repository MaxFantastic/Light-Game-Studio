class_name AimRankBadge
extends Control

var rank_label := "GOLD"
var rank_zh := "黄金"
var tint := Color("#ffc24a")
var compact := false

var _name_label: Label
var _zh_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(92, 88)
	_name_label = Label.new()
	_name_label.text = rank_label
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_label.add_theme_color_override("font_color", tint)
	_name_label.add_theme_font_size_override("font_size", 13)
	_name_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_name_label.offset_top = -6
	_name_label.offset_bottom = -6
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name_label)
	_zh_label = Label.new()
	_zh_label.text = rank_zh
	_zh_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zh_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_zh_label.add_theme_color_override("font_color", Color(tint.r, tint.g, tint.b, 0.65))
	_zh_label.add_theme_font_size_override("font_size", 11)
	_zh_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_zh_label.offset_top = 16
	_zh_label.offset_bottom = 16
	_zh_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_zh_label)
	resized.connect(queue_redraw)
	_apply_compact()


func set_rank(new_name: String, new_zh: String, color: Color, is_compact: bool = false) -> void:
	rank_label = new_name
	rank_zh = new_zh
	tint = color
	compact = is_compact
	if _name_label != null:
		_name_label.text = new_name
		_name_label.add_theme_color_override("font_color", tint)
	if _zh_label != null:
		_zh_label.text = new_zh
		_zh_label.add_theme_color_override("font_color", Color(tint.r, tint.g, tint.b, 0.65))
	_apply_compact()
	queue_redraw()


func _apply_compact() -> void:
	if _name_label == null or _zh_label == null:
		return
	_name_label.add_theme_font_size_override("font_size", 11 if compact else 14)
	_zh_label.add_theme_font_size_override("font_size", 9 if compact else 11)
	_zh_label.visible = not compact
	_name_label.offset_top = -4 if compact else -6
	_name_label.offset_bottom = -4 if compact else -6
	_zh_label.offset_top = 14 if compact else 16
	_zh_label.offset_bottom = 14 if compact else 16
	custom_minimum_size = Vector2(76, 72) if compact else Vector2(92, 88)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * (0.39 if not compact else 0.41)
	var points := PackedVector2Array()
	for i in 6:
		var angle := -PI * 0.5 + float(i) * TAU / 6.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	var closed := PackedVector2Array(points)
	closed.append(points[0])
	draw_colored_polygon(points, Color(tint.r, tint.g, tint.b, 0.075))
	# Layered outlines give the badge a neon edge without a real glow pass.
	draw_polyline(closed, Color(tint.r, tint.g, tint.b, 0.10), 6.0, true)
	draw_polyline(closed, Color(tint.r, tint.g, tint.b, 0.90), 1.6, true)
	var inner := PackedVector2Array()
	for i in 6:
		var angle := -PI * 0.5 + float(i) * TAU / 6.0
		inner.append(center + Vector2(cos(angle), sin(angle)) * radius * 0.72)
	inner.append(inner[0])
	draw_polyline(inner, Color(tint.r, tint.g, tint.b, 0.30), 1.0, true)
	for i in 6:
		var angle := -PI * 0.5 + float(i) * TAU / 6.0
		var a := center + Vector2(cos(angle), sin(angle)) * radius
		var b := center + Vector2(cos(angle), sin(angle)) * (radius + 4.0)
		draw_line(a, b, Color(tint.r, tint.g, tint.b, 0.55), 1.0, true)
	var left := PackedVector2Array([
		center + Vector2(-radius * 0.40, -radius * 0.50),
		center + Vector2(-radius * 0.40, radius * 0.50),
		center + Vector2(-radius * 0.28, radius * 0.50),
	])
	draw_polyline(left, Color(tint.r, tint.g, tint.b, 0.18), 1.0, true)
	var right := PackedVector2Array([
		center + Vector2(radius * 0.40, -radius * 0.50),
		center + Vector2(radius * 0.40, radius * 0.50),
		center + Vector2(radius * 0.28, radius * 0.50),
	])
	draw_polyline(right, Color(tint.r, tint.g, tint.b, 0.18), 1.0, true)
