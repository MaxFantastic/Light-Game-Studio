class_name AimSparkline
extends Control
## Small, dependency-free score history graph used in the menu and results card.

var values: Array[float] = []
var tint := Color("#ff6a1a")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(180, 64)
	resized.connect(queue_redraw)


func set_values(new_values: Array, color: Color = Color("#ff6a1a")) -> void:
	values.clear()
	for entry in new_values:
		values.append(float(entry))
	tint = color
	queue_redraw()


func _draw() -> void:
	var pad := Vector2(4.0, 6.0)
	var graph := Rect2(pad, size - pad * 2.0)
	if graph.size.x <= 2.0 or graph.size.y <= 2.0:
		return
	draw_line(Vector2(graph.position.x, graph.end.y), graph.end, Color(1, 1, 1, 0.10), 1.0)
	draw_line(Vector2(graph.position.x, graph.position.y + graph.size.y * 0.5), Vector2(graph.end.x, graph.position.y + graph.size.y * 0.5), Color(1, 1, 1, 0.045), 1.0)
	if values.is_empty():
		return
	var highest := 1.0
	for value in values:
		highest = maxf(highest, value)
	var points := PackedVector2Array()
	var count := values.size()
	for i in count:
		var x := graph.position.x if count == 1 else lerpf(graph.position.x, graph.end.x, float(i) / float(count - 1))
		var y := graph.end.y - (values[i] / highest) * graph.size.y * 0.86
		points.append(Vector2(x, y))
	if points.size() == 1:
		points.append(points[0] + Vector2(0.1, 0.0))
	var fill := PackedVector2Array(points)
	fill.append(Vector2(points[points.size() - 1].x, graph.end.y))
	fill.append(Vector2(points[0].x, graph.end.y))
	draw_colored_polygon(fill, Color(tint.r, tint.g, tint.b, 0.12))
	if points.size() > 1:
		draw_polyline(points, tint, 2.0, true)
		for i in range(1, points.size()):
			draw_circle(points[i], 1.8, Color(tint.r, tint.g, tint.b, 0.45))
	var last := points[points.size() - 1]
	draw_circle(last, 4.5, Color(tint.r, tint.g, tint.b, 0.16))
	draw_circle(last, 2.3, tint)
