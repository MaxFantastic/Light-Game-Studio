class_name AimUI
extends Control
## The complete interface for AIMFORGE. All five screens live here so the game
## loop can stay tiny: the UI owns presentation and emits high-level intents.

signal start_requested
signal mode_selected(mode_id: String)
signal quit_requested
signal resume_requested
signal restart_requested
signal abandon_requested
signal settings_closed
signal setting_changed(key: String, value: Variant)
signal reset_settings_requested

const TEXT := Color("#e9f0f7")
const MUTED := Color("#8797a7")
const FAINT := Color("#546575")
const BORDER := Color("#1d2c38")
const PANEL_BG := Color(0.028, 0.047, 0.062, 0.91)
const DIM_BG := Color(0.004, 0.008, 0.013, 0.72)

var save_data: AimSave
var sfx: AimSfx
var selected_mode := "gridshot"
var settings: Dictionary = {}
var current_screen := "menu"

var _font_ui: SystemFont
var _font_display: SystemFont
var _font_mono: SystemFont
var _font_heavy: SystemFont
var _syncing_settings := false
var _settings_origin := "menu"

var menu_root: Control
var hud_root: Control
var countdown_root: Control
var pause_root: Control
var results_root: Control
var settings_root: Control
var stats_root: Control
var _fx: AimScreenFX
var _impact_fx: AimImpactFX
var _crosshair: AimCrosshair
var _menu_dim: ColorRect
var _mode_cards: Dictionary = {}

# Menu labels.
var _hero_code: Label
var _hero_zh: Label
var _hero_tag: Label
var _hero_desc: Label
var _hero_duration: Label
var _hero_difficulty: Label
var _hero_tip: Label
var _hero_accent: ColorRect
var _hero_emblem: AimTargetEmblem
var _hero_start: Button
var _chips_row: HBoxContainer
var _profile_level: Label
var _profile_bar: ProgressBar
var _profile_tag: Label
var _best_score: Label
var _best_rank: Label
var _best_badge: AimRankBadge
var _recent_sparkline: AimSparkline
var _recent_line: Label
var _menu_start_hint: Label

# HUD labels.
var _hud_time: Label
var _hud_mode: Label
var _hud_score: Label
var _hud_accuracy: Label
var _hud_hits: Label
var _hud_combo: Label
var _hud_combo_fill: ColorRect
var _hud_pb: Label
var _hud_fps: Label
var _hud_track: Control
var _hud_track_label: Label
var _hud_track_fill: ColorRect
var _popup_layer: Control
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_tween: Tween

# Countdown.
var _countdown_number: Label
var _countdown_mode: Label
var _countdown_sub: Label
var _countdown_hint: Label

# Pause.
var _pause_mode: Label

# Results.
var _result_mode: Label
var _result_zh: Label
var _result_badge: AimRankBadge
var _result_rank: Label
var _result_new_best: Label
var _result_score: Label
var _result_previous: Label
var _result_accuracy: Label
var _result_reaction: Label
var _result_streak: Label
var _result_hits: Label
var _result_shots: Label
var _result_duration: Label
var _result_sparkline: AimSparkline
var _result_progress: ProgressBar
var _result_progress_label: Label
var _results_score_tween: Tween

# Settings.
var _settings_values: Dictionary = {}
var _setting_rows: Dictionary = {}
var _setting_checks: Dictionary = {}
var _setting_swatches: Dictionary = {}
var _sensitivity_mode_buttons: Dictionary = {}
var _sensitivity_mode_hint: Label
var _room_theme_buttons: Dictionary = {}
var _settings_crosshair: AimCrosshair
var _settings_preview_panel: Panel

# Stats.
var _stats_level: Label
var _stats_level_bar: ProgressBar
var _stats_plays: Label
var _stats_accuracy: Label
var _stats_shots: Label
var _stats_playtime: Label
var _stats_table: GridContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	if save_data == null:
		save_data = AimSave.new()
	settings = save_data.settings.duplicate(true)
	selected_mode = String(AimModes.MODES[0]["id"])
	_build_fonts()
	_build_theme()
	_build_fx()
	_build_menu()
	_build_hud()
	_build_countdown()
	_build_pause()
	_build_results()
	_build_settings()
	_build_stats()
	_build_toast()
	_crosshair.configure(settings)
	_settings_crosshair.configure(settings)
	show_menu()


# ---------------------------------------------------------------------------
# Public API used by main.gd
# ---------------------------------------------------------------------------

func show_menu() -> void:
	_hide_toast()
	_hide_modal()
	menu_root.visible = true
	hud_root.visible = false
	countdown_root.visible = false
	pause_root.visible = false
	results_root.visible = false
	settings_root.visible = false
	stats_root.visible = false
	_crosshair.visible = false
	_fx.set_intensity(0.62, 0.45)
	current_screen = "menu"
	_refresh_menu()
	call_deferred("_start_menu_focus")


func show_hud(mode_data: Dictionary) -> void:
	_hide_toast()
	_hide_modal()
	menu_root.visible = false
	hud_root.visible = true
	countdown_root.visible = false
	pause_root.visible = false
	results_root.visible = false
	settings_root.visible = false
	stats_root.visible = false
	_crosshair.visible = true
	_fx.set_intensity(0.34, 0.22)
	current_screen = "playing"
	_hud_mode.text = "%s  /  %s" % [String(mode_data.get("code", "DRILL")), String(mode_data.get("zh", ""))]
	_hud_pb.text = "PB  %s" % AimModes.format_number(save_data.best_for(String(mode_data.get("id", ""))))
	_hud_combo.modulate = Color(1, 1, 1, 0)
	_hud_combo_fill.size.x = 0.0
	_hud_track.visible = String(mode_data.get("spawn", "")) == "track"
	_hud_fps.visible = bool(settings.get("show_fps", false))


func show_countdown(mode_data: Dictionary) -> void:
	show_hud(mode_data)
	countdown_root.visible = true
	current_screen = "countdown"
	_countdown_mode.text = "%s  ·  %s" % [String(mode_data.get("code", "DRILL")), String(mode_data.get("zh", ""))]
	_countdown_hint.text = String(mode_data.get("tip", ""))
	set_countdown("3", "准备")


func set_countdown(value: String, sub: String = "") -> void:
	_countdown_number.text = value
	_countdown_sub.text = sub
	_countdown_number.pivot_offset = _countdown_number.size * 0.5
	_countdown_number.scale = Vector2(1.24, 1.24)
	_countdown_number.modulate = Color(1, 1, 1, 1)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_countdown_number, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_countdown_number, "modulate", Color("#ffb067"), 0.22)
	if value == "GO":
		_countdown_number.add_theme_color_override("font_color", AimModes.ORANGE)
	else:
		_countdown_number.add_theme_color_override("font_color", TEXT)


func show_pause(mode_data: Dictionary) -> void:
	_hide_toast()
	countdown_root.visible = false
	pause_root.visible = true
	results_root.visible = false
	settings_root.visible = false
	current_screen = "pause"
	_pause_mode.text = "%s  /  %s" % [String(mode_data.get("code", "DRILL")), String(mode_data.get("zh", ""))]
	_crosshair.visible = false
	_fx.set_intensity(0.45, 0.25)


func show_results(summary: Dictionary, mode_data: Dictionary) -> void:
	_hide_toast()
	_hide_modal()
	menu_root.visible = false
	hud_root.visible = false
	countdown_root.visible = false
	pause_root.visible = false
	settings_root.visible = false
	stats_root.visible = false
	results_root.visible = true
	current_screen = "results"
	_crosshair.visible = false
	_fx.set_intensity(0.56, 0.30)
	_result_mode.text = String(mode_data.get("code", "DRILL"))
	_result_zh.text = String(mode_data.get("zh", ""))
	var rank_idx := int(summary.get("rank", 0))
	var rank: Dictionary = AimModes.RANKS[clampi(rank_idx, 0, AimModes.RANKS.size() - 1)]
	_result_badge.set_rank(String(rank["name"]), String(rank["zh"]), rank["color"])
	_result_rank.text = "%s  /  %s" % [String(rank["name"]), String(rank["zh"])]
	_result_rank.add_theme_color_override("font_color", rank["color"])
	var score := int(summary.get("score", 0))
	_result_previous.text = "个人最佳  %s     本次提升  %s" % [
		AimModes.format_number(int(summary.get("best", 0))),
		("+" + AimModes.format_number(maxi(score - int(summary.get("previous_best", 0)), 0))) if bool(summary.get("new_best", false)) else "—",
	]
	_result_new_best.visible = bool(summary.get("new_best", false))
	_result_accuracy.text = "%.1f%%" % float(summary.get("accuracy", 0.0))
	_result_reaction.text = AimModes.format_time(float(summary.get("avg_reaction", 0.0)))
	_result_streak.text = str(int(summary.get("best_streak", 0)))
	_result_hits.text = str(int(summary.get("hits", 0)))
	_result_shots.text = str(int(summary.get("shots", 0)))
	_result_duration.text = AimModes.format_clock(float(summary.get("duration", 0.0)))
	_result_sparkline.set_values(summary.get("history", []), mode_data.get("color", AimModes.ORANGE))
	_update_rank_progress(score, String(mode_data.get("id", "gridshot")))
	_animate_result_score(score)
	var buttons := results_root.find_children("*", "Button", true, false)
	if buttons.size() > 0:
		(buttons[0] as Button).call_deferred("grab_focus")


func show_settings(origin: String = "menu") -> void:
	_hide_toast()
	_settings_origin = origin
	settings_root.visible = true
	if origin == "pause":
		pause_root.visible = false
	current_screen = "settings"
	refresh_settings(settings)
	_fx.set_intensity(0.50, 0.30)


func refresh_settings(values: Dictionary) -> void:
	settings = values.duplicate(true)
	_syncing_settings = true
	for key: String in _setting_rows.keys():
		var row: Dictionary = _setting_rows[key]
		var slider: HSlider = row["slider"]
		slider.value = float(settings.get(key, slider.value))
		_update_setting_value_label(key)
	for key: String in _setting_checks.keys():
		var check: CheckButton = _setting_checks[key]
		check.button_pressed = bool(settings.get(key, false))
	_refresh_swatch_styles()
	_refresh_sensitivity_mode_styles()
	_refresh_room_theme_styles()
	_settings_crosshair.configure(settings)
	_syncing_settings = false


func refresh_from_save() -> void:
	settings = save_data.settings.duplicate(true)
	_crosshair.configure(settings)
	_settings_crosshair.configure(settings)
	if current_screen == "menu":
		_refresh_menu()


func select_mode(mode_id: String, emit: bool = true) -> void:
	if not _mode_cards.has(mode_id):
		return
	selected_mode = mode_id
	for id: String in _mode_cards.keys():
		(_mode_cards[id] as AimModeCard).set_selected(id == selected_mode)
	_update_hero()
	if emit:
		mode_selected.emit(mode_id)


func update_hud(data: Dictionary) -> void:
	var remaining := float(data.get("time", 0.0))
	_hud_time.text = AimModes.format_clock(remaining)
	_hud_time.add_theme_color_override("font_color", Color("#ff7a66") if remaining <= 10.0 else TEXT)
	_hud_score.text = AimModes.format_number(int(data.get("score", 0)))
	_hud_accuracy.text = "%.1f%%" % float(data.get("accuracy", 0.0))
	_hud_hits.text = "%d / %d" % [int(data.get("hits", 0)), int(data.get("shots", 0))]
	var combo := int(data.get("combo", 0))
	var mult := float(data.get("multiplier", 1.0))
	if combo >= 2:
		_hud_combo.modulate = Color(1, 1, 1, 1)
		_hud_combo.text = "连击  %02d     倍率  ×%.2f" % [combo, mult]
		_hud_combo_fill.size.x = clampf((mult - 1.0) / 1.0, 0.0, 1.0) * 244.0
	else:
		_hud_combo.modulate = Color(1, 1, 1, 0.0)
		_hud_combo_fill.size.x = 0.0
	if _hud_track.visible:
		var track_pct := float(data.get("tracking", 0.0))
		_hud_track_label.text = "目标锁定  %d%%" % int(track_pct * 100.0)
		_hud_track_fill.size.x = clampf(track_pct, 0.0, 1.0) * 312.0
	_hud_pb.text = "PB  %s" % AimModes.format_number(int(data.get("best", 0)))
	if bool(settings.get("show_fps", false)):
		_hud_fps.visible = true
		_hud_fps.text = "%d FPS" % int(data.get("fps", 0))


func set_crosshair_spread(pixels: float) -> void:
	_crosshair.set_spread(pixels)


func set_crosshair_ads(value: bool) -> void:
	_crosshair.set_ads(value)


func hit_feedback(critical: bool = false, tint: Color = Color("#ff6a1a")) -> void:
	_crosshair.trigger_hit(critical)
	_impact_fx.trigger(tint, critical)


func pop_score(text: String, detail: String, screen_position: Vector2, tint: Color, emphasis: bool = false) -> void:
	var holder := VBoxContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var burst_offset := Vector2(randf_range(-16.0, 16.0), -float(_popup_layer.get_child_count() % 4) * 15.0)
	holder.position = screen_position + Vector2(-80, -66) + burst_offset
	holder.size = Vector2(160, 48)
	holder.pivot_offset = holder.size * 0.5
	holder.scale = Vector2(0.82, 0.82)
	if emphasis:
		holder.scale = Vector2(0.70, 0.70)
	holder.add_theme_constant_override("separation", 0)
	var hot := Color("#ffd36a") if emphasis else tint
	var main := _label(text, 24 if emphasis else 21, hot, _font_mono)
	main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.add_theme_constant_override("outline_size", 5 if emphasis else 4)
	main.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.78))
	holder.add_child(main)
	if not detail.is_empty():
		var small := _label(detail, 11 if emphasis else 10, Color(hot.r, hot.g, hot.b, 0.90), _font_mono)
		small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		holder.add_child(small)
	_popup_layer.add_child(holder)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(holder, "scale", Vector2.ONE, 0.20).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(holder, "position", holder.position - Vector2(0, 38), 0.62).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(holder, "modulate", Color(1, 1, 1, 0), 0.62).set_delay(0.12)
	tween.chain().tween_callback(holder.queue_free)


func toast(text: String, tint: Color = Color("#e9f0f7")) -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_label.text = text
	_toast_label.add_theme_color_override("font_color", tint)
	_toast_panel.visible = true
	_toast_panel.modulate = Color(1, 1, 1, 0)
	_toast_panel.position = Vector2(490, 140)
	_toast_panel.size = Vector2(300, 38)
	_toast_tween = create_tween()
	_toast_tween.set_parallel(true)
	_toast_tween.tween_property(_toast_panel, "modulate", Color(1, 1, 1, 1), 0.18)
	_toast_tween.tween_property(_toast_panel, "position", Vector2(490, 150), 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_toast_tween.chain().tween_interval(2.0)
	_toast_tween.chain().tween_property(_toast_panel, "modulate", Color(1, 1, 1, 0), 0.28)


func _hide_toast() -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	if _toast_panel != null:
		_toast_panel.visible = false


func is_modal_open() -> bool:
	return current_screen in ["pause", "results", "settings", "stats"]


func close_current_modal() -> bool:
	if current_screen == "settings":
		_close_settings()
		return true
	if current_screen == "stats":
		_close_stats()
		return true
	return false


# ---------------------------------------------------------------------------
# Theme and generic builders
# ---------------------------------------------------------------------------

func _build_fonts() -> void:
	_font_ui = SystemFont.new()
	_font_ui.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Segoe UI", "Arial"])
	_font_ui.font_weight = 400
	_font_display = SystemFont.new()
	_font_display.font_names = PackedStringArray(["Bahnschrift", "Bahnschrift SemiBold", "Segoe UI", "Microsoft YaHei UI"])
	_font_display.font_weight = 500
	_font_heavy = SystemFont.new()
	_font_heavy.font_names = PackedStringArray(["Bahnschrift SemiBold", "Bahnschrift", "Microsoft YaHei UI"])
	_font_heavy.font_weight = 700
	_font_mono = SystemFont.new()
	_font_mono.font_names = PackedStringArray(["Cascadia Mono", "Consolas", "Microsoft YaHei UI"])
	_font_mono.font_weight = 500


func _build_theme() -> void:
	var theme_res := Theme.new()
	theme_res.default_font = _font_ui
	theme_res.default_font_size = 15
	theme_res.set_color("font_color", "Label", TEXT)
	theme_res.set_color("font_color", "Button", TEXT)
	theme_res.set_font_size("font_size", "Button", 15)
	theme = theme_res


func _build_fx() -> void:
	_fx = AimScreenFX.new()
	_fx.name = "ScreenFX"
	add_child(_fx)
	_fx.set_intensity(0.6, 0.4)
	_impact_fx = AimImpactFX.new()
	_impact_fx.name = "ImpactFX"
	add_child(_impact_fx)


func _label(text: String, size: int, color: Color = TEXT, font: Font = null) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if font != null:
		label.add_theme_font_override("font", font)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _panel(parent: Control, position: Vector2, panel_size: Vector2, bg: Color = PANEL_BG, border: Color = BORDER) -> Panel:
	var panel := Panel.new()
	panel.position = position
	panel.size = panel_size
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel


func _vbox(parent: Control, position: Vector2, box_size: Vector2, separation: int = 8) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.position = position
	box.size = box_size
	box.add_theme_constant_override("separation", separation)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	return box


func _hbox(parent: Control, position: Vector2, box_size: Vector2, separation: int = 8) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.position = position
	box.size = box_size
	box.add_theme_constant_override("separation", separation)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	return box


func _button(text: String, button_size: Vector2, primary: bool = false, font_size: int = 15) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = button_size
	button.size = button_size
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_font_override("font", _font_ui)
	var normal := StyleBoxFlat.new()
	var hover := StyleBoxFlat.new()
	var pressed := StyleBoxFlat.new()
	var focus := StyleBoxFlat.new()
	if primary:
		normal.bg_color = AimModes.ORANGE
		hover.bg_color = Color("#ff8747")
		pressed.bg_color = Color("#d9500a")
		normal.border_color = Color("#ff9a5f")
		hover.border_color = Color("#ffc29c")
		pressed.border_color = Color("#ff7a33")
		focus.bg_color = Color(0, 0, 0, 0)
		focus.border_color = Color("#ffd2b5")
		button.add_theme_color_override("font_color", Color("#120b07"))
		button.add_theme_color_override("font_hover_color", Color("#0a0604"))
		button.add_theme_color_override("font_pressed_color", Color("#0a0604"))
		button.add_theme_color_override("font_focus_color", Color("#120b07"))
	else:
		normal.bg_color = Color(0.035, 0.060, 0.078, 0.92)
		hover.bg_color = Color(0.065, 0.105, 0.130, 0.98)
		pressed.bg_color = Color(0.020, 0.035, 0.045, 1.0)
		normal.border_color = BORDER
		hover.border_color = Color("#3e5a6b")
		pressed.border_color = AimModes.ORANGE
		focus.bg_color = Color(0, 0, 0, 0)
		focus.border_color = Color(AimModes.ORANGE.r, AimModes.ORANGE.g, AimModes.ORANGE.b, 0.75)
		button.add_theme_color_override("font_color", Color("#c6d3df"))
		button.add_theme_color_override("font_hover_color", TEXT)
		button.add_theme_color_override("font_pressed_color", AimModes.ORANGE)
		button.add_theme_color_override("font_focus_color", TEXT)
	for style in [normal, hover, pressed, focus]:
		style.border_width_left = 1
		style.border_width_top = 1
		style.border_width_right = 1
		style.border_width_bottom = 1
		style.content_margin_left = 14
		style.content_margin_right = 14
		style.content_margin_top = 8
		style.content_margin_bottom = 8
	normal.corner_radius_top_left = 2
	normal.corner_radius_top_right = 8
	normal.corner_radius_bottom_left = 2
	normal.corner_radius_bottom_right = 2
	hover.corner_radius_top_left = 2
	hover.corner_radius_top_right = 8
	hover.corner_radius_bottom_left = 2
	hover.corner_radius_bottom_right = 2
	pressed.corner_radius_top_left = 2
	pressed.corner_radius_top_right = 8
	pressed.corner_radius_bottom_left = 2
	pressed.corner_radius_bottom_right = 2
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	_bind_button_sfx(button)
	return button


func _bind_button_sfx(button: Button) -> void:
	button.mouse_entered.connect(_on_button_hover)
	button.pressed.connect(_on_button_click)


func _on_button_hover() -> void:
	if is_instance_valid(sfx):
		sfx.play("hover", randf_range(0.96, 1.04), -19.0)


func _on_button_click() -> void:
	if is_instance_valid(sfx):
		sfx.play("ui", 1.0, -9.0)


func _emit_start_requested() -> void:
	start_requested.emit()


func _emit_quit_requested() -> void:
	quit_requested.emit()


func _emit_resume_requested() -> void:
	resume_requested.emit()


func _emit_restart_requested() -> void:
	restart_requested.emit()


func _emit_abandon_requested() -> void:
	abandon_requested.emit()


func _emit_reset_settings_requested() -> void:
	reset_settings_requested.emit()


func _open_menu_settings() -> void:
	show_settings("menu")


func _open_pause_settings() -> void:
	show_settings("pause")


func _select_mode_from_card(mode_id: String) -> void:
	select_mode(mode_id)


func _progress(parent: Control, position: Vector2, bar_size: Vector2, color: Color = AimModes.ORANGE) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = position
	bar.size = bar_size
	bar.custom_minimum_size = bar_size
	bar.show_percentage = false
	bar.max_value = 100.0
	bar.value = 0.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.066)
	bg.border_color = Color(1, 1, 1, 0.05)
	bg.border_width_bottom = 1
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	return bar


func _divider(parent: Control, position: Vector2, width: float) -> void:
	var line := ColorRect.new()
	line.position = position
	line.size = Vector2(width, 1)
	line.color = Color(1, 1, 1, 0.075)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)


func _full_control() -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return root


func _dim(parent: Control, alpha: float = 0.72) -> ColorRect:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.004, 0.008, 0.013, alpha)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(dim)
	return dim


# ---------------------------------------------------------------------------
# Main menu
# ---------------------------------------------------------------------------

func _build_menu() -> void:
	menu_root = _full_control()
	menu_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(menu_root)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.005, 0.010, 0.016, 0.53)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(bg)
	_menu_dim = bg

	# Keep the brand and footer legible when the training hall is in daylight.
	var top_scrim := ColorRect.new()
	top_scrim.position = Vector2.ZERO
	top_scrim.size = Vector2(1280, 84)
	top_scrim.color = Color(0.003, 0.007, 0.012, 0.62)
	top_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(top_scrim)
	var bottom_scrim := ColorRect.new()
	bottom_scrim.position = Vector2(0, 678)
	bottom_scrim.size = Vector2(1280, 42)
	bottom_scrim.color = Color(0.003, 0.007, 0.012, 0.56)
	bottom_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(bottom_scrim)

	_build_topbar()
	_build_mode_rail()
	_build_hero()
	_build_profile_rail()

	var bottom := _label("AIMFORGE  /  BUILD 1.0  ·  GODOT 4.7  ·  训练数据保存在本地", 10, Color(0.52, 0.62, 0.70, 0.55), _font_mono)
	bottom.position = Vector2(48, 692)
	bottom.size = Vector2(700, 18)
	menu_root.add_child(bottom)


func _build_topbar() -> void:
	var mark := _panel(menu_root, Vector2(48, 20), Vector2(34, 34), Color(0.025, 0.045, 0.06, 0.9), AimModes.ORANGE)
	var plus := _label("+", 21, AimModes.ORANGE, _font_display)
	plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mark.add_child(plus)

	var brand := _label("AIM", 25, TEXT, _font_heavy)
	brand.position = Vector2(94, 18)
	brand.size = Vector2(52, 30)
	menu_root.add_child(brand)
	var brand_accent := _label("FORGE", 25, AimModes.ORANGE, _font_heavy)
	brand_accent.position = Vector2(146, 18)
	brand_accent.size = Vector2(130, 30)
	menu_root.add_child(brand_accent)
	var sub := _label("F P S   P E R F O R M A N C E   L A B", 9, FAINT, _font_mono)
	sub.position = Vector2(95, 47)
	sub.size = Vector2(300, 16)
	menu_root.add_child(sub)

	_profile_level = _label("LV. 01", 12, AimModes.ORANGE, _font_mono)
	_profile_level.position = Vector2(834, 25)
	_profile_level.size = Vector2(74, 18)
	_profile_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu_root.add_child(_profile_level)
	_profile_tag = _label("OPERATOR", 10, MUTED, _font_mono)
	_profile_tag.position = Vector2(834, 42)
	_profile_tag.size = Vector2(74, 16)
	_profile_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu_root.add_child(_profile_tag)

	var stats_button := _button("数据", Vector2(78, 34), false, 13)
	stats_button.position = Vector2(930, 22)
	stats_button.pressed.connect(show_stats)
	menu_root.add_child(stats_button)
	var settings_button := _button("设置", Vector2(78, 34), false, 13)
	settings_button.position = Vector2(1016, 22)
	settings_button.pressed.connect(_open_menu_settings)
	menu_root.add_child(settings_button)
	var quit_button := _button("退出", Vector2(78, 34), false, 13)
	quit_button.position = Vector2(1102, 22)
	quit_button.add_theme_color_override("font_color", Color("#aebcc9"))
	quit_button.pressed.connect(_emit_quit_requested)
	menu_root.add_child(quit_button)
	_divider(menu_root, Vector2(48, 76), 1184)


func _build_mode_rail() -> void:
	var panel := _panel(menu_root, Vector2(48, 100), Vector2(320, 576))
	var accent := ColorRect.new()
	accent.position = Vector2(0, 0)
	accent.size = Vector2(3, 576)
	accent.color = AimModes.ORANGE
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(accent)
	var title := _label("训练项目", 18, TEXT, _font_ui)
	title.position = Vector2(18, 14)
	title.size = Vector2(180, 24)
	panel.add_child(title)
	var subtitle := _label("DRILL SELECT", 9, FAINT, _font_mono)
	subtitle.position = Vector2(18, 38)
	subtitle.size = Vector2(180, 14)
	panel.add_child(subtitle)
	_divider(panel, Vector2(18, 59), 284)

	var list := VBoxContainer.new()
	list.position = Vector2(16, 68)
	list.size = Vector2(288, 424)
	list.add_theme_constant_override("separation", 7)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(list)
	for i in AimModes.MODES.size():
		var data: Dictionary = AimModes.MODES[i]
		var card := AimModeCard.new()
		card.setup(i, data)
		card.set_selected(String(data["id"]) == selected_mode)
		card.pressed.connect(_select_mode_from_card.bind(String(data["id"])))
		list.add_child(card)
		_mode_cards[String(data["id"])] = card

	var keys := _label("1—6  切换项目       ENTER  开始", 10, Color(0.52, 0.62, 0.70, 0.72), _font_mono)
	keys.position = Vector2(18, 512)
	keys.size = Vector2(286, 18)
	panel.add_child(keys)
	var keys2 := _label("鼠标瞄准  ·  左键射击  ·  ESC 暂停", 10, FAINT, _font_ui)
	keys2.position = Vector2(18, 532)
	keys2.size = Vector2(286, 18)
	panel.add_child(keys2)


func _build_hero() -> void:
	var panel := _panel(menu_root, Vector2(390, 100), Vector2(504, 576))
	_hero_accent = ColorRect.new()
	_hero_accent.position = Vector2.ZERO
	_hero_accent.size = Vector2(504, 2)
	_hero_accent.color = AimModes.ORANGE
	_hero_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_hero_accent)

	var kicker := _label("DRILL BRIEF  /  训练简报", 10, FAINT, _font_mono)
	kicker.position = Vector2(26, 22)
	kicker.size = Vector2(300, 16)
	panel.add_child(kicker)
	_hero_code = _label("GRIDSHOT", 47, TEXT, _font_display)
	_hero_code.position = Vector2(24, 42)
	_hero_code.size = Vector2(330, 58)
	panel.add_child(_hero_code)
	_hero_zh = _label("网格速射", 27, TEXT, _font_ui)
	_hero_zh.position = Vector2(26, 104)
	_hero_zh.size = Vector2(300, 38)
	panel.add_child(_hero_zh)
	_hero_tag = _label("点击 / 切换", 10, MUTED, _font_mono)
	_hero_tag.position = Vector2(27, 146)
	_hero_tag.size = Vector2(300, 18)
	panel.add_child(_hero_tag)

	_hero_emblem = AimTargetEmblem.new()
	_hero_emblem.position = Vector2(356, 34)
	_hero_emblem.size = Vector2(118, 118)
	panel.add_child(_hero_emblem)

	_divider(panel, Vector2(26, 178), 452)
	_hero_desc = _label("", 14, Color("#aab9c7"), _font_ui)
	_hero_desc.position = Vector2(26, 192)
	_hero_desc.size = Vector2(452, 54)
	_hero_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hero_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	panel.add_child(_hero_desc)

	_chips_row = _hbox(panel, Vector2(26, 258), Vector2(452, 48), 8)

	_hero_difficulty = _label("难度  困难", 12, MUTED, _font_ui)
	_hero_difficulty.position = Vector2(26, 324)
	_hero_difficulty.size = Vector2(180, 18)
	panel.add_child(_hero_difficulty)
	_hero_duration = _label("60 秒", 12, MUTED, _font_mono)
	_hero_duration.position = Vector2(350, 324)
	_hero_duration.size = Vector2(128, 18)
	_hero_duration.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel.add_child(_hero_duration)

	var tip_head := _label("训练提示  /  COACH", 9, FAINT, _font_mono)
	tip_head.position = Vector2(26, 356)
	tip_head.size = Vector2(240, 15)
	panel.add_child(tip_head)
	_hero_tip = _label("", 13, Color("#8fa3b4"), _font_ui)
	_hero_tip.position = Vector2(26, 374)
	_hero_tip.size = Vector2(420, 48)
	_hero_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_hero_tip)

	_hero_start = _button("开始训练", Vector2(300, 58), true, 20)
	_hero_start.position = Vector2(26, 456)
	_hero_start.pressed.connect(_emit_start_requested)
	panel.add_child(_hero_start)
	_menu_start_hint = _label("ENTER  /  点击开始", 10, Color(0.55, 0.65, 0.74, 0.8), _font_mono)
	_menu_start_hint.position = Vector2(342, 478)
	_menu_start_hint.size = Vector2(138, 18)
	_menu_start_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel.add_child(_menu_start_hint)
	var hint2 := _label("60 秒后生成训练报告", 10, FAINT, _font_ui)
	hint2.position = Vector2(26, 522)
	hint2.size = Vector2(300, 16)
	panel.add_child(hint2)


func _build_profile_rail() -> void:
	var panel := _panel(menu_root, Vector2(914, 100), Vector2(318, 576))
	var title := _label("训练档案", 18, TEXT, _font_ui)
	title.position = Vector2(18, 14)
	title.size = Vector2(180, 24)
	panel.add_child(title)
	var subtitle := _label("OPERATOR PROFILE", 9, FAINT, _font_mono)
	subtitle.position = Vector2(18, 38)
	subtitle.size = Vector2(200, 14)
	panel.add_child(subtitle)
	_divider(panel, Vector2(18, 59), 282)

	var lv := _label("等级进度", 10, MUTED, _font_ui)
	lv.position = Vector2(18, 72)
	lv.size = Vector2(120, 16)
	panel.add_child(lv)
	_profile_bar = _progress(panel, Vector2(18, 94), Vector2(282, 5), AimModes.ORANGE)

	_divider(panel, Vector2(18, 116), 282)
	var pb_head := _label("PERSONAL BEST  /  个人最佳", 9, FAINT, _font_mono)
	pb_head.position = Vector2(18, 130)
	pb_head.size = Vector2(260, 15)
	panel.add_child(pb_head)
	_best_badge = AimRankBadge.new()
	_best_badge.position = Vector2(196, 150)
	_best_badge.size = Vector2(84, 82)
	_best_badge.set_rank("ROOKIE", "新兵", AimModes.DIM, true)
	panel.add_child(_best_badge)
	_best_score = _label("0", 38, TEXT, _font_mono)
	_best_score.position = Vector2(18, 150)
	_best_score.size = Vector2(180, 46)
	panel.add_child(_best_score)
	_best_rank = _label("尚无记录", 10, FAINT, _font_ui)
	_best_rank.position = Vector2(18, 198)
	_best_rank.size = Vector2(170, 18)
	panel.add_child(_best_rank)
	var best_hint := _label("完成一次训练以建立基线", 9, Color(0.45, 0.55, 0.64, 0.7), _font_ui)
	best_hint.position = Vector2(18, 218)
	best_hint.size = Vector2(230, 16)
	panel.add_child(best_hint)

	_divider(panel, Vector2(18, 246), 282)
	var hist_head := _label("最近成绩  /  RECENT", 9, FAINT, _font_mono)
	hist_head.position = Vector2(18, 260)
	hist_head.size = Vector2(260, 15)
	panel.add_child(hist_head)
	_recent_sparkline = AimSparkline.new()
	_recent_sparkline.position = Vector2(18, 282)
	_recent_sparkline.size = Vector2(282, 74)
	_recent_sparkline.custom_minimum_size = Vector2(282, 74)
	panel.add_child(_recent_sparkline)
	_recent_line = _label("—", 10, MUTED, _font_mono)
	_recent_line.position = Vector2(18, 362)
	_recent_line.size = Vector2(282, 18)
	panel.add_child(_recent_line)

	_divider(panel, Vector2(18, 392), 282)
	var tip_head := _label("今日建议  /  DAILY NOTE", 9, FAINT, _font_mono)
	tip_head.position = Vector2(18, 406)
	tip_head.size = Vector2(260, 15)
	panel.add_child(tip_head)
	var tip := _label("稳定比爆发更重要。先让命中率达到 85%，再追求速度。", 12, Color("#91a3b2"), _font_ui)
	tip.position = Vector2(18, 428)
	tip.size = Vector2(270, 72)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(tip)
	var quote := _label("“精度是习惯，不是运气。”", 11, Color(0.83, 0.85, 0.86, 0.52), _font_ui)
	quote.position = Vector2(18, 524)
	quote.size = Vector2(270, 20)
	panel.add_child(quote)


func _refresh_menu() -> void:
	if save_data == null:
		return
	settings = save_data.settings.duplicate(true)
	_profile_level.text = "LV. %02d" % save_data.level()
	_profile_tag.text = String(save_data.profile.get("tag", "OPERATOR"))
	_profile_bar.value = save_data.level_progress() * 100.0
	_update_hero()
	_update_profile_rail()
	_crosshair.configure(settings)
	_settings_crosshair.configure(settings)


func _update_hero() -> void:
	var mode := AimModes.mode(selected_mode)
	var tint: Color = mode.get("color", AimModes.ORANGE)
	_hero_code.text = String(mode.get("code", "DRILL"))
	_hero_code.add_theme_color_override("font_color", tint.lerp(TEXT, 0.18))
	_hero_zh.text = String(mode.get("zh", "训练"))
	_hero_tag.text = "%s  /  %s" % [String(mode.get("tag", "")), String(mode.get("difficulty", "标准"))]
	_hero_desc.text = String(mode.get("desc", ""))
	_hero_desc.add_theme_color_override("font_color", Color("#b2c0cc"))
	_hero_tip.text = String(mode.get("tip", ""))
	_hero_difficulty.text = "难度  %s" % String(mode.get("difficulty", "标准"))
	_hero_duration.text = "%d 秒  ·  %s" % [int(mode.get("duration", 60)), String(mode.get("tag", ""))]
	_hero_accent.color = tint
	_hero_emblem.set_tint(tint)
	_menu_start_hint.text = "ENTER  /  开始 %s" % String(mode.get("code", ""))
	for child in _chips_row.get_children():
		child.queue_free()
	var chips: Array = mode.get("stats", [])
	for i in chips.size():
		var chip := _panel(_chips_row, Vector2(i * 148, 0), Vector2(142, 48), Color(0.02, 0.04, 0.055, 0.74), Color(tint.r, tint.g, tint.b, 0.22))
		chip.custom_minimum_size = Vector2(142, 48)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var value := _label(String(chips[i]), 11, Color(0.75, 0.83, 0.89, 0.92), _font_ui)
		value.position = Vector2(10, 8)
		value.size = Vector2(122, 30)
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		chip.add_child(value)
		var corner := ColorRect.new()
		corner.position = Vector2(0, 46)
		corner.size = Vector2(142, 2)
		corner.color = Color(tint.r, tint.g, tint.b, 0.45)
		corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(corner)


func _update_profile_rail() -> void:
	var best := save_data.best_for(selected_mode)
	var mode := AimModes.mode(selected_mode)
	var rank_idx := AimModes.rank_index(best, selected_mode)
	var rank: Dictionary = AimModes.RANKS[rank_idx]
	var tint: Color = mode.get("color", AimModes.ORANGE)
	_best_score.text = AimModes.format_number(best)
	_best_score.add_theme_color_override("font_color", TEXT if best > 0 else Color(0.45, 0.53, 0.60, 0.8))
	_best_badge.set_rank(String(rank["name"]), String(rank["zh"]), rank["color"], true)
	_best_rank.text = "段位  %s  /  %s" % [String(rank["name"]), String(rank["zh"])] if best > 0 else "尚无记录"
	_best_rank.add_theme_color_override("font_color", rank["color"] if best > 0 else FAINT)
	var history: Array = save_data.history_for(selected_mode)
	_recent_sparkline.set_values(history, tint)
	if history.is_empty():
		_recent_line.text = "完成训练后这里会出现成绩曲线"
		_recent_line.add_theme_color_override("font_color", FAINT)
	else:
		var tail: Array = history.slice(maxi(history.size() - 3, 0), history.size())
		var parts: Array[String] = []
		for value in tail:
			parts.append(AimModes.format_number(int(value)))
		_recent_line.text = "  ·  ".join(parts)
		_recent_line.add_theme_color_override("font_color", Color(tint.r, tint.g, tint.b, 0.8))


func _start_menu_focus() -> void:
	if _hero_start != null and is_instance_valid(_hero_start):
		_hero_start.grab_focus()


# ---------------------------------------------------------------------------
# HUD and countdown
# ---------------------------------------------------------------------------

func _build_hud() -> void:
	hud_root = _full_control()
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_root)

	# A dim lower strip keeps controls and PB readable in the light room.
	var foot_scrim := ColorRect.new()
	foot_scrim.position = Vector2(0, 650)
	foot_scrim.size = Vector2(1280, 70)
	foot_scrim.color = Color(0.003, 0.007, 0.012, 0.44)
	foot_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(foot_scrim)

	var left := _panel(hud_root, Vector2(48, 26), Vector2(250, 84), Color(0.018, 0.032, 0.044, 0.92), Color(1, 1, 1, 0.07))
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var time_head := _label("TIME  /  剩余", 9, FAINT, _font_mono)
	time_head.position = Vector2(14, 10)
	left.add_child(time_head)
	_hud_time = _label("01:00", 31, TEXT, _font_mono)
	_hud_time.position = Vector2(12, 28)
	_hud_time.size = Vector2(180, 38)
	left.add_child(_hud_time)
	_hud_mode = _label("GRIDSHOT  /  网格速射", 9, Color(0.62, 0.72, 0.80, 0.8), _font_mono)
	_hud_mode.position = Vector2(14, 68)
	_hud_mode.size = Vector2(220, 14)
	left.add_child(_hud_mode)

	var center := _panel(hud_root, Vector2(478, 18), Vector2(324, 104), Color(0.018, 0.032, 0.044, 0.88), Color(1, 1, 1, 0.06))
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var score_head := _label("SCORE  /  得分", 9, FAINT, _font_mono)
	score_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_head.position = Vector2(0, 10)
	score_head.size = Vector2(324, 15)
	center.add_child(score_head)
	_hud_score = _label("0", 45, TEXT, _font_mono)
	_hud_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_score.position = Vector2(0, 25)
	_hud_score.size = Vector2(324, 60)
	center.add_child(_hud_score)
	_hud_combo = _label("连击  ×1.0", 10, AimModes.ORANGE, _font_mono)
	_hud_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_combo.position = Vector2(0, 125)
	_hud_combo.size = Vector2(324, 18)
	hud_root.add_child(_hud_combo)
	var combo_bg := ColorRect.new()
	combo_bg.position = Vector2(528, 145)
	combo_bg.size = Vector2(244, 2)
	combo_bg.color = Color(1, 1, 1, 0.08)
	combo_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(combo_bg)
	_hud_combo_fill = ColorRect.new()
	_hud_combo_fill.position = Vector2(528, 145)
	_hud_combo_fill.size = Vector2(0, 2)
	_hud_combo_fill.color = AimModes.ORANGE
	_hud_combo_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_hud_combo_fill)

	var right := _panel(hud_root, Vector2(962, 26), Vector2(270, 84), Color(0.018, 0.032, 0.044, 0.92), Color(1, 1, 1, 0.07))
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var acc_head := _label("ACCURACY  /  命中率", 9, FAINT, _font_mono)
	acc_head.position = Vector2(14, 10)
	right.add_child(acc_head)
	_hud_accuracy = _label("100.0%", 29, AimModes.CYAN, _font_mono)
	_hud_accuracy.position = Vector2(12, 28)
	_hud_accuracy.size = Vector2(170, 36)
	right.add_child(_hud_accuracy)
	_hud_hits = _label("0 / 0", 10, MUTED, _font_mono)
	_hud_hits.position = Vector2(14, 67)
	_hud_hits.size = Vector2(170, 14)
	right.add_child(_hud_hits)

	_hud_pb = _label("PB  0", 10, Color(0.62, 0.72, 0.80, 0.8), _font_mono)
	_hud_pb.position = Vector2(1050, 675)
	_hud_pb.size = Vector2(182, 16)
	_hud_pb.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud_root.add_child(_hud_pb)
	var controls := _label("左键 射击    ·    右键 开镜    ·    R 重开    ·    ESC 暂停", 10, Color(0.58, 0.68, 0.76, 0.78), _font_ui)
	controls.position = Vector2(48, 668)
	controls.size = Vector2(470, 18)
	hud_root.add_child(controls)
	var logo_small := _label("AIMFORGE", 10, Color(0.58, 0.68, 0.76, 0.58), _font_heavy)
	logo_small.position = Vector2(48, 694)
	logo_small.size = Vector2(150, 16)
	hud_root.add_child(logo_small)
	_hud_fps = _label("240 FPS", 10, Color(0.45, 0.55, 0.62, 0.70), _font_mono)
	_hud_fps.position = Vector2(1140, 684)
	_hud_fps.size = Vector2(92, 16)
	_hud_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud_root.add_child(_hud_fps)

	_hud_track = Control.new()
	_hud_track.position = Vector2(460, 660)
	_hud_track.size = Vector2(360, 40)
	_hud_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_hud_track)
	var track_bg := _panel(_hud_track, Vector2.ZERO, Vector2(360, 38), Color(0.018, 0.032, 0.044, 0.90), Color(1, 1, 1, 0.07))
	track_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_track_label = _label("目标锁定  0%", 10, AimModes.CYAN, _font_mono)
	_hud_track_label.position = Vector2(14, 9)
	_hud_track_label.size = Vector2(240, 16)
	track_bg.add_child(_hud_track_label)
	var track_line_bg := ColorRect.new()
	track_line_bg.position = Vector2(14, 28)
	track_line_bg.size = Vector2(312, 2)
	track_line_bg.color = Color(1, 1, 1, 0.10)
	track_line_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track_bg.add_child(track_line_bg)
	_hud_track_fill = ColorRect.new()
	_hud_track_fill.position = Vector2(14, 28)
	_hud_track_fill.size = Vector2(0, 2)
	_hud_track_fill.color = AimModes.CYAN
	_hud_track_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track_bg.add_child(_hud_track_fill)

	_crosshair = AimCrosshair.new()
	_crosshair.name = "Crosshair"
	add_child(_crosshair)

	_popup_layer = _full_control()
	add_child(_popup_layer)


func _build_countdown() -> void:
	countdown_root = _full_control()
	countdown_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(countdown_root)
	var wash := ColorRect.new()
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wash.color = Color(0.003, 0.007, 0.012, 0.28)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	countdown_root.add_child(wash)
	_countdown_mode = _label("GRIDSHOT  ·  网格速射", 16, AimModes.ORANGE, _font_mono)
	_countdown_mode.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_mode.position = Vector2(340, 212)
	_countdown_mode.size = Vector2(600, 28)
	countdown_root.add_child(_countdown_mode)
	_countdown_number = _label("3", 128, TEXT, _font_heavy)
	_countdown_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_countdown_number.position = Vector2(490, 246)
	_countdown_number.size = Vector2(300, 170)
	countdown_root.add_child(_countdown_number)
	_countdown_sub = _label("准备", 16, MUTED, _font_ui)
	_countdown_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_sub.position = Vector2(490, 414)
	_countdown_sub.size = Vector2(300, 26)
	countdown_root.add_child(_countdown_sub)
	_countdown_hint = _label("", 11, Color(0.55, 0.65, 0.72, 0.75), _font_ui)
	_countdown_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_hint.position = Vector2(340, 468)
	_countdown_hint.size = Vector2(600, 20)
	countdown_root.add_child(_countdown_hint)


# ---------------------------------------------------------------------------
# Pause
# ---------------------------------------------------------------------------

func _build_pause() -> void:
	pause_root = _full_control()
	pause_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(pause_root)
	_dim(pause_root, 0.74)
	var panel := _panel(pause_root, Vector2(420, 138), Vector2(440, 444))
	var accent := ColorRect.new()
	accent.size = Vector2(440, 2)
	accent.color = AimModes.ORANGE
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(accent)
	var kicker := _label("SESSION PAUSED", 9, FAINT, _font_mono)
	kicker.position = Vector2(26, 24)
	kicker.size = Vector2(200, 16)
	panel.add_child(kicker)
	var title := _label("训练暂停", 36, TEXT, _font_ui)
	title.position = Vector2(26, 44)
	title.size = Vector2(300, 46)
	panel.add_child(title)
	_pause_mode = _label("GRIDSHOT  /  网格速射", 11, AimModes.ORANGE, _font_mono)
	_pause_mode.position = Vector2(28, 98)
	_pause_mode.size = Vector2(360, 18)
	panel.add_child(_pause_mode)
	_divider(panel, Vector2(26, 132), 388)
	var resume := _button("继续训练", Vector2(388, 52), true, 17)
	resume.position = Vector2(26, 158)
	resume.pressed.connect(_emit_resume_requested)
	panel.add_child(resume)
	var restart := _button("重新开始", Vector2(388, 46), false, 14)
	restart.position = Vector2(26, 222)
	restart.pressed.connect(_emit_restart_requested)
	panel.add_child(restart)
	var settings_button := _button("设置", Vector2(388, 46), false, 14)
	settings_button.position = Vector2(26, 276)
	settings_button.pressed.connect(_open_pause_settings)
	panel.add_child(settings_button)
	var abandon := _button("返回大厅", Vector2(388, 46), false, 14)
	abandon.position = Vector2(26, 330)
	abandon.pressed.connect(_emit_abandon_requested)
	panel.add_child(abandon)
	var hint := _label("ESC 继续   ·   R 重开", 10, FAINT, _font_mono)
	hint.position = Vector2(26, 402)
	hint.size = Vector2(388, 16)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(hint)


# ---------------------------------------------------------------------------
# Results
# ---------------------------------------------------------------------------

func _build_results() -> void:
	results_root = _full_control()
	results_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(results_root)
	_dim(results_root, 0.78)
	var panel := _panel(results_root, Vector2(180, 76), Vector2(920, 568))
	var accent := ColorRect.new()
	accent.size = Vector2(920, 2)
	accent.color = AimModes.ORANGE
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(accent)
	var kicker := _label("SESSION COMPLETE  /  训练报告", 10, FAINT, _font_mono)
	kicker.position = Vector2(30, 24)
	kicker.size = Vector2(400, 16)
	panel.add_child(kicker)
	_result_mode = _label("GRIDSHOT", 32, TEXT, _font_display)
	_result_mode.position = Vector2(28, 44)
	_result_mode.size = Vector2(300, 40)
	panel.add_child(_result_mode)
	_result_zh = _label("网格速射", 14, AimModes.ORANGE, _font_ui)
	_result_zh.position = Vector2(30, 84)
	_result_zh.size = Vector2(200, 20)
	panel.add_child(_result_zh)
	_result_badge = AimRankBadge.new()
	_result_badge.position = Vector2(78, 130)
	_result_badge.size = Vector2(160, 150)
	_result_badge.set_rank("GOLD", "黄金", AimModes.ORANGE)
	panel.add_child(_result_badge)
	_result_rank = _label("GOLD  /  黄金", 15, AimModes.ORANGE, _font_mono)
	_result_rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_rank.position = Vector2(40, 292)
	_result_rank.size = Vector2(236, 22)
	panel.add_child(_result_rank)
	_result_new_best = _label("NEW PERSONAL BEST", 10, AimModes.ORANGE, _font_mono)
	_result_new_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_new_best.position = Vector2(40, 322)
	_result_new_best.size = Vector2(236, 16)
	panel.add_child(_result_new_best)
	var left_note := _label("训练结果已保存至本地档案", 9, FAINT, _font_ui)
	left_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left_note.position = Vector2(30, 500)
	left_note.size = Vector2(300, 16)
	panel.add_child(left_note)

	_divider(panel, Vector2(340, 26), 1)
	var vline := ColorRect.new()
	vline.position = Vector2(338, 26)
	vline.size = Vector2(1, 510)
	vline.color = Color(1, 1, 1, 0.075)
	vline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vline)

	var score_head := _label("FINAL SCORE  /  最终得分", 9, FAINT, _font_mono)
	score_head.position = Vector2(370, 32)
	score_head.size = Vector2(300, 16)
	panel.add_child(score_head)
	_result_score = _label("0", 64, TEXT, _font_mono)
	_result_score.position = Vector2(366, 46)
	_result_score.size = Vector2(440, 74)
	panel.add_child(_result_score)
	_result_previous = _label("个人最佳  0     本次提升  —", 10, MUTED, _font_ui)
	_result_previous.position = Vector2(370, 116)
	_result_previous.size = Vector2(480, 18)
	panel.add_child(_result_previous)
	_divider(panel, Vector2(370, 146), 500)

	var grid := GridContainer.new()
	grid.position = Vector2(370, 160)
	grid.size = Vector2(500, 116)
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 12)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(grid)
	_result_accuracy = _result_stat(grid, "命中率", "0.0%", AimModes.CYAN)
	_result_reaction = _result_stat(grid, "平均反应", "0.00s", TEXT)
	_result_streak = _result_stat(grid, "最佳连击", "0", AimModes.ORANGE)
	_result_hits = _result_stat(grid, "命中", "0", TEXT)
	_result_shots = _result_stat(grid, "开火", "0", MUTED)
	_result_duration = _result_stat(grid, "用时", "00:00", MUTED)

	var spark_head := _label("本次成绩在历史中的位置  /  HISTORY", 9, FAINT, _font_mono)
	spark_head.position = Vector2(370, 288)
	spark_head.size = Vector2(480, 15)
	panel.add_child(spark_head)
	_result_sparkline = AimSparkline.new()
	_result_sparkline.position = Vector2(366, 306)
	_result_sparkline.size = Vector2(504, 90)
	_result_sparkline.custom_minimum_size = Vector2(504, 90)
	panel.add_child(_result_sparkline)

	var progress_head := _label("RANK PROGRESS  /  段位进度", 9, FAINT, _font_mono)
	progress_head.position = Vector2(370, 408)
	progress_head.size = Vector2(300, 15)
	panel.add_child(progress_head)
	_result_progress_label = _label("", 10, Color("#9fb0be"), _font_mono)
	_result_progress_label.position = Vector2(370, 422)
	_result_progress_label.size = Vector2(500, 16)
	panel.add_child(_result_progress_label)
	_result_progress = _progress(panel, Vector2(370, 444), Vector2(500, 6), AimModes.ORANGE)

	var retry := _button("再来一次", Vector2(220, 50), true, 17)
	retry.position = Vector2(420, 488)
	retry.pressed.connect(_emit_restart_requested)
	panel.add_child(retry)
	var menu_button := _button("返回大厅", Vector2(180, 50), false, 14)
	menu_button.position = Vector2(656, 488)
	menu_button.pressed.connect(_emit_abandon_requested)
	panel.add_child(menu_button)
	var hint := _label("R 重开   ·   ESC 返回大厅", 9, FAINT, _font_mono)
	hint.position = Vector2(370, 548)
	hint.size = Vector2(500, 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel.add_child(hint)


func _result_stat(parent: GridContainer, title: String, initial: String, tint: Color) -> Label:
	var cell := VBoxContainer.new()
	cell.custom_minimum_size = Vector2(145, 48)
	cell.add_theme_constant_override("separation", 1)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head := _label(title, 9, FAINT, _font_ui)
	cell.add_child(head)
	var value := _label(initial, 21, tint, _font_mono)
	cell.add_child(value)
	parent.add_child(cell)
	return value


func _update_rank_progress(score: int, mode_id: String) -> void:
	var rank_idx := AimModes.rank_index(score, mode_id)
	var par := float(AimModes.mode(mode_id).get("par", 10000))
	var current_ratio := float(AimModes.RANKS[rank_idx]["ratio"])
	if rank_idx >= AimModes.RANKS.size() - 1:
		_result_progress.value = 100.0
		_result_progress_label.text = "已达到最高段位 — ASCENDANT"
		_result_progress_label.add_theme_color_override("font_color", AimModes.ORANGE)
		return
	var next_ratio := float(AimModes.RANKS[rank_idx + 1]["ratio"])
	var current_score := current_ratio * par
	var next_score := next_ratio * par
	var progress := clampf((float(score) - current_score) / maxf(next_score - current_score, 1.0), 0.0, 1.0)
	_result_progress.value = progress * 100.0
	_result_progress_label.text = "距离 %s 还需 %s 分" % [
		String(AimModes.RANKS[rank_idx + 1]["name"]),
		AimModes.format_number(maxi(int(ceil(next_score - float(score))), 0)),
	]


func _animate_result_score(score: int) -> void:
	if _results_score_tween != null and _results_score_tween.is_valid():
		_results_score_tween.kill()
	_result_score.text = "0"
	_results_score_tween = create_tween()
	_results_score_tween.tween_method(_set_result_score_display, 0.0, float(score), 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_result_score_display(value: float) -> void:
	_result_score.text = AimModes.format_number(int(value))


# ---------------------------------------------------------------------------
# Settings
# ---------------------------------------------------------------------------

func _build_settings() -> void:
	settings_root = _full_control()
	settings_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(settings_root)
	_dim(settings_root, 0.82)
	var panel := _panel(settings_root, Vector2(200, 78), Vector2(880, 564))
	var accent := ColorRect.new()
	accent.size = Vector2(880, 2)
	accent.color = AimModes.ORANGE
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(accent)
	var kicker := _label("SYSTEM CONFIG  /  系统设置", 10, FAINT, _font_mono)
	kicker.position = Vector2(28, 22)
	kicker.size = Vector2(340, 16)
	panel.add_child(kicker)
	var title := _label("设置", 30, TEXT, _font_ui)
	title.position = Vector2(26, 40)
	title.size = Vector2(200, 38)
	panel.add_child(title)
	var note := _label("调整即时生效，关闭后自动保存", 10, FAINT, _font_ui)
	note.position = Vector2(610, 54)
	note.size = Vector2(242, 18)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel.add_child(note)

	# Room lighting theme lives in the header so it is always one click away.
	var theme_head := _label("房间主题  /  ROOM", 9, FAINT, _font_mono)
	theme_head.position = Vector2(586, 22)
	theme_head.size = Vector2(122, 16)
	panel.add_child(theme_head)
	for i in 2:
		var theme_id := "dark" if i == 0 else "light"
		var theme_button := _button("暗色" if theme_id == "dark" else "亮色", Vector2(50, 24), false, 10)
		theme_button.position = Vector2(708 + i * 56, 15)
		theme_button.tooltip_text = "深色霓虹训练场" if theme_id == "dark" else "明亮日光训练场"
		theme_button.pressed.connect(_on_room_theme_pressed.bind(theme_id))
		panel.add_child(theme_button)
		_room_theme_buttons[theme_id] = theme_button
	_refresh_room_theme_styles()
	_divider(panel, Vector2(26, 91), 828)

	var left_x := 28.0
	var right_x := 466.0
	var top_y := 108.0
	var col_w := 376.0
	var left_head := _label("控制  /  CONTROL", 9, FAINT, _font_mono)
	left_head.position = Vector2(left_x, top_y)
	left_head.size = Vector2(col_w, 16)
	panel.add_child(left_head)
	var right_head := _label("准星与界面  /  RETICLE", 9, FAINT, _font_mono)
	right_head.position = Vector2(right_x, top_y)
	right_head.size = Vector2(col_w, 16)
	panel.add_child(right_head)

	_add_slider_row(panel, "sensitivity", "鼠标灵敏度", 0.10, 2.50, 0.01, left_x, 136, col_w, "%.2f")
	_add_slider_row(panel, "fov", "视野 FOV", 60.0, 110.0, 1.0, left_x, 198, col_w, "%0.0f°")
	_add_slider_row(panel, "target_scale", "目标尺寸", 0.65, 1.40, 0.05, left_x, 260, col_w, "%.2f×")
	_add_slider_row(panel, "volume", "音量", 0.0, 1.0, 0.01, left_x, 322, col_w, "%d%%")
	_add_check_row(panel, "invert_y", "反转垂直视角", left_x, 390, col_w)

	var curve_head := _label("鼠标加速度  /  ACCELERATION", 9, FAINT, _font_mono)
	curve_head.position = Vector2(left_x, 420)
	curve_head.size = Vector2(col_w, 16)
	panel.add_child(curve_head)
	for i in AimModes.SENSITIVITY_MODES.size():
		var curve: Dictionary = AimModes.SENSITIVITY_MODES[i]
		var curve_id := String(curve["id"])
		var curve_button := _button(String(curve["zh"]), Vector2(118, 30), false, 11)
		curve_button.position = Vector2(left_x + i * 126, 440)
		curve_button.tooltip_text = String(curve["hint"])
		curve_button.set_meta("mode_id", curve_id)
		curve_button.pressed.connect(_on_sensitivity_mode_pressed.bind(curve_id))
		panel.add_child(curve_button)
		_sensitivity_mode_buttons[curve_id] = curve_button
	_sensitivity_mode_hint = _label("", 10, FAINT, _font_ui)
	_sensitivity_mode_hint.position = Vector2(left_x, 477)
	_sensitivity_mode_hint.size = Vector2(col_w, 30)
	_sensitivity_mode_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_sensitivity_mode_hint)
	_refresh_sensitivity_mode_styles()

	_add_color_swatches(panel, right_x, 136, col_w)
	_add_slider_row(panel, "crosshair_size", "准星长度", 3.0, 14.0, 1.0, right_x, 198, col_w, "%0.0f px")
	_add_slider_row(panel, "crosshair_gap", "准星间隙", 0.0, 14.0, 1.0, right_x, 260, col_w, "%0.0f px")
	_add_slider_row(panel, "crosshair_thickness", "准星粗细", 1.0, 4.0, 1.0, right_x, 322, col_w, "%0.0f px")
	_add_check_row(panel, "crosshair_dot", "中心点", right_x, 382, 180)
	_add_check_row(panel, "show_fps", "显示 FPS", right_x + 186, 382, 180)

	_settings_preview_panel = _panel(panel, Vector2(right_x, 424), Vector2(376, 76), Color(0.012, 0.025, 0.035, 0.9), Color(1, 1, 1, 0.08))
	var preview_label := _label("LIVE PREVIEW", 8, FAINT, _font_mono)
	preview_label.position = Vector2(10, 7)
	preview_label.size = Vector2(150, 12)
	_settings_preview_panel.add_child(preview_label)
	_settings_crosshair = AimCrosshair.new()
	_settings_crosshair.auto_full_rect = false
	_settings_crosshair.position = Vector2(188, 4)
	_settings_crosshair.size = Vector2(180, 68)
	_settings_crosshair.custom_minimum_size = Vector2(180, 68)
	_settings_preview_panel.add_child(_settings_crosshair)
	var preview_text := _label("瞄准点 · 靶心", 9, Color(0.55, 0.65, 0.72, 0.55), _font_ui)
	preview_text.position = Vector2(10, 31)
	preview_text.size = Vector2(160, 16)
	_settings_preview_panel.add_child(preview_text)
	var preview_text2 := _label("调整会同步到训练场", 9, Color(0.45, 0.55, 0.62, 0.55), _font_ui)
	preview_text2.position = Vector2(10, 48)
	preview_text2.size = Vector2(160, 16)
	_settings_preview_panel.add_child(preview_text2)

	_divider(panel, Vector2(26, 510), 828)
	var reset := _button("恢复默认", Vector2(150, 40), false, 13)
	reset.position = Vector2(28, 524)
	reset.pressed.connect(_emit_reset_settings_requested)
	panel.add_child(reset)
	var done := _button("完成", Vector2(180, 40), true, 15)
	done.position = Vector2(674, 524)
	done.pressed.connect(_close_settings)
	panel.add_child(done)


func _add_slider_row(parent: Control, key: String, title: String, min_value: float, max_value: float, step: float, x: float, y: float, width: float, format: String) -> void:
	var head := _label(title, 11, Color("#b7c5d1"), _font_ui)
	head.position = Vector2(x, y)
	head.size = Vector2(220, 16)
	parent.add_child(head)
	var value := _label("", 10, AimModes.ORANGE, _font_mono)
	value.position = Vector2(x + width - 100, y)
	value.size = Vector2(100, 16)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	parent.add_child(value)
	var slider := HSlider.new()
	slider.position = Vector2(x, y + 21)
	slider.size = Vector2(width, 18)
	slider.custom_minimum_size = Vector2(width, 18)
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.value = float(settings.get(key, min_value))
	slider.focus_mode = Control.FOCUS_ALL
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.09)
	bg.content_margin_top = 6
	bg.content_margin_bottom = 6
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(AimModes.ORANGE.r, AimModes.ORANGE.g, AimModes.ORANGE.b, 0.82)
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = Color("#f4f7fb")
	grabber.corner_radius_top_left = 3
	grabber.corner_radius_top_right = 3
	grabber.corner_radius_bottom_left = 3
	grabber.corner_radius_bottom_right = 3
	grabber.content_margin_left = 4
	grabber.content_margin_right = 4
	slider.add_theme_stylebox_override("slider", bg)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	slider.add_theme_stylebox_override("grabber", grabber)
	slider.value_changed.connect(_on_setting_slider.bind(key, format))
	parent.add_child(slider)
	_setting_rows[key] = {"slider": slider, "value": value, "format": format}
	_update_setting_value_label(key)


func _update_setting_value_label(key: String) -> void:
	if not _setting_rows.has(key):
		return
	var row: Dictionary = _setting_rows[key]
	var value: float = (_setting_rows[key]["slider"] as HSlider).value
	var format: String = String(row["format"])
	var text := ""
	match key:
		"volume":
			text = "%d%%" % int(round(value * 100.0))
		_:
			text = format % value
	(row["value"] as Label).text = text


func _add_check_row(parent: Control, key: String, title: String, x: float, y: float, width: float) -> void:
	var check := CheckButton.new()
	check.text = title
	check.position = Vector2(x, y)
	check.size = Vector2(width, 26)
	check.button_pressed = bool(settings.get(key, false))
	check.focus_mode = Control.FOCUS_ALL
	check.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	check.add_theme_font_size_override("font_size", 11)
	check.add_theme_color_override("font_color", Color("#9fb0bf"))
	check.add_theme_color_override("font_hover_color", TEXT)
	check.toggled.connect(_on_setting_check.bind(key))
	parent.add_child(check)
	_setting_checks[key] = check


func _add_color_swatches(parent: Control, x: float, y: float, width: float) -> void:
	var head := _label("准星颜色", 11, Color("#b7c5d1"), _font_ui)
	head.position = Vector2(x, y - 6)
	head.size = Vector2(width, 16)
	parent.add_child(head)
	var colors := ["#f4f7fb", "#38e8ff", "#b8ff4a", "#ff6a1a", "#ff3f86"]
	for i in colors.size():
		var button := Button.new()
		button.position = Vector2(x + i * 42, y + 18)
		button.size = Vector2(32, 26)
		button.custom_minimum_size = Vector2(32, 26)
		button.focus_mode = Control.FOCUS_ALL
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.tooltip_text = colors[i]
		button.set_meta("swatch_color", colors[i])
		button.pressed.connect(_on_swatch_pressed.bind(colors[i]))
		parent.add_child(button)
		_setting_swatches[colors[i]] = button
	_refresh_swatch_styles()


func _refresh_swatch_styles() -> void:
	var selected_color := String(settings.get("crosshair_color", "#f4f7fb")).to_lower()
	for color_hex: String in _setting_swatches.keys():
		var button: Button = _setting_swatches[color_hex]
		var style := StyleBoxFlat.new()
		style.bg_color = Color(color_hex)
		style.border_color = Color("#ffffff") if color_hex.to_lower() == selected_color else Color(1, 1, 1, 0.16)
		style.border_width_left = 2 if color_hex.to_lower() == selected_color else 1
		style.border_width_top = 2 if color_hex.to_lower() == selected_color else 1
		style.border_width_right = 2 if color_hex.to_lower() == selected_color else 1
		style.border_width_bottom = 2 if color_hex.to_lower() == selected_color else 1
		button.add_theme_stylebox_override("normal", style)
		var hover := style.duplicate() as StyleBoxFlat
		hover.border_color = Color(1, 1, 1, 0.9)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", style)
		var empty := StyleBoxEmpty.new()
		button.add_theme_stylebox_override("focus", empty)


func _refresh_sensitivity_mode_styles() -> void:
	var active := String(settings.get("sensitivity_mode", "fixed"))
	var info := AimModes.sensitivity_mode(active)
	active = String(info["id"])
	for key: String in _sensitivity_mode_buttons.keys():
		var button: Button = _sensitivity_mode_buttons[key]
		var selected := key == active
		button.add_theme_stylebox_override("normal", _sensitivity_mode_style(selected, false))
		button.add_theme_stylebox_override("hover", _sensitivity_mode_style(selected, true))
		button.add_theme_stylebox_override("pressed", _sensitivity_mode_style(true, true))
		button.add_theme_stylebox_override("focus", _sensitivity_mode_style(selected, false))
		button.add_theme_color_override("font_color", AimModes.ORANGE if selected else Color("#c6d3df"))
		button.add_theme_color_override("font_hover_color", Color("#ffc29c") if selected else TEXT)
		button.add_theme_color_override("font_pressed_color", Color("#ffd2b5"))
		button.add_theme_color_override("font_focus_color", AimModes.ORANGE if selected else TEXT)
	if _sensitivity_mode_hint != null:
		_sensitivity_mode_hint.text = String(info["hint"])


func _sensitivity_mode_style(selected: bool, hovered: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	if selected:
		style.bg_color = Color("#2a180d") if hovered else Color("#1d120b")
		style.border_color = Color("#ff8747") if hovered else AimModes.ORANGE
	else:
		style.bg_color = Color("#12212b") if hovered else Color("#091119")
		style.border_color = Color("#426274") if hovered else BORDER
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	return style


func _on_sensitivity_mode_pressed(mode_id: String) -> void:
	if _syncing_settings:
		return
	var info := AimModes.sensitivity_mode(mode_id)
	if String(info["id"]) != mode_id:
		return
	settings["sensitivity_mode"] = mode_id
	_refresh_sensitivity_mode_styles()
	_setting_changed("sensitivity_mode", mode_id)


func _refresh_room_theme_styles() -> void:
	var active := String(settings.get("room_theme", "dark")).to_lower()
	if active != "light":
		active = "dark"
	for key: String in _room_theme_buttons.keys():
		var button: Button = _room_theme_buttons[key]
		var selected := key == active
		button.add_theme_stylebox_override("normal", _sensitivity_mode_style(selected, false))
		button.add_theme_stylebox_override("hover", _sensitivity_mode_style(selected, true))
		button.add_theme_stylebox_override("pressed", _sensitivity_mode_style(true, true))
		button.add_theme_stylebox_override("focus", _sensitivity_mode_style(selected, false))
		button.add_theme_color_override("font_color", AimModes.ORANGE if selected else Color("#c6d3df"))
		button.add_theme_color_override("font_hover_color", Color("#ffc29c") if selected else TEXT)
		button.add_theme_color_override("font_pressed_color", Color("#ffd2b5"))
		button.add_theme_color_override("font_focus_color", AimModes.ORANGE if selected else TEXT)


func _on_room_theme_pressed(theme_id: String) -> void:
	if _syncing_settings:
		return
	var next := "light" if theme_id == "light" else "dark"
	settings["room_theme"] = next
	_refresh_room_theme_styles()
	_setting_changed("room_theme", next)


func _on_setting_slider(value: float, key: String, format: String) -> void:
	var row: Dictionary = _setting_rows[key]
	row["format"] = format
	if not _syncing_settings:
		settings[key] = value
		_update_setting_value_label(key)
		_settings_crosshair.configure(settings)
		_setting_changed(key, value)
	else:
		_update_setting_value_label(key)


func _on_setting_check(value: bool, key: String) -> void:
	if _syncing_settings:
		return
	settings[key] = value
	_settings_crosshair.configure(settings)
	_setting_changed(key, value)


func _on_swatch_pressed(color_hex: String) -> void:
	settings["crosshair_color"] = color_hex
	_refresh_swatch_styles()
	_settings_crosshair.configure(settings)
	_setting_changed("crosshair_color", color_hex)


func _setting_changed(key: String, value: Variant) -> void:
	_hud_fps.visible = bool(settings.get("show_fps", false))
	_crosshair.configure(settings)
	setting_changed.emit(key, value)


func _close_settings() -> void:
	settings_root.visible = false
	if _settings_origin == "pause":
		pause_root.visible = true
		current_screen = "pause"
	else:
		menu_root.visible = true
		current_screen = "menu"
		_refresh_menu()
	settings_closed.emit()


# ---------------------------------------------------------------------------
# Stats
# ---------------------------------------------------------------------------

func _build_stats() -> void:
	stats_root = _full_control()
	stats_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(stats_root)
	_dim(stats_root, 0.82)
	var panel := _panel(stats_root, Vector2(200, 88), Vector2(880, 544))
	var accent := ColorRect.new()
	accent.size = Vector2(880, 2)
	accent.color = AimModes.CYAN
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(accent)
	var kicker := _label("OPERATOR DOSSIER  /  训练档案", 10, FAINT, _font_mono)
	kicker.position = Vector2(28, 22)
	kicker.size = Vector2(340, 16)
	panel.add_child(kicker)
	var title := _label("数据概览", 30, TEXT, _font_ui)
	title.position = Vector2(26, 40)
	title.size = Vector2(300, 38)
	panel.add_child(title)
	var level_box := _panel(panel, Vector2(610, 28), Vector2(240, 58), Color(0.018, 0.035, 0.048, 0.9), Color(1, 1, 1, 0.07))
	var level_head := _label("等级  /  LEVEL", 8, FAINT, _font_mono)
	level_head.position = Vector2(12, 8)
	level_head.size = Vector2(100, 12)
	level_box.add_child(level_head)
	_stats_level = _label("LV. 01", 19, AimModes.ORANGE, _font_mono)
	_stats_level.position = Vector2(12, 22)
	_stats_level.size = Vector2(100, 24)
	level_box.add_child(_stats_level)
	_stats_level_bar = _progress(level_box, Vector2(104, 32), Vector2(124, 5), AimModes.ORANGE)
	var level_next := _label("NEXT", 7, FAINT, _font_mono)
	level_next.position = Vector2(104, 40)
	level_next.size = Vector2(60, 12)
	level_box.add_child(level_next)
	_divider(panel, Vector2(26, 95), 828)

	var summary := _hbox(panel, Vector2(26, 108), Vector2(828, 50), 10)
	_stats_plays = _summary_stat(summary, "训练次数", "0")
	_stats_accuracy = _summary_stat(summary, "生涯命中率", "0.0%")
	_stats_shots = _summary_stat(summary, "总开火", "0")
	_stats_playtime = _summary_stat(summary, "训练时长", "0 分钟")
	var summary2 := _hbox(panel, Vector2(26, 160), Vector2(828, 38), 10)
	var score_total := _label("", 10, MUTED, _font_mono)
	score_total.position = Vector2(0, 8)
	score_total.size = Vector2(828, 18)
	summary2.add_child(score_total)
	score_total.name = "ScoreTotal"
	_divider(panel, Vector2(26, 206), 828)

	var table_head := _hbox(panel, Vector2(26, 218), Vector2(828, 18), 0)
	var headers := ["项目  /  DRILL", "最佳成绩  /  BEST", "段位  /  RANK", "训练次数  /  RUNS"]
	var widths := [330.0, 200.0, 200.0, 98.0]
	for i in headers.size():
		var head := _label(headers[i], 9, FAINT, _font_mono)
		head.custom_minimum_size = Vector2(widths[i], 16)
		head.size = Vector2(widths[i], 16)
		table_head.add_child(head)
	_stats_table = GridContainer.new()
	_stats_table.position = Vector2(26, 242)
	_stats_table.size = Vector2(828, 236)
	_stats_table.columns = 4
	_stats_table.add_theme_constant_override("h_separation", 0)
	_stats_table.add_theme_constant_override("v_separation", 0)
	_stats_table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_stats_table)
	_divider(panel, Vector2(26, 486), 828)
	var close := _button("返回大厅", Vector2(160, 40), true, 14)
	close.position = Vector2(694, 497)
	close.pressed.connect(_close_stats)
	panel.add_child(close)
	var note := _label("训练档案保存在本地  ·  重置设置不会清空训练记录", 9, FAINT, _font_mono)
	note.position = Vector2(28, 510)
	note.size = Vector2(560, 16)
	panel.add_child(note)


func _summary_stat(parent: HBoxContainer, title: String, initial: String) -> Label:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(198, 48)
	box.size = Vector2(198, 48)
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head := _label(title, 9, FAINT, _font_ui)
	box.add_child(head)
	var value := _label(initial, 20, TEXT, _font_mono)
	box.add_child(value)
	parent.add_child(box)
	return value


func show_stats() -> void:
	_hide_toast()
	stats_root.visible = true
	current_screen = "stats"
	_fx.set_intensity(0.52, 0.30)
	_stats_level.text = "LV. %02d" % save_data.level()
	_stats_level_bar.value = save_data.level_progress() * 100.0
	_stats_plays.text = str(save_data.total_plays())
	_stats_accuracy.text = "%.1f%%" % save_data.lifetime_accuracy()
	_stats_shots.text = AimModes.format_number(int(save_data.profile.get("shots", 0)))
	_stats_playtime.text = "%d 分钟" % int(float(save_data.profile.get("playtime", 0.0)) / 60.0)
	var total_node := stats_root.find_child("ScoreTotal", true, false) as Label
	if total_node != null:
		total_node.text = "累计得分  %s     历史最高连击  %s     当前档案  %s" % [
			AimModes.format_number(int(save_data.profile.get("score", 0))),
			str(int(save_data.profile.get("streak", 0))),
			String(save_data.profile.get("tag", "OPERATOR")),
		]
	for child in _stats_table.get_children():
		child.queue_free()
	for i in AimModes.MODES.size():
		var mode: Dictionary = AimModes.MODES[i]
		var id := String(mode["id"])
		var best := save_data.best_for(id)
		var rank_idx := AimModes.rank_index(best, id)
		var rank: Dictionary = AimModes.RANKS[rank_idx]
		var tint: Color = mode.get("color", AimModes.ORANGE)
		var name := _label("%s  %s" % [String(mode["code"]), String(mode["zh"])], 12, tint if best > 0 else Color("#9aabba"), _font_ui)
		name.custom_minimum_size = Vector2(330, 34)
		name.size = Vector2(330, 34)
		name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_stats_table.add_child(name)
		var score := _label(AimModes.format_number(best), 13, TEXT, _font_mono)
		score.custom_minimum_size = Vector2(200, 34)
		score.size = Vector2(200, 34)
		score.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_stats_table.add_child(score)
		var rank_label := _label("%s / %s" % [String(rank["name"]), String(rank["zh"])], 10, rank["color"], _font_mono)
		rank_label.custom_minimum_size = Vector2(200, 34)
		rank_label.size = Vector2(200, 34)
		rank_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_stats_table.add_child(rank_label)
		var runs := _label(str(save_data.history_for(id).size()), 11, MUTED, _font_mono)
		runs.custom_minimum_size = Vector2(98, 34)
		runs.size = Vector2(98, 34)
		runs.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_stats_table.add_child(runs)


func _close_stats() -> void:
	stats_root.visible = false
	menu_root.visible = true
	current_screen = "menu"
	_refresh_menu()


# ---------------------------------------------------------------------------
# Toast and modal helpers
# ---------------------------------------------------------------------------

func _build_toast() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.position = Vector2(490, 98)
	_toast_panel.size = Vector2(300, 38)
	_toast_panel.custom_minimum_size = Vector2(300, 38)
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.050, 0.068, 0.96)
	style.border_color = Color(AimModes.ORANGE.r, AimModes.ORANGE.g, AimModes.ORANGE.b, 0.6)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	_toast_panel.add_theme_stylebox_override("panel", style)
	_toast_label = _label("", 11, TEXT, _font_ui)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_panel.add_child(_toast_label)
	add_child(_toast_panel)


func _hide_modal() -> void:
	if settings_root != null:
		settings_root.visible = false
	if stats_root != null:
		stats_root.visible = false
