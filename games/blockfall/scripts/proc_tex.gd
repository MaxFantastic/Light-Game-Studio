class_name ProcTex
extends RefCounted
## Generates 32x32 pixel-art textures at runtime so the blockout already
## reads as a low-res pixel texture instead of flat colours.

const SIZE := 32

static var _cache: Dictionary = {}


static func get_texture(kind: String) -> ImageTexture:
	if _cache.has(kind):
		return _cache[kind]
	var img: Image
	match kind:
		"brick":
			img = _brick(11)
		"planks":
			img = _planks(23)
		"metal":
			img = _metal(37)
		"grit":
			img = _grit(41)
		"camo":
			img = _camo(53)
		_:
			img = _concrete(7)
	var tex := ImageTexture.create_from_image(img)
	_cache[kind] = tex
	return tex


static func flash_texture() -> ImageTexture:
	if _cache.has("__flash"):
		return _cache["__flash"]
	var size := 64
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var c := (size - 1) * 0.5
	for y in size:
		for x in size:
			var dx := (x - c) / c
			var dy := (y - c) / c
			var r := sqrt(dx * dx + dy * dy)
			var ang := atan2(dy, dx)
			var star := pow(absf(cos(ang * 2.0)), 6.0) * 0.50 + pow(absf(cos(ang)), 10.0) * 0.30
			var a := clampf(1.0 - r / (0.30 + star), 0.0, 1.0)
			a = pow(a, 1.7)
			img.set_pixel(x, y, Color(1.0, 0.93, 0.74, a))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache["__flash"] = tex
	return tex


static func flame_texture() -> ImageTexture:
	if _cache.has("__flame"):
		return _cache["__flame"]
	var size := 32
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7717
	for y in size:
		for x in size:
			var u := (float(x) - (size - 1) * 0.5) / (size * 0.5)
			var v := float(y) / float(size - 1)
			# A tongue of fire: wide and hot at the bottom, pinched and cool at the top.
			var half_width := 0.85 * (1.0 - pow(v, 1.6)) + 0.06
			var edge := clampf(1.0 - absf(u) / maxf(0.001, half_width), 0.0, 1.0)
			var body := pow(edge, 1.35) * (1.25 - v)
			# Fade every edge to zero: without this the quad's rectangle shows as
			# a hard-edged translucent slab instead of a flame.
			body *= clampf(v / 0.16, 0.0, 1.0) * clampf((1.0 - v) / 0.42, 0.0, 1.0)
			body += rng.randf_range(-0.10, 0.10)
			var a := clampf(body, 0.0, 1.0)
			a = pow(a, 1.25)
			var heat := clampf(1.15 - v * 1.25, 0.0, 1.0)
			var col := Color(1.0, 0.36 + 0.52 * heat, 0.10 + 0.62 * heat * heat, a)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache["__flame"] = tex
	return tex


## Soft round blob used by muzzle smoke and embers.
static func smoke_texture() -> ImageTexture:
	if _cache.has("__smoke"):
		return _cache["__smoke"]
	var size := 16
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var c := (size - 1) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x - c, y - c).length() / c
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = pow(a, 1.6)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache["__smoke"] = tex
	return tex


static func hole_texture() -> ImageTexture:
	if _cache.has("__hole"):
		return _cache["__hole"]
	var size := 16
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var c := (size - 1) * 0.5
	for y in size:
		for x in size:
			var dx := (x - c) / c
			var dy := (y - c) / c
			var r := sqrt(dx * dx + dy * dy)
			# Ragged rim so the hole does not read as a perfect circle.
			var rim := 0.62 + rng.randf_range(-0.10, 0.10)
			var col := Color(0.05, 0.05, 0.06, 1.0)
			var a := 1.0
			if r > rim:
				a = 0.0
			elif r > 0.34:
				var dust := 1.0 - (r - 0.34) / maxf(rim - 0.34, 0.01)
				col = Color(0.26, 0.24, 0.21, 1.0).lerp(Color(0.05, 0.05, 0.06, 1.0), dust)
				a = 0.92 * dust
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache["__hole"] = tex
	return tex


## Four-tone pixel camo: coarse blobs plus single-pixel speckle on the borders.
static func _camo(seed_value: int) -> Image:
	var img := _new_image()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tones := [0.62, 0.84, 1.04, 1.18]
	for y in SIZE:
		for x in SIZE:
			var cell_x := floori(float(x) / 5.0)
			var cell_y := floori(float(y) / 5.0)
			var pick := absi((cell_x * 7 + cell_y * 13 + (x * 3) % 5) % 4)
			if rng.randf() < 0.16:
				pick = rng.randi_range(0, 3)
			img.set_pixel(x, y, _mul(tones[pick] + rng.randf_range(-0.03, 0.03)))
	return _finish(img)


## Tiny stencil plate: a barcode plus a "7" so the receiver has a marking.
static func stencil_texture() -> ImageTexture:
	if _cache.has("__stencil"):
		return _cache["__stencil"]
	var w := 64
	var h := 16
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var bg := Color(0.10, 0.11, 0.12, 1.0)
	var ink := Color(0.88, 0.86, 0.76, 1.0)
	for y in h:
		for x in w:
			img.set_pixel(x, y, bg)
	var bars := [2, 1, 3, 1, 2, 2, 1, 3, 1, 2, 1, 3, 2, 1, 2, 1]
	var cursor := 3
	for i in bars.size():
		var bar_w: int = bars[i]
		for dx in bar_w:
			for y in range(3, 13):
				img.set_pixel(cursor + dx, y, ink)
		cursor += bar_w + 1
	# pixel "7" at the right end
	for y in range(3, 13):
		var x := 56 - int((y - 3) * 0.45)
		img.set_pixel(x, y, ink)
		img.set_pixel(x + 1, y, ink)
	for x in range(53, 61):
		img.set_pixel(x, 3, ink)
		img.set_pixel(x, 4, ink)
	var tex := ImageTexture.create_from_image(img)
	_cache["__stencil"] = tex
	return tex


static func _new_image() -> Image:
	return Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)


static func _finish(img: Image) -> Image:
	img.generate_mipmaps()
	return img


static func _mul(value: float) -> Color:
	var v := clampf(value, 0.0, 1.4)
	return Color(v, v, v, 1.0)


static func _concrete(seed_value: int) -> Image:
	var img := _new_image()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for y in SIZE:
		for x in SIZE:
			var blotch := 0.0
			var d := rng.randf_range(-0.045, 0.045) + blotch
			img.set_pixel(x, y, _mul(0.96 + d))
	for i in 26:
		var x := rng.randi_range(0, SIZE - 1)
		var y := rng.randi_range(0, SIZE - 1)
		img.set_pixel(x, y, _mul(rng.randf_range(0.78, 0.88)))
	for i in 9:
		var x := rng.randi_range(0, SIZE - 1)
		var y := rng.randi_range(0, SIZE - 1)
		img.set_pixel(x, y, _mul(rng.randf_range(1.02, 1.12)))
	for i in SIZE:
		img.set_pixel(i, 0, _mul(0.80))
		img.set_pixel(0, i, _mul(0.86))
	return _finish(img)


static func _grit(seed_value: int) -> Image:
	var img := _new_image()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for y in SIZE:
		for x in SIZE:
			var d := rng.randf_range(-0.07, 0.07)
			var speck := 0.0
			if (x * 7 + y * 13) % 11 == 0:
				speck = 0.06
			img.set_pixel(x, y, _mul(0.92 + d + speck))
	return _finish(img)


static func _brick(seed_value: int) -> Image:
	var img := _new_image()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var course := 8
	var width := 16
	for y in SIZE:
		var row := floori(float(y) / course)
		var offset := 0 if row % 2 == 0 else 8
		for x in SIZE:
			var local_y := y - row * course
			var shifted := x + offset
			var local_x := shifted - floori(float(shifted) / width) * width
			if local_y == 0 or local_x == 0:
				img.set_pixel(x, y, _mul(0.62 + rng.randf_range(-0.03, 0.03)))
			else:
				var block_id := (row * 3 + floori(float(shifted) / width)) % 4
				var d := (block_id - 1.5) * 0.022 + rng.randf_range(-0.020, 0.020)
				var edge := 1.10 if (local_y == 1 or local_x == 1) else 1.0
				img.set_pixel(x, y, _mul(0.96 * edge + d))
	return _finish(img)


static func _planks(seed_value: int) -> Image:
	var img := _new_image()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var board := 8
	for y in SIZE:
		var plank := floori(float(y) / board)
		var local_y := y - plank * board
		var seam_x := 12 + (plank * 9) % 16
		for x in SIZE:
			if local_y == 0:
				img.set_pixel(x, y, _mul(0.55))
				continue
			if x == seam_x:
				img.set_pixel(x, y, _mul(0.60))
				continue
			var grain := sin((x * 0.8 + plank * 2.3)) * 0.020
			var d := grain + rng.randf_range(-0.014, 0.014)
			var shade := 1.0 + (plank % 2) * 0.03
			img.set_pixel(x, y, _mul((0.94 * shade) + d))
	return _finish(img)


static func _metal(seed_value: int) -> Image:
	var img := _new_image()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for y in SIZE:
		for x in SIZE:
			var brushed := sin(y * 1.7) * 0.012 + rng.randf_range(-0.022, 0.022)
			img.set_pixel(x, y, _mul(0.95 + brushed))
	for i in SIZE:
		img.set_pixel(i, 15, _mul(0.70))
		img.set_pixel(i, 16, _mul(0.86))
	for corner in [Vector2i(3, 3), Vector2i(28, 3), Vector2i(3, 28), Vector2i(28, 28)]:
		for dy in 2:
			for dx in 2:
				img.set_pixel(corner.x + dx, corner.y + dy, _mul(1.18))
	return _finish(img)
