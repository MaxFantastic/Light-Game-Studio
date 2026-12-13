class_name AudioBank
extends RefCounted
## Synthesises every sound effect at runtime. No external audio assets, no
## network dependency: gunshots, clicks, footsteps and impacts are all built
## from noise plus a handful of decaying sines.

const RATE := 22050

const NAMES := [
	"gunshot", "dry", "mag_out", "mag_in", "bolt", "footstep", "land", "hitmarker",
	"impact", "impact_concrete", "impact_brick", "impact_wood", "impact_metal", "impact_flesh",
	"pin", "throw", "swing", "explosion", "fuse",
	"fire_ignite", "burn", "glass",
]

static var _cache: Dictionary = {}


static func has_sound(sound_name: String) -> bool:
	return NAMES.has(sound_name)


## Drop every synthesized stream. Called right before quitting so the static
## cache does not outlive the engine and trip the "instances leaked at exit" warning.
static func clear_cache() -> void:
	_cache.clear()


static func get_sound(sound_name: String) -> AudioStreamWAV:
	if _cache.has(sound_name):
		return _cache[sound_name]
	var stream: AudioStreamWAV
	match sound_name:
		"gunshot":
			stream = _gunshot()
		"dry":
			stream = _dry()
		"mag_out":
			stream = _mag_out()
		"mag_in":
			stream = _mag_in()
		"bolt":
			stream = _bolt()
		"footstep":
			stream = _footstep()
		"land":
			stream = _land()
		"impact":
			stream = _impact()
		"impact_concrete":
			stream = _impact_concrete()
		"impact_brick":
			stream = _impact_brick()
		"impact_wood":
			stream = _impact_wood()
		"impact_metal":
			stream = _impact_metal()
		"impact_flesh":
			stream = _impact_flesh()
		"hitmarker":
			stream = _hitmarker()
		"pin":
			stream = _pin()
		"throw":
			stream = _throw()
		"swing":
			stream = _swing()
		"explosion":
			stream = _explosion()
		"fuse":
			stream = _fuse()
		"fire_ignite":
			stream = _fire_ignite()
		"burn":
			stream = _burn()
		"glass":
			stream = _glass()
		_:
			stream = _dry()
	_cache[sound_name] = stream
	return stream


static func _build(seconds: float, generator: Callable) -> AudioStreamWAV:
	var count := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / float(RATE)
		var v: float = generator.call(t, i)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return stream


static func _gunshot() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	var lp := 0.0
	return _build(0.26, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.62 + n * 0.38
		var s := lp * exp(-t * 17.0) * 1.05
		s += rng.randf_range(-1.0, 1.0) * exp(-t * 130.0) * 0.85
		s += sin(TAU * 96.0 * t * (1.0 - t * 1.2)) * exp(-t * 11.0) * 0.55
		s += sin(TAU * 210.0 * t) * exp(-t * 42.0) * 0.20
		return tanh(s * 1.7)
	)


static func _dry() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9002
	var lp := 0.0
	return _build(0.09, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.40 + n * 0.60
		var s := n * exp(-t * 190.0) * 0.55
		s += lp * exp(-t * 70.0) * 0.30
		s += sin(TAU * 1120.0 * t) * exp(-t * 120.0) * 0.18
		return s
	)


static func _mag_out() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9003
	return _build(0.13, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var s := n * exp(-t * 58.0) * 0.50
		s += sin(TAU * 1760.0 * t) * exp(-t * 66.0) * 0.20
		s += sin(TAU * 2620.0 * t) * exp(-t * 110.0) * 0.10
		return s
	)


static func _mag_in() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9004
	return _build(0.17, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var s := n * exp(-t * 46.0) * 0.45
		s += sin(TAU * 1240.0 * t) * exp(-t * 58.0) * 0.18
		if t > 0.055:
			var u := t - 0.055
			s += rng.randf_range(-1.0, 1.0) * exp(-u * 78.0) * 0.38
			s += sin(TAU * 780.0 * u) * exp(-u * 60.0) * 0.16
		return s
	)


static func _bolt() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9005
	return _build(0.2, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var s := n * exp(-t * 42.0) * 0.50
		s += sin(TAU * 820.0 * t) * exp(-t * 34.0) * 0.22
		s += sin(TAU * 2380.0 * t) * exp(-t * 92.0) * 0.12
		return s
	)


static func _footstep() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9006
	var lp := 0.0
	return _build(0.11, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.30 + n * 0.70
		var s := lp * exp(-t * 46.0) * 0.42
		s += sin(TAU * 148.0 * t) * exp(-t * 62.0) * 0.12
		return s
	)


static func _land() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9007
	var lp := 0.0
	return _build(0.24, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.22 + n * 0.78
		var s := lp * exp(-t * 30.0) * 0.48
		s += sin(TAU * 84.0 * t) * exp(-t * 21.0) * 0.38
		return s
	)


static func _impact() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9008
	return _build(0.12, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var s := n * exp(-t * 96.0) * 0.46
		s += sin(TAU * 3140.0 * t) * exp(-t * 165.0) * 0.10
		s += sin(TAU * 620.0 * t) * exp(-t * 44.0) * 0.12
		return s
	)


static func _hitmarker() -> AudioStreamWAV:
	return _build(0.08, func(t: float, _i: int) -> float:
		var s := sin(TAU * 1880.0 * t) * exp(-t * 88.0) * 0.32
		s += sin(TAU * 2640.0 * t) * exp(-t * 145.0) * 0.16
		return s
	)


## Dry, gritty chip: what a round into concrete sounds like from three metres.
static func _impact_concrete() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9101
	var lp := 0.0
	return _build(0.14, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.35 + n * 0.65
		var s := n * exp(-t * 118.0) * 0.42
		s += lp * exp(-t * 54.0) * 0.26
		s += sin(TAU * 1900.0 * t) * exp(-t * 150.0) * 0.09
		return s
	)


## Porous masonry: softer crack with a little more body behind it.
static func _impact_brick() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9102
	var lp := 0.0
	return _build(0.17, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.26 + n * 0.74
		var s := n * exp(-t * 88.0) * 0.38
		s += lp * exp(-t * 46.0) * 0.30
		s += sin(TAU * 430.0 * t) * exp(-t * 40.0) * 0.11
		return s
	)


## Hollow wooden knock: two resonant modes plus the plank's noise burst.
static func _impact_wood() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9103
	var lp := 0.0
	return _build(0.22, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.22 + n * 0.78
		var s := lp * exp(-t * 62.0) * 0.30
		s += sin(TAU * 238.0 * t) * exp(-t * 40.0) * 0.34
		s += sin(TAU * 412.0 * t) * exp(-t * 57.0) * 0.19
		s += sin(TAU * 706.0 * t) * exp(-t * 96.0) * 0.09
		return s
	)


## Steel plate: bright inharmonic ring that keeps singing for a third of a second.
static func _impact_metal() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9104
	return _build(0.42, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var s := n * exp(-t * 150.0) * 0.40
		s += sin(TAU * 1480.0 * t) * exp(-t * 18.0) * 0.07
		s += sin(TAU * 2760.0 * t) * exp(-t * 12.0) * 0.15
		s += sin(TAU * 4180.0 * t) * exp(-t * 17.0) * 0.11
		s += sin(TAU * 6310.0 * t) * exp(-t * 26.0) * 0.07
		return s
	)


## Soft, low, no high frequency at all: the target board is a body, not a wall.
static func _impact_flesh() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9105
	var lp := 0.0
	var lp2 := 0.0
	return _build(0.16, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.12 + n * 0.88
		lp2 = lp2 * 0.30 + lp * 0.70
		var s := lp2 * exp(-t * 52.0) * 0.44
		s += sin(TAU * 132.0 * t) * exp(-t * 38.0) * 0.20
		return s
	)


## Pulling the pin: a thin metallic snap with the safety ring springing behind it.
static func _pin() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9201
	return _build(0.16, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var s := sin(TAU * 3120.0 * t) * exp(-t * 55.0) * 0.22
		s += sin(TAU * 5240.0 * t) * exp(-t * 90.0) * 0.12
		s += n * exp(-t * 240.0) * 0.30
		if t > 0.045:
			var u := t - 0.045
			s += sin(TAU * 2480.0 * u) * exp(-u * 70.0) * 0.16
		return s
	)


## Grenade leaving the hand: cloth and air, almost all low noise.
static func _throw() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9202
	var lp := 0.0
	return _build(0.22, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.16 + n * 0.84
		var s := lp * exp(-t * 26.0) * 0.34
		s += sin(TAU * 210.0 * t) * exp(-t * 30.0) * 0.08
		return s
	)


## Blade cutting air: a fast band of noise with a downward sweep.
static func _swing() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9203
	var lp := 0.0
	return _build(0.20, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.55 + n * 0.45
		var shape := sin(PI * clampf(t / 0.20, 0.0, 1.0))
		var s := lp * shape * 0.42
		s += sin(TAU * 880.0 * t * (1.4 - t * 1.6)) * exp(-t * 22.0) * 0.10
		return s
	)


## Frag grenade: a hard crack, a long low-pressure tail and debris rain.
static func _explosion() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9204
	var lp := 0.0
	var lp2 := 0.0
	return _build(1.10, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.08 + n * 0.92
		lp2 = lp2 * 0.035 + lp * 0.965
		var s := lp * exp(-t * 42.0) * 0.75
		s += lp2 * exp(-t * 4.4) * 1.25
		s += sin(TAU * 54.0 * t * (1.0 - t * 0.7)) * exp(-t * 3.2) * 0.55
		s += sin(TAU * 31.0 * t) * exp(-t * 2.6) * 0.40
		if t > 0.05:
			s += rng.randf_range(-1.0, 1.0) * exp(-(t - 0.05) * 7.0) * 0.10
		return tanh(s * 1.9)
	)


## Short blip for the countdown, one per second.
static func _fuse() -> AudioStreamWAV:
	return _build(0.07, func(t: float, _i: int) -> float:
		return sin(TAU * 1420.0 * t) * exp(-t * 46.0) * 0.26
	)


## Molotov catching: a soft whoomph of ignition plus the bottle breaking.
static func _fire_ignite() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9311
	var lp := 0.0
	var lp2 := 0.0
	return _build(0.85, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.16 + n * 0.84
		lp2 = lp2 * 0.05 + lp * 0.95
		# Whoosh: a noise swell that opens fast and dies slowly.
		var swell := clampf(t / 0.05, 0.0, 1.0) * exp(-t * 5.2)
		var s := lp * swell * 0.55 + lp2 * exp(-t * 2.1) * 0.85
		s += sin(TAU * 74.0 * t * (1.0 - t * 0.4)) * exp(-t * 6.0) * 0.35
		# Glass shards right at the start.
		if t < 0.28:
			var g := sin(TAU * (2400.0 + 900.0 * rng.randf()) * t) * exp(-t * 26.0) * 0.22
			s += g
		return tanh(s * 1.35)
	)


## Loopable crackle layer for a burning pool: sparse pops over a low roar.
static func _burn() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9337
	var lp := 0.0
	var pop := 0.0
	return _build(1.30, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.22 + n * 0.78
		# Roar fades in and out at the ends so the stream loops without a seam.
		var shape := clampf(t / 0.12, 0.0, 1.0) * clampf((1.30 - t) / 0.18, 0.0, 1.0)
		var roar := lp * 0.30 * shape
		if rng.randf() < 0.012:
			pop = rng.randf_range(0.35, 1.0)
		pop *= 0.986
		var crackle := sin(TAU * (900.0 + 1500.0 * pop) * t) * pop * 0.30
		return clampf(roar + crackle, -1.0, 1.0)
	)


## Bottle breaking on impact: bright shards, no low end.
static func _glass() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9349
	return _build(0.34, func(t: float, _i: int) -> float:
		var s := 0.0
		s += sin(TAU * 2750.0 * t) * exp(-t * 30.0) * 0.30
		s += sin(TAU * 1910.0 * t) * exp(-t * 24.0) * 0.24
		s += sin(TAU * 3320.0 * t) * exp(-t * 42.0) * 0.18
		s += rng.randf_range(-1.0, 1.0) * exp(-t * 55.0) * 0.35
		return clampf(s, -1.0, 1.0)
	)
