class_name AimAudio
extends RefCounted
## Every sound is synthesised at runtime. No external assets, no network.

const RATE := 22050

const NAMES := [
	"shot", "hit", "hit_body", "crit", "combo", "whiff", "miss", "pop",
	"ui", "hover", "count", "go", "tick", "finish", "record", "spawn",
	"beam_on", "beam_off", "ambient",
]

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func has_sound(sound_name: String) -> bool:
	return NAMES.has(sound_name)


static func get_sound(sound_name: String) -> AudioStreamWAV:
	if _cache.has(sound_name):
		return _cache[sound_name]
	var stream: AudioStreamWAV
	match sound_name:
		"shot":
			stream = _shot()
		"hit":
			stream = _hit()
		"hit_body":
			stream = _hit_body()
		"crit":
			stream = _crit()
		"combo":
			stream = _combo()
		"whiff":
			stream = _whiff()
		"miss":
			stream = _miss()
		"pop":
			stream = _pop()
		"ui":
			stream = _ui()
		"hover":
			stream = _hover()
		"count":
			stream = _count()
		"go":
			stream = _go()
		"tick":
			stream = _tick()
		"finish":
			stream = _finish()
		"record":
			stream = _record()
		"spawn":
			stream = _spawn()
		"beam_on":
			stream = _beam_on()
		"beam_off":
			stream = _beam_off()
		"ambient":
			stream = _ambient()
		_:
			stream = _ui()
	_cache[sound_name] = stream
	return stream


static func _build(seconds: float, generator: Callable, loop: bool = false) -> AudioStreamWAV:
	var count := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i: int in count:
		var t := float(i) / float(RATE)
		var v: float = generator.call(t, i)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 31000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop else AudioStreamWAV.LOOP_DISABLED
	if loop:
		stream.loop_end = count
	return stream


static func _shot() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7719
	var lp := 0.0
	return _build(0.26, func(t: float, _i: int) -> float:
		var noise := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.70 + noise * 0.30
		# Three layers: a tight electric crack, a chesty sub thump and a short
		# metallic mechanism tick that sells the trigger pull.
		var crack := noise * exp(-t * 95.0) * 0.82
		var sub := sin(TAU * (138.0 - t * 250.0) * t) * exp(-t * 12.0) * 0.72
		var body := lp * exp(-t * 21.0) * 0.28
		var mech := 0.0
		if t > 0.018:
			var m := t - 0.018
			mech = sin(TAU * 2450.0 * m) * exp(-m * 105.0) * 0.16
		return tanh((crack + sub + body + mech) * 1.65)
	)


static func _hit() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7720
	return _build(0.19, func(t: float, _i: int) -> float:
		# The pitch falls through the hit, which reads as a solid object being
		# struck instead of a flat UI beep.
		var sweep := 1580.0 - minf(t / 0.16, 1.0) * 520.0
		var ping := sin(TAU * sweep * t) * exp(-t * 24.0) * 0.52
		var overtone := sin(TAU * sweep * 1.92 * t) * exp(-t * 40.0) * 0.20
		var noise := rng.randf_range(-1.0, 1.0) * exp(-t * 105.0) * 0.18
		var thump := sin(TAU * (118.0 - t * 210.0) * t) * exp(-t * 25.0) * 0.30
		return tanh((ping + overtone + noise + thump) * 1.25)
	)


static func _hit_body() -> AudioStreamWAV:
	return _build(0.20, func(t: float, _i: int) -> float:
		var sub := sin(TAU * (86.0 - t * 96.0) * t) * exp(-t * 15.0) * 0.72
		var punch := sin(TAU * 210.0 * t) * exp(-t * 32.0) * 0.24
		return tanh((sub + punch) * 1.3)
	)


static func _crit() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7723
	return _build(0.32, func(t: float, _i: int) -> float:
		var a := sin(TAU * 1760.0 * t) * exp(-t * 20.0) * 0.20
		var b := sin(TAU * 2637.0 * t) * exp(-t * 24.0) * 0.14
		var c := sin(TAU * 3520.0 * t) * exp(-t * 31.0) * 0.08
		var sub := sin(TAU * (108.0 - t * 90.0) * t) * exp(-t * 16.0) * 0.42
		var spark := rng.randf_range(-1.0, 1.0) * exp(-t * 70.0) * 0.08
		return tanh((a + b + c + sub + spark) * 1.35)
	)


static func _combo() -> AudioStreamWAV:
	return _build(0.24, func(t: float, _i: int) -> float:
		var a := sin(TAU * 880.0 * t) * exp(-t * 13.0) * 0.25
		var b := sin(TAU * 1318.5 * t) * exp(-t * 15.0) * 0.20
		var lift := sin(TAU * (620.0 + t * 1500.0) * t) * exp(-t * 11.0) * 0.11
		return a + b + lift
	)


static func _whiff() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7724
	var lp := 0.0
	return _build(0.11, func(t: float, _i: int) -> float:
		var noise := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.82 + noise * 0.18
		var air := (noise - lp) * exp(-t * 42.0) * 0.20
		return air
	)


static func _miss() -> AudioStreamWAV:
	return _build(0.075, func(t: float, _i: int) -> float:
		return sin(TAU * 120.0 * t) * exp(-t * 38.0) * 0.12
	)


static func _pop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7721
	return _build(0.26, func(t: float, _i: int) -> float:
		var noise := rng.randf_range(-1.0, 1.0) * exp(-t * 28.0) * 0.36
		var drop := sin(TAU * (420.0 - t * 750.0) * t) * exp(-t * 13.0) * 0.55
		return noise + drop
	)


static func _ui() -> AudioStreamWAV:
	return _build(0.055, func(t: float, _i: int) -> float:
		return sin(TAU * 720.0 * t) * exp(-t * 55.0) * 0.26
	)


static func _hover() -> AudioStreamWAV:
	return _build(0.035, func(t: float, _i: int) -> float:
		return sin(TAU * 1180.0 * t) * exp(-t * 85.0) * 0.12
	)


static func _count() -> AudioStreamWAV:
	return _build(0.14, func(t: float, _i: int) -> float:
		var a := sin(TAU * 660.0 * t) * exp(-t * 20.0)
		var b := sin(TAU * 990.0 * t) * exp(-t * 30.0) * 0.35
		return (a + b) * 0.32
	)


static func _go() -> AudioStreamWAV:
	return _build(0.38, func(t: float, _i: int) -> float:
		var a := sin(TAU * 880.0 * t) * exp(-t * 7.0)
		var b := sin(TAU * 1320.0 * t) * exp(-t * 9.0) * 0.55
		var c := sin(TAU * 1760.0 * t) * exp(-t * 12.0) * 0.28
		return (a + b + c) * 0.28
	)


static func _tick() -> AudioStreamWAV:
	return _build(0.06, func(t: float, _i: int) -> float:
		return sin(TAU * 1560.0 * t) * exp(-t * 75.0) * 0.20
	)


static func _finish() -> AudioStreamWAV:
	return _build(1.05, func(t: float, _i: int) -> float:
		var a := sin(TAU * 523.25 * t) * exp(-t * 3.2) * 0.22
		var b := sin(TAU * 659.25 * t) * exp(-t * 3.6) * 0.18
		var c := sin(TAU * 783.99 * t) * exp(-t * 4.0) * 0.16
		var d := sin(TAU * 1046.5 * t) * exp(-t * 5.0) * 0.10
		return a + b + c + d
	)


static func _record() -> AudioStreamWAV:
	return _build(1.45, func(t: float, _i: int) -> float:
		var env := exp(-t * 2.6)
		var a := sin(TAU * 1046.5 * t) * env * 0.20
		var b := sin(TAU * (1318.5 + t * 180.0) * t) * exp(-t * 3.3) * 0.15
		var shimmer := sin(TAU * 2093.0 * t + sin(t * 22.0) * 0.4) * exp(-t * 4.8) * 0.07
		return a + b + shimmer
	)


static func _spawn() -> AudioStreamWAV:
	return _build(0.12, func(t: float, _i: int) -> float:
		return sin(TAU * (720.0 + t * 2600.0) * t) * exp(-t * 38.0) * 0.15
	)


static func _beam_on() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7722
	return _build(0.20, func(t: float, _i: int) -> float:
		var hum := sin(TAU * 180.0 * t) * 0.15 + sin(TAU * 360.0 * t) * 0.07
		var noise := rng.randf_range(-1.0, 1.0) * 0.04
		return (hum + noise) * minf(t * 24.0, 1.0) * exp(-t * 2.0)
	)


static func _beam_off() -> AudioStreamWAV:
	return _build(0.15, func(t: float, _i: int) -> float:
		return sin(TAU * (300.0 - t * 900.0) * t) * exp(-t * 18.0) * 0.14
	)


static func _ambient() -> AudioStreamWAV:
	# Seamless six-second room tone: every frequency completes a whole number of
	# cycles across the loop, so there is no click at the seam.
	var stream := _build(6.0, func(t: float, _i: int) -> float:
		var pulse := 0.72 + 0.28 * sin(TAU * t / 6.0)
		var drone := sin(TAU * 55.0 * t) * 0.055
		drone += sin(TAU * 82.5 * t + 0.6) * 0.032
		drone += sin(TAU * 110.0 * t + 1.4) * 0.018
		var air := sin(TAU * 880.0 * t) * (0.5 + 0.5 * sin(TAU * t / 3.0)) * 0.005
		return (drone * pulse + air) * 0.9
	)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(6.0 * RATE)
	return stream
