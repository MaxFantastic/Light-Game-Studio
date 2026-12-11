class_name AimModeCard
extends Button

var mode_data: Dictionary = {}
var mode_index := 0
var selected := false

var _hovered := false
var _has_keyboard_focus := false
var _code_label: Label
var _zh_label: Label
var _tag_label: Label
var _num_label: Label
var _built := false


func _ready() -> void:
	custom_minimum_size = Vector2(0, 64)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	flat = true
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	connect("mouse_entered", _on_hover.bind(true))
	connect("mouse_exited", _on_hover.bind(false))
	connect("focus_entered", _on_focus.bind(true))
	connect("focus_exited", _on_focus.bind(false))
	_build_labels()
	resized.connect(_layout)
	_layout()


func setup(index: int, data: Dictionary) -> void:
	mode_index = index
	mode_data = data
	if _built:
		_refresh_labels()
		queue_redraw()


func set_selected(value: bool) -> void:
	selected = value
	_refresh_labels()
	queue_redraw()


func _build_labels() -> void:
	if _built:
		return
	_built = true
	_num_label = _make_label("01", 10, Color("#546373"))
	_code_label = _make_label("GRIDSHOT", 15, Color("#dfe9f2"))
	_zh_label = _make_label("网格速射", 13, Color("#8ea0b2"))
	_tag_label = _make_label("点击 / 切换", 10, Color("#5d6c7b"))
	_tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_refresh_labels()


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _refresh_labels() -> void:
	if not _built or mode_data.is_empty():
		return
	var tint: Color = mode_data.get("color", Color("#ff6a1a"))
	_code_label.text = String(mode_data.get("code", "DRILL"))
	_zh_label.text = String(mode_data.get("zh", "训练"))
	_tag_label.text = String(mode_data.get("tag", ""))
	_num_label.text = "%02d" % (mode_index + 1)
	_num_label.add_theme_color_override("font_color", tint if selected else Color("#546373"))
	_code_label.add_theme_color_override("font_color", Color("#f4f7fb") if selected else Color("#b9c6d3"))
	_zh_label.add_theme_color_override("font_color", Color(tint.r, tint.g, tint.b, 0.92) if selected else Color("#7f8f9f"))
	_tag_label.add_theme_color_override("font_color", Color(tint.r, tint.g, tint.b, 0.70) if selected else Color("#52616f"))
	_layout()


func _layout() -> void:
	if not _built:
		return
	var w := size.x
	_num_label.position = Vector2(13, 9)
	_num_label.size = Vector2(22, 16)
	_code_label.position = Vector2(38, 8)
	_code_label.size = Vector2(w - 94, 24)
	_zh_label.position = Vector2(38, 31)
	_zh_label.size = Vector2(w - 52, 22)
	_tag_label.position = Vector2(w - 132, 34)
	_tag_label.size = Vector2(118, 16)
	queue_redraw()


func _on_hover(value: bool) -> void:
	_hovered = value
	queue_redraw()


func _on_focus(value: bool) -> void:
	_has_keyboard_focus = value
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 1.0 or h <= 1.0:
		return
	var tint: Color = mode_data.get("color", Color("#ff6a1a")) if not mode_data.is_empty() else Color("#ff6a1a")
	var fill := Color(0.030, 0.052, 0.070, 0.90)
	if selected:
		fill = Color(0.050, 0.083, 0.105, 0.97)
	elif _hovered:
		fill = Color(0.042, 0.070, 0.090, 0.95)
	var polygon := PackedVector2Array([
		Vector2(0, 0), Vector2(w - 12, 0), Vector2(w, 12), Vector2(w, h), Vector2(0, h)
	])
	draw_colored_polygon(polygon, fill)
	var outline := PackedVector2Array([
		Vector2(0, 0), Vector2(w - 12, 0), Vector2(w, 12), Vector2(w, h), Vector2(0, h), Vector2(0, 0)
	])
	var border := Color(tint.r, tint.g, tint.b, 0.78) if selected else Color(1, 1, 1, 0.075)
	if _hovered and not selected:
		border = Color(tint.r, tint.g, tint.b, 0.38)
	if _has_keyboard_focus:
		border = Color(tint.r, tint.g, tint.b, 0.95)
	draw_polyline(outline, border, 1.0, true)
	draw_rect(Rect2(0, 0, 2.5 if selected else 1.0, h), tint if selected else Color(tint.r, tint.g, tint.b, 0.25))
	if selected:
		var arrow := PackedVector2Array([
			Vector2(w - 18, h * 0.5 - 5), Vector2(w - 12, h * 0.5), Vector2(w - 18, h * 0.5 + 5)
		])
		draw_colored_polygon(arrow, tint)
	# Difficulty pips, bottom right.
	var bars := AimModes.difficulty_bars(String(mode_data.get("difficulty", "标准"))) if not mode_data.is_empty() else 1
	for i in 4:
		var pip := Rect2(w - 74 + i * 9, h - 15, 5, 6)
		draw_rect(pip, Color(tint.r, tint.g, tint.b, 0.80) if i < bars else Color(1, 1, 1, 0.10))
	# Thin scan line through selected cards.
	if selected:
		draw_line(Vector2(2, h - 2), Vector2(w - 13, h - 2), Color(tint.r, tint.g, tint.b, 0.35), 1.0)
