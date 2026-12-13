class_name Arena
extends Node3D
## Blockfall training facility.
##
## Two rings: an inner walled yard (the original 30 x 34 m ground, kept at its
## exact coordinates so every hard-coded probe in `main.gd` still works) and a
## much larger outer compound built around it — a 40 m long-range field to the
## north, a street block to the east, a vertical parkour band to the west and a
## container yard to the south. Gates in the yard walls connect the two rings.
##
## Outer footprint: 60 x 100 m, walls at x = +-30 / z = -58 .. +42.
## Inner yard:     30 x 34 m, walls at x = +-15 / z = +-17.

const C_FLOOR := Color(0.258, 0.266, 0.272)
const C_FLOOR_DARK := Color(0.212, 0.222, 0.230)
const C_WALL := Color(0.560, 0.492, 0.372)
const C_WALL_DARK := Color(0.330, 0.328, 0.312)
const C_CRATE := Color(0.560, 0.365, 0.190)
const C_CRATE_LID := Color(0.640, 0.435, 0.225)
const C_METAL := Color(0.300, 0.335, 0.370)
const C_ACCENT := Color(0.880, 0.640, 0.170)
const C_GLASS := Color(0.180, 0.255, 0.290)
const C_RUST := Color(0.430, 0.250, 0.170)
const C_SAND := Color(0.600, 0.545, 0.420)
const C_TRIM := Color(0.196, 0.205, 0.212)
const C_PAINT_BLUE := Color(0.240, 0.330, 0.400)
const C_PAINT_RED := Color(0.520, 0.215, 0.190)
## Outer ring tones: asphalt and dirt, so the outside reads as a different place.
const C_ASPHALT := Color(0.222, 0.228, 0.236)
const C_DIRT := Color(0.352, 0.310, 0.246)
const C_CONTAINER_A := Color(0.310, 0.380, 0.330)
const C_CONTAINER_B := Color(0.470, 0.260, 0.210)
const C_CONTAINER_C := Color(0.300, 0.330, 0.420)

## Firing line: everything on the range is measured from here.
const FIRE_LINE_Z := 8.0
const RANGE_WALL_Z := -16.2

## Extents of the two rings (half sizes / absolute wall planes).
const YARD_HALF_X := 15.0
const YARD_HALF_Z := 17.0
const OUTER_HALF_X := 30.0
const OUTER_NORTH_Z := -58.0
const OUTER_SOUTH_Z := 42.0

var spawn_point := Vector3(0.0, 0.2, 13.5)
var targets: Array[Target] = []

var _materials: Dictionary = {}


func _ready() -> void:
	_build_ground()
	_build_outer_ground()
	_build_perimeter()
	_build_outer_perimeter()
	_build_structure()
	_build_range()
	_build_movement_course()
	_build_slide_lane()
	_build_cqb()
	_build_tower()
	_build_crawl_tunnel()
	_build_props()
	_build_detail()
	_build_long_range()
	_build_street()
	_build_parkour()
	_build_container_yard()
	_build_gates()
	_build_signs()
	_build_targets()


static func _surface_for(kind: String) -> String:
	match kind:
		"brick":
			return "brick"
		"planks":
			return "wood"
		"metal":
			return "metal"
		_:
			return "concrete"


func _mat(color: Color, kind: String) -> StandardMaterial3D:
	var key := "%s|%s" % [color.to_html(), kind]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if kind != "":
		m.albedo_texture = ProcTex.get_texture(kind)
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(0.5, 0.5, 0.5)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 0.95
	m.metallic = 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED if kind != "metal" else BaseMaterial3D.SPECULAR_SCHLICK_GGX
	if kind == "metal":
		m.metallic = 0.35
		m.roughness = 0.55
	_materials[key] = m
	return m


func _block(center: Vector3, size: Vector3, color: Color, collide: bool = true, kind: String = "concrete") -> Node3D:
	var root: Node3D
	if collide:
		root = StaticBody3D.new()
		root.set_meta("surface", _surface_for(kind))
	else:
		root = Node3D.new()
	root.position = center
	add_child(root)
	# Crisp boxes everywhere: the blocky silhouette is the art direction. Detail is
	# added on top of props with their own trim geometry, not by rounding corners.
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(color, kind)
	root.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		root.add_child(cs)
	return root


## Crate: a hard-edged box plus steel corner brackets and two strapping bands.
func _crate(center: Vector3, col: Color) -> void:
	_block(center, Vector3(1, 1, 1), col, true, "planks")
	for y in [-0.33, 0.33]:
		_block(center + Vector3(0, y, 0), Vector3(1.02, 0.055, 1.02), C_TRIM, false, "metal")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_block(center + Vector3(0.468 * sx, 0.0, 0.468 * sz), Vector3(0.075, 1.02, 0.075), C_TRIM, false, "metal")


# --- signage ---------------------------------------------------------------


## Standing sign: two posts, a board and a double-sided label so it reads from
## both directions. `yaw_deg` 0 faces +Z (south, towards spawn).
func _sign(title: String, detail: String, pos: Vector3, yaw_deg: float, scale: float = 0.85) -> void:
	var half_w := 0.86 * scale
	for dx in [-half_w, half_w]:
		_block(pos + Vector3(dx, 1.05 * scale, 0.0), Vector3(0.09, 2.10 * scale, 0.09), C_METAL, false, "metal")
	var board := _block(pos + Vector3(0.0, 2.05 * scale, 0.0), Vector3(2.10 * scale, 0.74 * scale, 0.07), C_TRIM, false, "metal")
	board.rotation_degrees.y = yaw_deg
	var strip := _block(pos + Vector3(0.0, 2.05 * scale, 0.0), Vector3(2.10 * scale, 0.10 * scale, 0.10), C_ACCENT, false, "metal")
	strip.rotation_degrees.y = yaw_deg
	var label := Label3D.new()
	label.text = title if detail == "" else "%s\n%s" % [title, detail]
	label.font_size = 46
	label.pixel_size = 0.0040 * scale
	label.outline_size = 14
	label.modulate = Color(0.97, 0.95, 0.88)
	label.outline_modulate = Color(0.05, 0.05, 0.05)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.double_sided = true
	label.no_depth_test = false
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	# Sit the text just in front of the board face, along the sign's facing axis.
	var fwd := Vector3(sin(deg_to_rad(yaw_deg)), 0.0, cos(deg_to_rad(yaw_deg)))
	label.position = pos + Vector3(0.0, 2.05 * scale, 0.0) + fwd * 0.055
	label.rotation_degrees.y = yaw_deg
	add_child(label)


## Small marker post beside the lane, used for the distance ticks.
func _distance_tag(text: String, pos: Vector3, yaw_deg: float) -> void:
	_block(pos + Vector3(0.0, 0.55, 0.0), Vector3(0.08, 1.10, 0.08), C_METAL, false, "metal")
	var plate := _block(pos + Vector3(0.0, 1.18, 0.0), Vector3(0.62, 0.34, 0.05), C_TRIM, false, "metal")
	plate.rotation_degrees.y = yaw_deg
	var label := Label3D.new()
	label.text = text
	label.font_size = 40
	label.pixel_size = 0.0022
	label.outline_size = 12
	label.modulate = Color(1.0, 0.86, 0.45)
	label.outline_modulate = Color(0.06, 0.05, 0.03)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.double_sided = true
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	var fwd := Vector3(sin(deg_to_rad(yaw_deg)), 0.0, cos(deg_to_rad(yaw_deg)))
	label.position = pos + Vector3(0.0, 1.18, 0.0) + fwd * 0.04
	label.rotation_degrees.y = yaw_deg
	add_child(label)


# --- ground / shell --------------------------------------------------------


func _build_ground() -> void:
	_block(Vector3(0, -0.5, 0), Vector3(30, 1, 34), C_FLOOR, true, "grit")
	# Central practice lane: painted edge lines plus the firing line.
	for side in [-1.0, 1.0]:
		_block(Vector3(side * 3.4, 0.006, 0.0), Vector3(0.16, 0.012, 30.0), C_ACCENT, false, "")
	_block(Vector3(0.0, 0.006, FIRE_LINE_Z), Vector3(9.0, 0.012, 0.26), C_ACCENT, false, "")
	# Distance ticks every 5 m along the lane, tagged with a marker post.
	for i in 4:
		var z := FIRE_LINE_Z - 5.0 * float(i + 1)
		_block(Vector3(0.0, 0.006, z), Vector3(6.4, 0.012, 0.10), C_ACCENT, false, "")
		_distance_tag("%d m" % (5 * (i + 1)), Vector3(-4.3, 0.0, z), 0.0)
	# Painted zone aprons so each area reads as its own place.
	_block(Vector3(-8.5, 0.005, 7.6), Vector3(9.4, 0.008, 6.0), C_FLOOR_DARK, false, "concrete")
	_block(Vector3(11.6, 0.005, 4.2), Vector3(6.2, 0.008, 7.0), C_FLOOR_DARK, false, "concrete")
	_block(Vector3(6.5, 0.005, -6.0), Vector3(4.6, 0.008, 8.4), C_FLOOR_DARK, false, "concrete")


## Concrete pad the whole facility stands on, plus the aprons that tell the
## outer zones apart from the inner yard.
func _build_outer_ground() -> void:
	var mid_z := (OUTER_NORTH_Z + OUTER_SOUTH_Z) * 0.5
	var depth := OUTER_SOUTH_Z - OUTER_NORTH_Z
	# Top surface at -0.005: a hair under the yard slab so the two never share a
	# face, but flush enough that nothing in the outer zones floats.
	_block(Vector3(0, -0.505, mid_z), Vector3(OUTER_HALF_X * 2.0, 1.0, depth), C_ASPHALT, true, "grit")
	# North: long range dirt strip.
	_block(Vector3(0, 0.0, -37.5), Vector3(46.0, 0.02, 40.0), C_DIRT, false, "grit")
	# East: street block paving.
	_block(Vector3(22.5, 0.0, 0.0), Vector3(14.0, 0.02, 33.0), C_ASPHALT, false, "concrete")
	# West: parkour apron.
	_block(Vector3(-22.5, 0.0, 0.0), Vector3(14.0, 0.02, 33.0), C_FLOOR_DARK, false, "concrete")
	# South: container yard gravel.
	_block(Vector3(0.0, 0.0, 29.0), Vector3(46.0, 0.02, 25.0), C_DIRT, false, "grit")


func _build_perimeter() -> void:
	# Inner yard walls, built in segments so the four gateways stay open. The
	# stretches the automated probes lean on (west wall at z = 0, north wall at
	# x = 0) are solid.
	var h := 5.0
	var segments := [
		# [center, size]
		[Vector3(1.9, h * 0.5, -17), Vector3(26.2, h, 1.0)],
		[Vector3(-5.5, h * 0.5, 17), Vector3(19.0, h, 1.0)],
		[Vector3(11.5, h * 0.5, 17), Vector3(7.0, h, 1.0)],
		[Vector3(-15, h * 0.5, -15.5), Vector3(1.0, h, 3.0)],
		[Vector3(-15, h * 0.5, 3.5), Vector3(1.0, h, 27.0)],
		[Vector3(15, h * 0.5, -15.5), Vector3(1.0, h, 3.0)],
		[Vector3(15, h * 0.5, 3.5), Vector3(1.0, h, 27.0)],
	]
	for seg: Array in segments:
		var center: Vector3 = seg[0]
		var size: Vector3 = seg[1]
		block_wall(center, size)
		# Wall-top band, kept 2 cm under the cap so it never shares a face with
		# the wall top (that coplanar pair z-fights when seen from above).
		_block(Vector3(center.x, h - 0.14, center.z), Vector3(size.x + 0.06, 0.24, size.z + 0.06), C_ACCENT, false, "")


func block_wall(center: Vector3, size: Vector3) -> Node3D:
	return _block(center, size, C_WALL, true, "brick")


func _build_outer_perimeter() -> void:
	var h := 6.5
	var mid_z := (OUTER_NORTH_Z + OUTER_SOUTH_Z) * 0.5
	var depth := OUTER_SOUTH_Z - OUTER_NORTH_Z
	var width := OUTER_HALF_X * 2.0
	block_wall(Vector3(0, h * 0.5, OUTER_NORTH_Z), Vector3(width, h, 1.0))
	block_wall(Vector3(0, h * 0.5, OUTER_SOUTH_Z), Vector3(width, h, 1.0))
	block_wall(Vector3(-OUTER_HALF_X, h * 0.5, mid_z), Vector3(1.0, h, depth))
	block_wall(Vector3(OUTER_HALF_X, h * 0.5, mid_z), Vector3(1.0, h, depth))
	# Snow-fence style trim along the top, cheap and readable at distance.
	for x in [-OUTER_HALF_X + 0.5, OUTER_HALF_X - 0.5]:
		_block(Vector3(x, h + 0.12, mid_z), Vector3(0.24, 0.24, depth - 1.0), C_RUST, false, "metal")
	for z in [OUTER_NORTH_Z + 0.5, OUTER_SOUTH_Z - 0.5]:
		_block(Vector3(0, h + 0.12, z), Vector3(width - 1.0, 0.24, 0.24), C_RUST, false, "metal")


func _build_structure() -> void:
	# Overhead beams give the open yard a roof line without closing it in.
	for x in [-13.0, -7.8, 7.8, 13.0]:
		var beam := _block(Vector3(x, 4.70, 0.0), Vector3(0.28, 0.32, 33.0), C_METAL, false, "metal")
		_skip_shadow(beam)
	for z in [-16.0, 16.0]:
		var cross := _block(Vector3(0.0, 4.70, z), Vector3(29.0, 0.34, 0.30), C_RUST, false, "metal")
		_skip_shadow(cross)
	# Steel columns under the beams, so the beams do not float.
	for x in [-13.0, -7.8, 7.8, 13.0]:
		for z in [-12.0, 12.0]:
			_block(Vector3(x, 2.35, z), Vector3(0.34, 4.70, 0.34), C_METAL, false, "metal")
	# Skirt band and cornice around the courtyard walls.
	for z in [-16.5, 16.5]:
		_block(Vector3(0.0, 0.30, z), Vector3(30.0, 0.60, 0.12), C_TRIM, false, "concrete")
		_block(Vector3(0.0, 4.78, z), Vector3(30.0, 0.26, 0.16), C_TRIM, false, "concrete")
	for x in [-14.5, 14.5]:
		_block(Vector3(x, 0.30, 0.0), Vector3(0.12, 0.60, 33.0), C_TRIM, false, "concrete")
		_block(Vector3(x, 4.78, 0.0), Vector3(0.16, 0.26, 33.0), C_TRIM, false, "concrete")


## Decorative overhead geometry should not throw long shadows across the play area.
func _skip_shadow(node: Node3D) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- zone: shooting range (north) ------------------------------------------


func _build_range() -> void:
	_block(Vector3(0, 1.6, RANGE_WALL_Z), Vector3(22, 3.2, 0.4), C_WALL_DARK, true, "concrete")
	_block(Vector3(0, 3.35, RANGE_WALL_Z), Vector3(22, 0.3, 0.5), C_ACCENT, false, "")
	for i in 6:
		_block(Vector3(-8.0 + i * 3.2, 2.25, RANGE_WALL_Z + 0.22), Vector3(2.0, 0.5, 0.06), C_GLASS, false, "metal")
	# Sandbag parapet in front of the back wall.
	for row in 2:
		for i in 11:
			var x := -7.5 + float(i) * 1.5 + (0.75 if row == 1 else 0.0)
			if row == 1 and i == 10:
				continue
			var sand := C_SAND.lightened(0.10 if (i + row) % 3 == 0 else 0.0)
			if (i + row) % 4 == 2:
				sand = C_SAND.darkened(0.08)
			_block(Vector3(x, 0.24 + float(row) * 0.46, -14.9), Vector3(1.44, 0.44, 0.72), sand, true, "planks")
	# Shooting benches either side of the lane, clear of the central walkway.
	for x in [-6.6, 6.6]:
		_block(Vector3(x, 0.42, FIRE_LINE_Z + 0.5), Vector3(3.0, 0.14, 0.70), C_CRATE, true, "planks")
		_block(Vector3(x, 0.20, FIRE_LINE_Z + 0.5), Vector3(0.30, 0.40, 0.60), C_TRIM, false, "metal")
	# Hazard chevrons on the range wall.
	for i in 5:
		for side in [-1.0, 1.0]:
			var col := C_ACCENT if i % 2 == 0 else C_TRIM
			_block(Vector3(side * (9.0 + float(i) * 0.34), 0.30, RANGE_WALL_Z + 0.28), Vector3(0.30, 0.60, 0.10), col, false, "")


# --- zone: movement course (south-west) ------------------------------------


func _build_movement_course() -> void:
	# Three vault walls with rising heights: hop, then clear with a jump.
	# All three stay under the 0.87 m jump apex so every one is passable.
	var heights := [0.50, 0.65, 0.78]
	for i in 3:
		var z := 6.6 + float(i) * 2.0
		_block(Vector3(-8.6, float(heights[i]) * 0.5, z), Vector3(5.4, heights[i], 0.55), C_WALL_DARK, true, "concrete")
		_block(Vector3(-8.6, heights[i] + 0.03, z), Vector3(5.4, 0.06, 0.62), C_ACCENT, false, "")
	# Stepping platforms: 0.8 m apart, rising to a 1.6 m deck you have to jump to.
	var pads := [
		{"pos": Vector3(-12.4, 0.0, 4.6), "h": 0.45, "s": 1.6},
		{"pos": Vector3(-11.0, 0.0, 3.1), "h": 0.85, "s": 1.5},
		{"pos": Vector3(-9.6, 0.0, 4.4), "h": 1.25, "s": 1.4},
		{"pos": Vector3(-8.2, 0.0, 3.0), "h": 1.60, "s": 1.8},
	]
	for pad: Dictionary in pads:
		var p: Vector3 = pad["pos"]
		var h: float = pad["h"]
		var s: float = pad["s"]
		_block(p + Vector3(0.0, h * 0.5, 0.0), Vector3(s, h, s), C_FLOOR_DARK, true, "concrete")
		_block(p + Vector3(0.0, h + 0.02, 0.0), Vector3(s + 0.06, 0.05, s + 0.06), C_ACCENT, false, "")
	# A 1.0 m gap between the two decks, so a sprint jump is required.
	_block(Vector3(-5.4, 0.80, 2.2), Vector3(1.8, 1.60, 1.8), C_METAL, true, "metal")
	_block(Vector3(-5.4, 1.63, 2.2), Vector3(1.9, 0.06, 1.9), C_ACCENT, false, "")
	# Balance beam on short posts, so it does not read as a floating plank.
	_block(Vector3(-12.2, 0.30, 1.0), Vector3(4.4, 0.22, 0.46), C_CRATE, true, "planks")
	_block(Vector3(-12.2, 0.33, 1.0), Vector3(4.4, 0.02, 0.30), C_ACCENT, false, "")
	for dx in [-2.0, 0.0, 2.0]:
		_block(Vector3(-12.2 + dx, 0.13, 1.0), Vector3(0.22, 0.26, 0.34), C_TRIM, false, "metal")


# --- zone: slide lane (east-north) -----------------------------------------


func _build_slide_lane() -> void:
	# A long low corridor: standing is impossible (1.30 m clearance), crouching
	# fits but sliding is the fast way through.
	var x := 6.5
	_block(Vector3(x, 1.55, -6.2), Vector3(4.2, 0.50, 0.42), C_METAL, true, "metal")
	_block(Vector3(x, 1.29, -6.2), Vector3(4.2, 0.06, 0.46), C_ACCENT, false, "")
	# Corridor walls.
	for side in [-1.0, 1.0]:
		_block(Vector3(x + side * 2.1, 1.30, -6.2), Vector3(0.4, 2.60, 8.4), C_WALL, true, "brick")
	# Entry / exit markings.
	_block(Vector3(x, 0.006, -1.6), Vector3(4.2, 0.012, 0.5), C_ACCENT, false, "")
	_block(Vector3(x, 0.006, -10.4), Vector3(4.2, 0.012, 0.5), C_ACCENT, false, "")


# --- zone: CQB room (east-mid) ---------------------------------------------


func _build_cqb() -> void:
	var cx := 11.6
	var cz := 4.2
	# Outer shell: back wall, two side walls, and a front wall with a doorway.
	_block(Vector3(cx, 1.40, cz - 3.2), Vector3(6.0, 2.80, 0.36), C_WALL, true, "brick")
	_block(Vector3(cx - 3.0, 1.40, cz), Vector3(0.36, 2.80, 6.4), C_WALL, true, "brick")
	_block(Vector3(cx + 3.0, 1.40, cz), Vector3(0.36, 2.80, 6.4), C_WALL, true, "brick")
	_block(Vector3(cx - 2.0, 1.40, cz + 3.2), Vector3(2.0, 2.80, 0.36), C_WALL, true, "brick")
	_block(Vector3(cx + 2.0, 1.40, cz + 3.2), Vector3(2.0, 2.80, 0.36), C_WALL, true, "brick")
	_block(Vector3(cx, 2.35, cz + 3.2), Vector3(2.0, 0.90, 0.36), C_WALL, true, "brick")
	# Interior divider with a doorway offset to one side: lean practice.
	_block(Vector3(cx + 1.1, 1.40, cz), Vector3(0.36, 2.80, 3.2), C_WALL_DARK, true, "concrete")
	_block(Vector3(cx - 1.4, 1.40, cz), Vector3(0.36, 2.80, 2.0), C_WALL_DARK, true, "concrete")
	# Roof.
	_block(Vector3(cx, 2.86, cz), Vector3(6.4, 0.16, 6.8), C_FLOOR_DARK, true, "concrete")
	# Cover inside and out.
	_block(Vector3(cx - 1.6, 0.45, cz - 2.2), Vector3(1.6, 0.90, 0.7), C_METAL, true, "metal")
	_block(Vector3(cx + 2.0, 0.55, cz - 1.6), Vector3(1.2, 1.10, 1.2), C_CRATE, true, "planks")
	_crate(Vector3(cx - 2.0, 0.5, cz + 1.9), C_CRATE)
	# Hazard stripes beside the doorway.
	for side in [-1.0, 1.0]:
		for i in 3:
			var col := C_ACCENT if i % 2 == 0 else C_TRIM
			_block(Vector3(cx - 1.0 + side * 1.05, 0.15 + float(i) * 0.30, cz + 3.02), Vector3(0.12, 0.30, 0.08), col, false, "")
	# Working lights inside: the roof would otherwise leave the room pitch black.
	for z in [cz - 1.6, cz + 1.6]:
		_block(Vector3(cx, 2.70, z), Vector3(0.60, 0.10, 0.24), C_GLASS, false, "metal")
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(cx, 2.55, z)
		lamp.light_color = Color(1.0, 0.86, 0.62)
		lamp.light_energy = 2.2
		lamp.omni_range = 6.0
		lamp.shadow_enabled = false
		add_child(lamp)
	# A window slot on the west wall lets daylight in from outside.
	for z in [cz - 2.0, cz + 1.4]:
		_block(Vector3(cx - 3.0, 1.95, z), Vector3(0.40, 0.60, 1.30), C_GLASS, false, "metal")


# --- zone: sniper tower (west-north) ---------------------------------------


func _build_tower() -> void:
	var base := Vector3(-11.6, 0.0, -4.6)
	# Legs and deck.
	for dx in [-1.3, 1.3]:
		for dz in [-1.3, 1.3]:
			_block(base + Vector3(dx, 2.0, dz), Vector3(0.28, 4.0, 0.28), C_METAL, true, "metal")
	_block(base + Vector3(0.0, 4.05, 0.0), Vector3(3.4, 0.22, 3.4), C_FLOOR_DARK, true, "concrete")
	var deck_trim := _block(base + Vector3(0.0, 4.20, 0.0), Vector3(3.5, 0.06, 3.5), C_ACCENT, false, "")
	_skip_shadow(deck_trim)
	# Railings on three sides, the north side left open to shoot through.
	for dx in [-1.55, 1.55]:
		var rail := _block(base + Vector3(dx, 4.70, 0.0), Vector3(0.10, 1.20, 3.5), C_METAL, false, "metal")
		_skip_shadow(rail)
	var back_rail := _block(base + Vector3(0.0, 4.70, 1.55), Vector3(3.5, 1.20, 0.10), C_METAL, false, "metal")
	_skip_shadow(back_rail)
	# Knocked-out parapet on the firing side: two blocks with a gap in the middle.
	for dx in [-1.1, 1.1]:
		_block(base + Vector3(dx, 4.45, -1.55), Vector3(1.0, 0.70, 0.10), C_METAL, true, "metal")
	# Ramp up to the deck. A capsule controller cannot climb a vertical riser
	# (the contact normal is horizontal, so it just stops), which is what used to
	# strand the player at the foot of the stairs; a 38 degree slab walks fine.
	var ramp := _block(Vector3(-7.25, 1.89, -2.2), Vector3(6.74, 0.30, 1.5), C_FLOOR_DARK, true, "concrete")
	ramp.rotation.z = deg_to_rad(-38.1)
	var walk_strip := _block(Vector3(-7.25, 2.05, -2.2), Vector3(6.70, 0.06, 0.46), C_ACCENT, false, "")
	walk_strip.rotation.z = deg_to_rad(-38.1)
	_skip_shadow(walk_strip)
	# Side kerbs so the ramp reads as built, not as a tilted box.
	for dz in [-0.78, 0.78]:
		var kerb := _block(Vector3(-7.25, 2.42, -2.2 + dz), Vector3(6.74, 0.14, 0.10), C_METAL, false, "metal")
		kerb.rotation.z = deg_to_rad(-38.1)
		_skip_shadow(kerb)


# --- zone: crawl tunnel (south-east) ---------------------------------------


func _build_crawl_tunnel() -> void:
	var x := 6.6
	var z := 11.6
	# Two side walls and a roof 1.30 m up: only crouching fits.
	for side in [-1.0, 1.0]:
		_block(Vector3(x + side * 1.5, 1.00, z), Vector3(0.42, 2.00, 5.0), C_WALL, true, "brick")
	_block(Vector3(x, 1.62, z), Vector3(3.4, 0.44, 5.0), C_WALL_DARK, true, "concrete")
	_block(Vector3(x, 1.38, z), Vector3(3.0, 0.06, 5.0), C_TRIM, false, "metal")
	# Sandbags capping both mouths.
	for side in [-1.0, 1.0]:
		for i in 4:
			_block(Vector3(x - 1.2 + float(i) * 0.8, 0.24, z + side * 2.7), Vector3(0.78, 0.48, 0.5), C_SAND, false, "planks")


# --- decorative props ------------------------------------------------------


func _build_props() -> void:
	for z in [1.2, -3.6]:
		_block(Vector3(-8.5, 2.5, z), Vector3(0.9, 5, 0.9), C_WALL_DARK, true, "concrete")
	for x in [8.5, 13.0]:
		_block(Vector3(x, 2.5, -12.0), Vector3(0.9, 5, 0.9), C_WALL_DARK, true, "concrete")
	var stacks := [
		Vector3(-4.6, 0.0, -2.6), Vector3(-3.5, 0.0, -2.6), Vector3(-4.6, 1.0, -2.6),
		Vector3(4.6, 0.0, 1.8), Vector3(5.7, 0.0, 1.8),
		Vector3(-7.0, 0.0, -12.6), Vector3(4.2, 0.0, -13.4), Vector3(4.2, 1.0, -13.4),
		Vector3(12.6, 0.0, -3.2), Vector3(12.6, 1.0, -3.2),
	]
	for c: Vector3 in stacks:
		var col := C_CRATE_LID if fmod(c.y, 2.0) > 0.5 else C_CRATE
		_crate(c + Vector3(0, 0.5, 0), col)
	# Fuel drums.
	for spot: Vector3 in [Vector3(-3.4, 0.0, 6.2), Vector3(-2.6, 0.0, 6.9), Vector3(4.2, 0.0, 6.4)]:
		_block(spot + Vector3(0, 0.46, 0), Vector3(0.64, 0.92, 0.64), C_RUST, true, "metal")
		_block(spot + Vector3(0, 0.62, 0), Vector3(0.70, 0.10, 0.70), C_ACCENT, false, "metal")
		_block(spot + Vector3(0, 0.22, 0), Vector3(0.68, 0.06, 0.68), C_TRIM, false, "metal")
		_block(spot + Vector3(0, 0.94, 0), Vector3(0.56, 0.06, 0.56), C_TRIM, false, "metal")


func _build_detail() -> void:
	# Pipes and downpipes on the range wall.
	_block(Vector3(0.0, 3.90, -16.30), Vector3(26.0, 0.18, 0.18), C_RUST, false, "metal")
	_block(Vector3(0.0, 3.40, -16.32), Vector3(26.0, 0.12, 0.12), C_METAL, false, "metal")
	for x in [-11.0, -3.5, 4.0, 11.5]:
		_block(Vector3(x, 2.00, -16.32), Vector3(0.16, 4.00, 0.16), C_RUST, false, "metal")
	# Wall vents on the left and right walls.
	for z in [-9.0, 2.0, 13.0]:
		_block(Vector3(-14.36, 3.30, z), Vector3(0.10, 1.10, 1.60), C_TRIM, false, "metal")
		_block(Vector3(-14.30, 3.30, z), Vector3(0.06, 0.80, 1.20), C_GLASS, false, "metal")
	for z in [-8.0, 8.0]:
		_block(Vector3(14.36, 3.30, z), Vector3(0.10, 1.10, 1.60), C_TRIM, false, "metal")
		_block(Vector3(14.30, 3.30, z), Vector3(0.06, 0.80, 1.20), C_GLASS, false, "metal")
	# Spawn plaza: painted chevrons pointing at the range.
	for i in 3:
		_block(Vector3(0.0, 0.006, 14.2 - float(i) * 0.55), Vector3(1.6 - float(i) * 0.42, 0.01, 0.20), C_ACCENT, false, "")
	# Concrete pads under the crate clusters.
	for c: Vector3 in [Vector3(-4.0, 0.0, -2.6), Vector3(5.1, 0.0, 1.8)]:
		_block(c + Vector3(0.0, 0.008, 0.0), Vector3(4.2, 0.02, 3.0), C_FLOOR_DARK, false, "concrete")


func _build_signs() -> void:
	_sign("射击区", "RANGE 5-20 m", Vector3(-5.4, 0.0, 10.4), 0.0)
	_sign("移动区", "MOVEMENT", Vector3(-12.6, 0.0, 7.6), 90.0)
	_sign("低姿通道", "CROUCH / SLIDE", Vector3(10.4, 0.0, -1.8), 0.0)
	_sign("近身房", "CQB", Vector3(13.6, 0.0, 8.2), 0.0)
	_sign("狙击台", "SNIPER TOWER", Vector3(-8.6, 0.0, 0.6), 90.0)
	_sign("蹲行隧道", "CROUCH", Vector3(6.6, 0.0, 14.9), 0.0)
	_sign("训练场", "BLOCKFALL", Vector3(0.0, 0.0, 15.9), 180.0)
	# Outer ring.
	_sign("远距靶场", "LONG RANGE 10-30 m", Vector3(-6.6, 0.0, -19.4), 0.0)
	_sign("街区", "STREET", Vector3(16.6, 0.0, -9.6), 270.0)
	_sign("垂直区", "PARKOUR", Vector3(-16.6, 0.0, -9.6), 90.0)
	_sign("集装箱场", "CONTAINERS", Vector3(2.8, 0.0, 19.6), 180.0)


func _build_targets() -> void:
	var spots := [
		Vector3(-2.0, 0.0, -13.0),
		Vector3(1.5, 0.0, -13.5),
		Vector3(4.5, 0.0, -12.5),
		Vector3(-6.5, 0.0, -14.0),
		Vector3(9.0, 0.0, -10.0),
		Vector3(-4.0, 2.0, -4.0),
		Vector3(11.6, 0.0, 2.6),
		Vector3(12.8, 0.0, 5.4),
		# Long-range field: 24 / 32 / 40 m out from the raised firing deck.
		Vector3(0.0, 0.0, -42.0),
		Vector3(-7.0, 0.0, -38.0),
		Vector3(7.5, 0.0, -34.5),
		Vector3(-2.0, 1.4, -48.0),
		# Street block and container yard.
		Vector3(22.5, 0.0, -1.0),
		Vector3(26.0, 0.0, 6.0),
		Vector3(-6.0, 0.0, 26.0),
		Vector3(6.5, 0.0, 32.0),
	]
	for spot: Vector3 in spots:
		var t := Target.new()
		t.position = spot
		add_child(t)
		targets.append(t)

# --- outer ring: long-range field (north) ----------------------------------


func _build_long_range() -> void:
	# Raised firing deck 0.35 m up: a curb the controller steps onto.
	_block(Vector3(0, 0.175, -20.0), Vector3(24.0, 0.35, 3.2), C_FLOOR_DARK, true, "concrete")
	_block(Vector3(0, 0.36, -21.62), Vector3(24.0, 0.06, 0.30), C_ACCENT, false, "")
	_block(Vector3(0, 0.36, -18.40), Vector3(24.0, 0.06, 0.30), C_ACCENT, false, "")
	# Shooting bench along the front edge.
	_block(Vector3(0, 0.78, -21.95), Vector3(23.0, 0.14, 0.68), C_METAL, true, "metal")
	for x in [-11.0, -5.5, 0.0, 5.5, 11.0]:
		_block(Vector3(x, 0.47, -21.95), Vector3(0.16, 0.62, 0.16), C_TRIM, false, "metal")
	# Lane walls keep the eye on the targets.
	for x in [-23.0, 23.0]:
		_block(Vector3(x, 1.20, -37.5), Vector3(0.60, 2.40, 40.0), C_WALL_DARK, true, "concrete")
		for z in [-26.0, -34.0, -42.0, -50.0]:
			_block(Vector3(x, 1.44, z), Vector3(0.72, 0.24, 0.72), C_ACCENT, false, "")
	# Backstop berm.
	_block(Vector3(0, 0.95, -55.0), Vector3(46.0, 1.90, 3.0), C_DIRT, true, "grit")
	_block(Vector3(0, 1.98, -55.0), Vector3(46.0, 0.16, 3.0), C_SAND, false, "grit")
	# Distance markers: measured from the deck front edge (z = -21.6).
	for i in 3:
		var z := -21.6 - 10.0 * float(i + 1)
		_block(Vector3(0, 0.006, z), Vector3(40.0, 0.012, 0.12), C_ACCENT, false, "")
		_distance_tag("%d m" % (10 * (i + 1)), Vector3(-9.4, 0.0, z), 0.0)
	# Wind flags: pole plus a small pennant, no collision.
	for z in [-25.0, -33.0, -41.0, -49.0]:
		_block(Vector3(-18.0, 1.60, z), Vector3(0.10, 3.20, 0.10), C_TRIM, false, "metal")
		_block(Vector3(-17.55, 2.86, z), Vector3(0.90, 0.34, 0.05), C_PAINT_RED, false, "")
	# Sandbag nest to shoot from, off to one side.
	for i in 7:
		_block(Vector3(14.0 + float(i % 2) * 0.42, 0.22 + float(i / 2) * 0.36, -19.6), Vector3(0.62, 0.34, 0.40), C_SAND, true, "brick")


# --- outer ring: street block (east) ---------------------------------------


func _build_street() -> void:
	# Two solid buildings with dressed facades; the alley between them is the
	# point of the zone (lean around corners, shoot down a covered lane).
	_street_building(Vector3(23.0, 0.0, -7.0), Vector3(11.0, 7.0, 9.0), 3)
	_street_building(Vector3(23.0, 0.0, 9.0), Vector3(11.0, 5.5, 9.0), 2)
	# Alley floor and its overhead cable.
	_block(Vector3(21.0, 0.005, 1.0), Vector3(9.0, 0.02, 4.4), C_FLOOR_DARK, false, "concrete")
	_block(Vector3(21.0, 6.20, 1.0), Vector3(0.06, 0.06, 9.0), C_TRIM, false, "metal")
	# Barricades and clutter in the courtyard.
	for i in 5:
		_block(Vector3(17.6 + float(i) * 0.0, 0.22 + float(i % 2) * 0.36, 3.4 + float(i) * 0.9), Vector3(1.9, 0.34, 0.40), C_SAND, true, "brick")
	_crate(Vector3(27.4, 0.5, 3.2), C_CRATE)
	_crate(Vector3(27.4, 1.5, 3.2), C_CRATE_LID)
	_crate(Vector3(18.2, 0.5, 11.8), C_CRATE)
	# Street lamps.
	for z in [-11.0, 12.0]:
		_block(Vector3(16.4, 2.20, z), Vector3(0.16, 4.40, 0.16), C_TRIM, true, "metal")
		_block(Vector3(17.1, 4.34, z), Vector3(1.30, 0.12, 0.24), C_TRIM, false, "metal")
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(17.6, 4.20, z)
		lamp.light_energy = 1.6
		lamp.omni_range = 9.0
		lamp.light_color = Color(1.0, 0.86, 0.62)
		add_child(lamp)


## Solid block building: base slab, four facade faces with window rows, a door
## recess and rooftop clutter.
func _street_building(center: Vector3, size: Vector3, floors: int) -> void:
	_block(center + Vector3(0, size.y * 0.5, 0), size, C_WALL, true, "brick")
	# Plinth and cornice.
	_block(center + Vector3(0, 0.30, 0), size + Vector3(0.30, 0.60, 0.30), C_WALL_DARK, true, "concrete")
	_block(center + Vector3(0, size.y - 0.20, 0), size + Vector3(0.40, 0.40, 0.40), C_WALL_DARK, false, "concrete")
	# Door recess on the west face (facing the yard) and on the alley side.
	for face in [-1.0, 1.0]:
		var z_off: float = size.z * 0.5 * face
		_block(center + Vector3(0, 1.10, z_off + 0.06 * face), Vector3(1.60, 2.20, 0.14), C_TRIM, false, "metal")
		_block(center + Vector3(0, 2.24, z_off + 0.20 * face), Vector3(2.00, 0.12, 0.40), C_METAL, false, "metal")
	# Window rows on the long faces, north and south.
	for floor in floors:
		var y := 1.90 + 2.10 * float(floor)
		for i in 3:
			var x := -size.x * 0.30 + float(i) * size.x * 0.30
			for side in [-1.0, 1.0]:
				var x_off: float = size.x * 0.5 * side
				_block(center + Vector3(x_off + 0.04 * side, y, x), Vector3(0.10, 1.10, 1.30), C_TRIM, false, "metal")
				_block(center + Vector3(x_off + 0.09 * side, y, x), Vector3(0.05, 0.88, 1.08), C_GLASS, false, "metal")
				_block(center + Vector3(x_off + 0.14 * side, y - 0.60, x), Vector3(0.16, 0.10, 1.40), C_METAL, false, "metal")
	# Rooftop clutter.
	_block(center + Vector3(size.x * 0.22, size.y + 0.55, size.z * 0.18), Vector3(1.30, 1.10, 1.30), C_METAL, false, "metal")
	_block(center + Vector3(-size.x * 0.26, size.y + 0.40, -size.z * 0.20), Vector3(0.90, 0.80, 0.90), C_TRIM, false, "metal")


# --- outer ring: vertical parkour band (west) ------------------------------


func _build_parkour() -> void:
	# Ramp up to the first deck, then a rising line of platforms with gaps that
	# need a jump, finishing on a catwalk above the yard wall.
	var ramp := _block(Vector3(-19.4, 0.85, 10.2), Vector3(5.0, 0.30, 2.0), C_FLOOR_DARK, true, "concrete")
	ramp.rotation.z = deg_to_rad(-19.0)
	_block(Vector3(-20.0, 1.70, 8.0), Vector3(3.2, 0.20, 3.2), C_FLOOR_DARK, true, "concrete")
	for dx in [-1.30, 1.30]:
		for dz in [-1.30, 1.30]:
			_block(Vector3(-20.0 + dx, 0.80, 8.0 + dz), Vector3(0.22, 1.60, 0.22), C_TRIM, true, "metal")
	var legs := [Vector3(-22.6, 2.60, 6.2), Vector3(-25.0, 3.40, 4.4), Vector3(-22.4, 4.20, 2.4), Vector3(-25.2, 5.00, 0.4)]
	for leg: Vector3 in legs:
		var size := 2.6
		_block(leg - Vector3(0, leg.y * 0.5, 0), Vector3(size, leg.y, size), C_METAL, true, "metal")
		_block(Vector3(leg.x, leg.y + 0.04, leg.z), Vector3(size + 0.10, 0.08, size + 0.10), C_ACCENT, false, "")
	# Catwalk at 5.4 m along the west wall, with a 1.8 m gap to jump.
	for seg in [[Vector3(-26.6, 5.30, -4.6), 11.0], [Vector3(-26.6, 5.30, -15.4), 8.0]]:
		var c: Vector3 = seg[0]
		var len: float = seg[1]
		_block(c, Vector3(3.0, 0.20, len), C_METAL, true, "metal")
		_block(c + Vector3(0, 0.14, 0), Vector3(3.1, 0.06, len), C_ACCENT, false, "")
		for dz in [-len * 0.5 + 0.6, len * 0.5 - 0.6]:
			var post_top := c.y - 0.10
			_block(Vector3(c.x - 1.45, post_top * 0.5, dz), Vector3(0.20, post_top, 0.20), C_TRIM, true, "metal")
	# Rail on the outer edge only, so the inner edge stays jumpable.
	_block(Vector3(-28.0, 6.30, -10.0), Vector3(0.10, 1.60, 22.0), C_METAL, false, "metal")
	# Landing pad under the gap for players who miss.
	_block(Vector3(-26.6, 2.10, -10.0), Vector3(4.0, 0.20, 4.0), C_FLOOR_DARK, true, "concrete")
	# Vault boxes at ground level: a second approach to the course.
	for i in 3:
		var h := 0.5 + 0.2 * float(i)
		_block(Vector3(-17.6, h * 0.5, -2.0 - 2.2 * float(i)), Vector3(2.4, h, 0.6), C_WALL_DARK, true, "concrete")


# --- outer ring: container yard (south) ------------------------------------


func _build_container_yard() -> void:
	var rows := [-12.0, -4.0, 4.0, 12.0]
	var zs := [23.0, 28.6, 34.2]
	for i in rows.size():
		for j in zs.size():
			var x: float = rows[i]
			var z: float = zs[j]
			# Every third slot stays empty so the yard has corridors.
			if (i + j) % 3 == 0:
				continue
			var col: Color = [C_CONTAINER_A, C_CONTAINER_B, C_CONTAINER_C][(i + j) % 3]
			_container(Vector3(x, 1.30, z), Vector3(6.0, 2.60, 2.60), col, 0.0)
			if (i + j) % 4 == 1:
				_container(Vector3(x, 3.90, z), Vector3(6.0, 2.60, 2.60), col, 0.0)
			# Angled pair, to break the grid up.
			if i == 2 and j == 0:
				_container(Vector3(x + 5.6, 1.30, z - 2.2), Vector3(6.0, 2.60, 2.60), C_CONTAINER_B, 18.0)
	# Site shack and clutter.
	_block(Vector3(18.5, 1.40, 33.0), Vector3(6.0, 2.80, 4.0), C_WALL_DARK, true, "metal")
	_block(Vector3(18.5, 2.90, 33.0), Vector3(6.4, 0.24, 4.4), C_METAL, false, "metal")
	_block(Vector3(15.8, 1.10, 33.0), Vector3(0.12, 2.00, 1.00), C_TRIM, false, "metal")
	for i in 6:
		var x := -20.0 + float(i) * 1.5
		_block(Vector3(x, 0.55, 19.0), Vector3(1.0, 1.10, 1.0), C_RUST, true, "metal")
		_block(Vector3(x, 1.12, 19.0), Vector3(1.06, 0.10, 1.06), C_ACCENT, false, "")
	for spot in [Vector3(-17.5, 0.5, 36.5), Vector3(2.5, 0.5, 36.5), Vector3(9.5, 0.5, 20.5)]:
		_crate(spot, C_CRATE)


## Shipping container: shell plus corner posts, door bars and a top rail.
func _container(center: Vector3, size: Vector3, col: Color, yaw_deg: float) -> void:
	var root := _block(center, size, col, true, "metal")
	root.rotation_degrees.y = yaw_deg
	var half := size * 0.5
	var local := [
		# corner posts
		[Vector3(half.x, 0, half.z), Vector3(0.14, size.y, 0.14)],
		[Vector3(-half.x, 0, half.z), Vector3(0.14, size.y, 0.14)],
		[Vector3(half.x, 0, -half.z), Vector3(0.14, size.y, 0.14)],
		[Vector3(-half.x, 0, -half.z), Vector3(0.14, size.y, 0.14)],
		# top and bottom rails
		[Vector3(0, half.y, 0), Vector3(size.x, 0.14, size.z)],
		[Vector3(0, -half.y, 0), Vector3(size.x, 0.14, size.z)],
	]
	for part: Array in local:
		var off: Vector3 = part[0]
		var psize: Vector3 = part[1]
		# Offsets are in the container's local frame, so they have to be turned
		# with it — otherwise the posts and rails drift off the tilted boxes.
		var turned := off.rotated(Vector3.UP, deg_to_rad(yaw_deg))
		var node := _block(center + turned, psize, C_TRIM, false, "metal")
		node.rotation_degrees.y = yaw_deg


# --- yard gateways ---------------------------------------------------------


func _build_gates() -> void:
	# Openings were left in _build_perimeter(); this dresses them.
	var gates := [
		[Vector3(-12.9, 0, -17), 3.4, 0.0],   # north, to the long range
		[Vector3(6.0, 0, 17), 4.0, 0.0],      # south, to the container yard
		[Vector3(-15, 0, -12), 4.0, 90.0],    # west, to parkour
		[Vector3(15, 0, -12), 4.0, 90.0],     # east, to the street
	]
	for gate: Array in gates:
		var pos: Vector3 = gate[0]
		var width: float = gate[1]
		var yaw: float = gate[2]
		var side := Vector3(cos(deg_to_rad(yaw)), 0.0, -sin(deg_to_rad(yaw)))
		for sign_dir in [-1.0, 1.0]:
			var pillar := _block(pos + side * (width * 0.5 + 0.22) * sign_dir + Vector3(0, 2.45, 0), Vector3(0.44, 4.90, 0.44), C_TRIM, true, "metal")
			pillar.rotation_degrees.y = yaw
			var cap := _block(pos + side * (width * 0.5 + 0.22) * sign_dir + Vector3(0, 4.98, 0), Vector3(0.56, 0.16, 0.56), C_ACCENT, false, "metal")
			cap.rotation_degrees.y = yaw
		var lintel := _block(pos + Vector3(0, 4.55, 0), Vector3(width + 1.0, 0.40, 0.40), C_METAL, false, "metal")
		lintel.rotation_degrees.y = yaw
		var lamp := OmniLight3D.new()
		lamp.position = pos + Vector3(0, 4.20, 0)
		lamp.light_energy = 1.4
		lamp.omni_range = 7.0
		lamp.light_color = Color(1.0, 0.88, 0.66)
		add_child(lamp)
