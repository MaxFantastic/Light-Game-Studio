class_name AimCrosshair
extends Control
## Procedural crosshair. Everything is drawn so the player can tune it live in
## settings without generating a single texture.

var color := Color("#f4f7fb")
var length := 7.0
var gap := 6.0
var thickness := 2.0
var dot := true
var auto_full_rect := true

var _spread := 0.0
var _ads := 0.0
var _hit_flash := 0.0
var _hit_critical := false
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if auto_full_rect:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS


func configure(settings: Dictionary) -> void:
	color = Color(String(settings.get("crosshair_color", "#f4f7fb")))
	length = float(settings.get("crosshair_size", 7))
	gap = float(settings.get("crosshair_gap", 6))
	thickness = float(settings.get("crosshair_thickness", 2))
	dot = bool(settings.get("crosshair_dot", true))
	queue_redraw()


func set_spread(pixels: float) -> void:
	_spread = clampf(pixels, 0.0, 22.0)
	queue_redraw()


func set_ads(value: bool) -> void:
	_ads = 1.0 if value else 0.0
	queue_redraw()


func trigger_hit(critical: bool = false) -> void:
	_hit_flash = 0.22
	_hit_critical = critical
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta)
		queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var gap_now := (gap + _spread) * lerpf(1.0, 0.58, _ads)
	var len_now := length * lerpf(1.0, 0.82, _ads)
	var width := maxf(1.0, thickness)
	var outline := Color(0.0, 0.0, 0.0, 0.72)
	var faint := Color(color.r, color.g, color.b, 0.20)

	# A very soft outer ring keeps the crosshair readable against emissive orbs.
	if _ads < 0.5:
		draw_arc(center, gap_now + len_now + 10.0, 0.0, TAU, 48, Color(color.r, color.g, color.b, 0.10), 1.0, true)

	var dirs := [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
	for dir: Vector2 in dirs:
		draw_line(center + dir * gap_now, center + dir * (gap_now + len_now), outline, width + 2.6, true)
	for dir: Vector2 in dirs:
		draw_line(center + dir * gap_now, center + dir * (gap_now + len_now), color, width, true)

	# Tiny corner ticks add a technical feel without obscuring the target.
	var tick_radius := gap_now + len_now + 6.0
	for i in 4:
		var angle := PI * 0.25 + float(i) * PI * 0.5
		var dir := Vector2(cos(angle), sin(angle))
		draw_line(center + dir * tick_radius, center + dir * (tick_radius + 3.0), faint, 1.0, true)

	if dot:
		draw_circle(center, maxf(1.0, width * 0.95), outline)
		draw_circle(center, maxf(0.8, width * 0.62), color)

	if _hit_flash > 0.0:
		var alpha := clampf(_hit_flash / 0.22, 0.0, 1.0)
		var progress := 1.0 - alpha
		var hit_color := Color("#ffd36a") if _hit_critical else Color("#ffffff")
		hit_color.a = alpha
		var inner := gap_now + len_now + 4.0
		var outer := inner + (9.0 if _hit_critical else 7.0)
		# Four diagonal ticks read as a clean hit confirmation. The old
		# eight-direction starburst was intentionally removed.
		for i: int in 4:
			var angle := PI * 0.25 + float(i) * PI * 0.5
			var dir := Vector2(cos(angle), sin(angle))
			draw_line(center + dir * inner, center + dir * outer,
				Color(0, 0, 0, alpha * 0.72), 4.4, true)
			draw_line(center + dir * inner, center + dir * outer,
				hit_color, 2.2, true)
		# A thin ring snaps outward with the ticks, giving the marker a
		# satisfying mechanical "clack" shape instead of a flat X.
		var ring_radius := 20.0 + progress * (42.0 if _hit_critical else 26.0)
		draw_arc(center, ring_radius, 0.0, TAU, 40,
			Color(hit_color.r, hit_color.g, hit_color.b, alpha * 0.50), 1.2, true)
		if _hit_critical:
			draw_arc(center, ring_radius * 0.66, 0.0, TAU, 32,
				Color(hit_color.r, hit_color.g, hit_color.b, alpha * 0.34), 1.0, true)
