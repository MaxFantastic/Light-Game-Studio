class_name Hud
extends CanvasLayer
## Crosshair, scoped accuracy feedback, ammo, state readout and reload progress.

const COL_TEXT := Color(0.960, 0.955, 0.930)
const COL_DIM := Color(0.760, 0.780, 0.760)
const COL_ACCENT := Color(0.910, 0.700, 0.260)

var _weapon: Weapon
var _player: FpsPlayer
var _crosshair: Crosshair
var _numbers: DamageNumbers
var _skulls: KillSkulls
var _stamina: StaminaBar
var _scope: Scope
var _ammo: Label
var _reserve: Label
var _weapon_name: Label
var _state: Label
var _fps: Label
var _hint: Label
var _pause: Label
var _hit_time := 0.0
var _hit_color := Color(1, 1, 1)
const HIT_DURATION := 0.17
var _fps_acc := 0.0
var _fps_frames := 0


class Crosshair:
	extends Control
	const GAP := 5.0
	var show_aim := true
	var reload_progress := 0.0
	var hit_time := 0.0
	var hit_color := Color(1, 1, 1)

	func _draw() -> void:
		var c := size * 0.5
		var col := Color(1.0, 1.0, 1.0, 0.92)
		var shadow := Color(0.0, 0.0, 0.0, 0.60)
		if show_aim:
			var arm := 7.0
			for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				draw_line(c + d * GAP, c + d * (GAP + arm), shadow, 4.0)
				draw_line(c + d * GAP, c + d * (GAP + arm), col, 1.8)

			if reload_progress > 0.0:
				var radius := 26.0
				draw_arc(c, radius, -PI * 0.5, -PI * 0.5 + TAU * reload_progress, 32, Color(0.0, 0.0, 0.0, 0.55), 5.0)
				draw_arc(c, radius, -PI * 0.5, -PI * 0.5 + TAU * reload_progress, 32, Color(0.91, 0.70, 0.26, 0.95), 3.0)

		if hit_time > 0.0:
			var a := smoothstep(0.0, HIT_DURATION * 0.75, hit_time)
			var k := lerpf(10.0, 15.0, hit_time / HIT_DURATION)
			var hc := Color(hit_color.r, hit_color.g, hit_color.b, a)
			var edge := Color(0.0, 0.0, 0.0, 0.72 * a)
			for d: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				draw_line(c + d * 5.0, c + d * k, edge, 4.6, true)
				draw_line(c + d * 5.0, c + d * k, hc, 2.4, true)


class DamageNumbers:
	extends Control
	const LIFE := 0.85

	var _items: Array = []

	func spawn(screen_pos: Vector2, amount: float, crit: bool) -> void:
		_items.append({
			"p": screen_pos,
			"v": amount,
			"t": 0.0,
			"crit": crit,
			"drift": randf_range(-16.0, 16.0),
		})

	func clear() -> void:
		_items.clear()
		queue_redraw()

	func count() -> int:
		return _items.size()

	func _process(delta: float) -> void:
		if _items.is_empty():
			return
		var keep: Array = []
		for item: Dictionary in _items:
			item["t"] = float(item["t"]) + delta
			if float(item["t"]) < LIFE:
				keep.append(item)
		_items = keep
		queue_redraw()

	func _draw() -> void:
		var font := get_theme_default_font()
		if font == null:
			return
		for item: Dictionary in _items:
			var t := float(item["t"])
			var k := clampf(t / LIFE, 0.0, 1.0)
			var a := 1.0 - k * k
			var crit: bool = item["crit"]
			var base_size := 34.0 if crit else 26.0
			var size := base_size * (1.0 + 0.25 * (1.0 - clampf(t / 0.09, 0.0, 1.0)))
			var pos: Vector2 = item["p"]
			pos.y -= 52.0 * sqrt(k)
			pos.x += float(item["drift"]) * k
			var col := Color(1.0, 0.86, 0.30, a) if crit else Color(0.96, 0.96, 0.92, a)
			var txt := "%d" % int(round(float(item["v"])))
			var extent := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size))
			var at := pos - Vector2(extent.x * 0.5, 0.0)
			draw_string_outline(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), 6, Color(0.0, 0.0, 0.0, a * 0.85))
			draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), col)


class StaminaBar:
	extends Control
	## Thin bar under the crosshair that only appears while stamina is being used.

	const WIDTH := 236.0
	const HEIGHT := 7.0
	const BOTTOM := 128.0

	var ratio := 1.0
	var _idle := 0.0

	func _process(delta: float) -> void:
		if ratio >= 0.999:
			_idle += delta
		else:
			_idle = 0.0

	func alpha() -> float:
		return clampf(1.5 - _idle, 0.0, 1.0)

	func _draw() -> void:
		var a := alpha()
		if a <= 0.01:
			return
		var c := size * 0.5
		var x := c.x - WIDTH * 0.5
		var y := size.y - BOTTOM
		draw_rect(Rect2(x - 2.0, y - 2.0, WIDTH + 4.0, HEIGHT + 4.0), Color(0.0, 0.0, 0.0, 0.55 * a))
		draw_rect(Rect2(x, y, WIDTH, HEIGHT), Color(0.10, 0.11, 0.12, 0.75 * a))
		var col := Color(0.90, 0.92, 0.88, 0.95 * a)
		if ratio < 0.30:
			col = Color(0.95, 0.44, 0.30, 0.95 * a)
		elif ratio < 0.55:
			col = Color(0.94, 0.78, 0.32, 0.95 * a)
		draw_rect(Rect2(x, y, WIDTH * clampf(ratio, 0.0, 1.0), HEIGHT), col)


class KillSkulls:
	extends Control
	## Skull markers under the crosshair: one per kill, gold for a headshot.
	## Several kills in a row line up side by side and fade out together.

	const LIFE := 1.25
	const FADE := 0.45
	const SPACING := 52.0
	const DROP := 84.0
	const MAX_ENTRIES := 6

	var _items: Array = []

	func kill(headshot: bool) -> void:
		_items.append({"t": 0.0, "head": headshot})
		while _items.size() > MAX_ENTRIES:
			_items.pop_front()
		queue_redraw()

	func clear() -> void:
		_items.clear()
		queue_redraw()

	func count() -> int:
		return _items.size()

	func last_was_headshot() -> bool:
		if _items.is_empty():
			return false
		return bool(_items[_items.size() - 1]["head"])

	func _process(delta: float) -> void:
		if _items.is_empty():
			return
		var keep: Array = []
		for item: Dictionary in _items:
			item["t"] = float(item["t"]) + delta
			if float(item["t"]) < LIFE + FADE:
				keep.append(item)
		_items = keep
		queue_redraw()

	func _draw() -> void:
		if _items.is_empty():
			return
		var c := size * 0.5
		var n := _items.size()
		for i in range(n):
			var item: Dictionary = _items[i]
			var t := float(item["t"])
			var a := 1.0
			if t > LIFE:
				a = clampf(1.0 - (t - LIFE) / FADE, 0.0, 1.0)
			var pop := 1.0 + 0.45 * clampf(1.0 - t / 0.14, 0.0, 1.0)
			var head := bool(item["head"])
			var col := Color(1.0, 0.80, 0.26, a) if head else Color(0.93, 0.93, 0.89, a)
			var at := Vector2(c.x + (i - (n - 1) * 0.5) * SPACING, c.y + DROP - 5.0 * (1.0 - pop))
			_draw_skull(at, 34.0 * pop, col)

	func _draw_skull(at: Vector2, s: float, col: Color) -> void:
		var u := s / 26.0
		var dark := Color(0.05, 0.05, 0.06, col.a * 0.88)
		var bone := col
		# Cranium with a black outline, then the jaw block underneath.
		draw_rect(Rect2(at.x - 10.0 * u, at.y - 14.0 * u, 20.0 * u, 17.0 * u), dark)
		draw_rect(Rect2(at.x - 9.0 * u, at.y - 13.0 * u, 18.0 * u, 15.0 * u), bone)
		draw_rect(Rect2(at.x - 7.0 * u, at.y + 1.6 * u, 14.0 * u, 6.6 * u), dark)
		draw_rect(Rect2(at.x - 6.2 * u, at.y + 2.2 * u, 12.4 * u, 5.2 * u), bone)
		# Eye sockets.
		draw_rect(Rect2(at.x - 6.2 * u, at.y - 8.4 * u, 4.4 * u, 5.4 * u), dark)
		draw_rect(Rect2(at.x + 1.8 * u, at.y - 8.4 * u, 4.4 * u, 5.4 * u), dark)
		# Nose.
		draw_colored_polygon(PackedVector2Array([
			Vector2(at.x - 1.5 * u, at.y - 1.2 * u),
			Vector2(at.x + 1.5 * u, at.y - 1.2 * u),
			Vector2(at.x, at.y + 1.4 * u),
		]), dark)
		# Teeth gaps in the jaw.
		draw_rect(Rect2(at.x - 1.0 * u, at.y + 2.6 * u, 1.1 * u, 4.4 * u), dark)
		draw_rect(Rect2(at.x + 1.4 * u, at.y + 2.6 * u, 1.1 * u, 4.4 * u), dark)


class Scope:
	extends Control
	## Rifle scope: a black surround with a round window, plus a duplex reticle.
	## The mask is baked once into a texture so the round window costs one quad.

	var zoom := 4.0
	var blur := 0.0
	var _mask: ImageTexture

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mask = _bake_mask()
		visible = false

	func _bake_mask() -> ImageTexture:
		var n := 256
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var c := float(n) * 0.5
		var r := float(n) * 0.455
		for y in n:
			for x in n:
				var d := Vector2(float(x) + 0.5 - c, float(y) + 0.5 - c).length()
				var a := clampf((d - r) / 3.5, 0.0, 1.0)
				if a > 0.0:
					img.set_pixel(x, y, Color(0, 0, 0, a))
		# Soft inner shadow so the window edge is not a razor cut.
		for y in n:
			for x in n:
				var d := Vector2(float(x) + 0.5 - c, float(y) + 0.5 - c).length()
				var inside := 1.0 - clampf((r - d) / 26.0, 0.0, 1.0)
				if inside > 0.0:
					var px := img.get_pixel(x, y)
					img.set_pixel(x, y, Color(0, 0, 0, maxf(px.a, inside * 0.55)))
		return ImageTexture.create_from_image(img)

	func _draw() -> void:
		var size := get_rect().size
		var c := size * 0.5
		var side := minf(size.x, size.y) * 0.98
		var radius := side * 0.455
		# Darken everything outside the mask square with four bands: painting a
		# full screen rect first would stay visible through the transparent hole.
		var sq := Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side))
		var blk := Color(0, 0, 0, 1)
		if sq.position.y > 0.0:
			draw_rect(Rect2(0.0, 0.0, size.x, sq.position.y), blk)
		if sq.end.y < size.y:
			draw_rect(Rect2(0.0, sq.end.y, size.x, size.y - sq.end.y), blk)
		if sq.position.x > 0.0:
			draw_rect(Rect2(0.0, sq.position.y, sq.position.x, sq.size.y), blk)
		if sq.end.x < size.x:
			draw_rect(Rect2(sq.end.x, sq.position.y, size.x - sq.end.x, sq.size.y), blk)
		draw_texture_rect(_mask, sq, false)

		# Duplex posts: thick bars creeping in from the rim.
		var post := 7.0
		var inner := radius * 0.52
		var ink := Color(0.02, 0.02, 0.02, 0.96)
		draw_rect(Rect2(c.x - radius, c.y - post * 0.5, radius - inner, post), ink)
		draw_rect(Rect2(c.x + inner, c.y - post * 0.5, radius - inner, post), ink)
		draw_rect(Rect2(c.x - post * 0.5, c.y - radius, post, radius - inner), ink)
		draw_rect(Rect2(c.x - post * 0.5, c.y + inner, post, radius - inner), ink)

		# Fine crosshair with a gap in the middle.
		for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			var inner_point := c + d * 14.0
			var outer_point := c + d * radius
			if blur > 0.0:
				draw_line(inner_point, outer_point, Color(0.03, 0.03, 0.03, blur * 0.22), 2.0 + blur * 12.0, true)
				draw_line(inner_point, outer_point, Color(0.03, 0.03, 0.03, blur * 0.26), 1.6 + blur * 6.0, true)
			draw_line(inner_point, outer_point, Color(0.03, 0.03, 0.03, lerpf(0.92, 0.26, blur)), 1.6, true)

		# Mil dots below the centre for holdover.
		var dot := Color(0.03, 0.03, 0.03, 0.85)
		for i in 5:
			var dy := radius * (0.12 + 0.10 * float(i))
			draw_circle(Vector2(c.x, c.y + dy), 2.4, dot)
			if i % 2 == 0:
				draw_circle(Vector2(c.x - dy * 0.42, c.y), 2.0, dot)
				draw_circle(Vector2(c.x + dy * 0.42, c.y), 2.0, dot)

		draw_circle(c, 1.9 + blur * 2.0, Color(0.92, 0.22, 0.16, lerpf(0.95, 0.4, blur)), true, -1.0, true)

		var zoom_text := "%.1f×" % zoom
		draw_string(get_theme_default_font(), Vector2(c.x + radius * 0.42, c.y + radius * 0.80),
			zoom_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.86, 0.88, 0.84, 0.75))


func setup(weapon: Weapon, player: FpsPlayer) -> void:
	_weapon = weapon
	_player = player
	weapon.ammo_changed.connect(_on_ammo)
	weapon.weapon_changed.connect(_on_weapon_changed)
	weapon.damage_dealt.connect(_on_damage_dealt)
	if weapon.data != null:
		_on_weapon_changed(weapon.data.id, weapon.data.display_name)
		_on_ammo(weapon.mag, weapon.reserve)


func damage_number_count() -> int:
	return 0 if _numbers == null else _numbers.count()


func damage_number_count_reset() -> void:
	if _numbers != null:
		_numbers.clear()


func _on_damage_dealt(amount: float, world_pos: Vector3, headshot: bool) -> void:
	if _numbers == null or _player == null or _player.camera == null:
		return
	var screen := _player.camera.unproject_position(world_pos)
	if _player.camera.is_position_behind(world_pos):
		return
	_numbers.spawn(screen, amount, headshot)


func _ready() -> void:
	layer = 3

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_numbers = DamageNumbers.new()
	_numbers.set_anchors_preset(Control.PRESET_FULL_RECT)
	_numbers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_numbers)

	_skulls = KillSkulls.new()
	_skulls.set_anchors_preset(Control.PRESET_FULL_RECT)
	_skulls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_skulls)

	_stamina = StaminaBar.new()
	_stamina.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stamina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_stamina)

	_scope = Scope.new()
	_scope.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_scope)

	_crosshair = Crosshair.new()
	_crosshair.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_crosshair)

	_state = _label(root, 21, COL_DIM, 0.0, 0.0, 28, 22, 480, 54, HORIZONTAL_ALIGNMENT_LEFT)
	_fps = _label(root, 18, COL_DIM, 1.0, 0.0, -200, 22, -28, 50, HORIZONTAL_ALIGNMENT_RIGHT)
	_hint = _label(root, 17, Color(0.80, 0.82, 0.79, 0.85), 0.0, 1.0, 28, -66, 1020, -14, HORIZONTAL_ALIGNMENT_LEFT)
	_weapon_name = _label(root, 18, COL_ACCENT, 1.0, 1.0, -340, -112, -40, -86, HORIZONTAL_ALIGNMENT_RIGHT)
	_ammo = _label(root, 58, COL_TEXT, 1.0, 1.0, -300, -92, -148, -18, HORIZONTAL_ALIGNMENT_RIGHT)
	_reserve = _label(root, 26, COL_DIM, 1.0, 1.0, -146, -66, -38, -24, HORIZONTAL_ALIGNMENT_RIGHT)
	_pause = _label(root, 34, COL_ACCENT, 0.0, 0.0, 0, 0, 0, 0, HORIZONTAL_ALIGNMENT_CENTER)
	_pause.anchor_right = 1.0
	_pause.anchor_bottom = 1.0
	_pause.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	_ammo.text = "0"
	_reserve.text = "/ 0"
	_weapon_name.text = ""
	_hint.text = "WASD 移动    SHIFT 冲刺    CTRL 滑铲/蹲    SPACE 跳    Q/E 探头    LMB 射击    RMB 瞄准/突刺    R 换弹    I 检视\n1-3 切换武器与道具    TAB 背包    G 快速道具    ESC 暂停"
	_pause.visible = false
	for lbl: Label in [_ammo, _reserve, _fps, _hint, _state, _weapon_name]:
		lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.80))
		lbl.add_theme_constant_override("outline_size", 6)
	_pause.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_pause.add_theme_constant_override("outline_size", 8)


func scoped_blur_amount() -> float:
	return _scope.blur if _scope.visible else 0.0


func _label(parent: Control, font_size: int, color: Color, ax: float, ay: float,
		left: float, top: float, right: float, bottom: float, halign: int) -> Label:
	var lbl := Label.new()
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.anchor_left = ax
	lbl.anchor_right = ax
	lbl.anchor_top = ay
	lbl.anchor_bottom = ay
	lbl.offset_left = left
	lbl.offset_right = right
	lbl.offset_top = top
	lbl.offset_bottom = bottom
	lbl.horizontal_alignment = halign
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(lbl)
	return lbl


func _on_ammo(mag: int, reserve: int) -> void:
	var kind := "gun"
	var mag_size := 30
	if _weapon != null and _weapon.data != null:
		kind = _weapon.data.kind
		mag_size = _weapon.data.mag_size
	# Melee has no ammo at all; thrown weapons show a plain count with no reserve.
	_ammo.visible = kind != "melee"
	_reserve.visible = kind == "gun"
	var count := mag
	if kind == "throwable" and _weapon != null:
		count = _weapon.grenades
	if kind == "gun":
		_ammo.text = "%d" % count
		_reserve.text = "/ %d" % reserve
	elif kind == "throwable":
		_ammo.text = "x%d" % count
	else:
		_ammo.text = ""
	var low := maxi(1, int(mag_size * 0.28))
	if kind == "throwable":
		low = 1
	var low_color := count <= low and kind == "throwable"
	_ammo.add_theme_color_override("font_color", Color(0.95, 0.42, 0.32) if low_color else COL_TEXT)


func _on_weapon_changed(_gun_id: String, display: String) -> void:
	_weapon_name.text = display
	if _weapon != null:
		_on_ammo(_weapon.mag, _weapon.reserve)


func flash_hit(headshot: bool) -> void:
	_hit_time = HIT_DURATION
	_hit_color = Color(1.0, 0.74, 0.28) if headshot else Color.WHITE


## Called when a practice dummy dies; the skull row shows one mark per kill.
func on_enemy_killed(by_headshot: bool) -> void:
	if _skulls != null:
		_skulls.kill(by_headshot)


func kill_skull_count() -> int:
	return 0 if _skulls == null else _skulls.count()


func last_kill_was_headshot() -> bool:
	return _skulls != null and _skulls.last_was_headshot()


func kill_skulls_clear() -> void:
	if _skulls != null:
		_skulls.clear()


func stamina_bar_alpha() -> float:
	return 0.0 if _stamina == null else _stamina.alpha()


func set_paused_text(text: String) -> void:
	_pause.text = text
	_pause.visible = text != ""


func _process(delta: float) -> void:
	if _weapon == null or _player == null:
		return
	_fps_acc += delta
	_fps_frames += 1
	if _fps_acc >= 0.35:
		_fps.text = "%d FPS" % int(round(_fps_frames / _fps_acc))
		_fps_acc = 0.0
		_fps_frames = 0

	_state.text = "%s   %.1f m/s" % [_player.state_label(), _player.horizontal_speed]
	_stamina.ratio = _player.stamina_ratio()
	_stamina.queue_redraw()

	# Scope overlay replaces the normal crosshair while aiming down sights.
	var ads := _weapon.ads_amount()
	_scope.visible = ads > 0.04
	if _scope.visible:
		_scope.modulate.a = clampf((ads - 0.15) / 0.45, 0.0, 1.0)
		if _weapon.data != null and _weapon.data.ads_fov > 0.0:
			_scope.zoom = tan(deg_to_rad(FpsPlayer.HIP_FOV * 0.5)) / tan(deg_to_rad(_weapon.data.ads_fov * 0.5))
			_scope.blur = smoothstep(_weapon.data.ads_spread_base + 0.05, 2.0, _weapon.spread)
		_scope.queue_redraw()
	_crosshair.show_aim = ads < 0.35

	_crosshair.reload_progress = _weapon.reload_progress()
	_crosshair.hit_time = _hit_time
	_crosshair.hit_color = _hit_color
	_hit_time = maxf(0.0, _hit_time - delta)
	_crosshair.queue_redraw()
