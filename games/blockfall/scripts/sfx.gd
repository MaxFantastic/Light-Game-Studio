class_name Sfx
extends Node
## Small round-robin voice pool for 2D (first person) and 3D (world) sounds.

const POOL_2D := 12
const POOL_3D := 20

var _pool_2d: Array[AudioStreamPlayer] = []
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _next_2d := 0
var _next_3d := 0


func _ready() -> void:
	# Build the first-shot sounds up front instead of synthesizing them on a hit.
	for sound_name: String in ["gunshot", "dry", "hitmarker", "impact_concrete", "impact_brick", "impact_wood", "impact_metal", "impact_flesh"]:
		AudioBank.get_sound(sound_name)

	for i in POOL_2D:
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_pool_2d.append(player)

	for i in POOL_3D:
		var player := AudioStreamPlayer3D.new()
		player.unit_size = 10.0
		player.max_distance = 70.0
		player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(player)
		_pool_3d.append(player)


func play(sound_name: String, volume_db := -6.0, pitch := 1.0) -> void:
	var stream := AudioBank.get_sound(sound_name)
	if stream == null:
		return
	var player := _pool_2d[_next_2d]
	_next_2d = (_next_2d + 1) % POOL_2D
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


func play_at(sound_name: String, position: Vector3, volume_db := -6.0, pitch := 1.0) -> void:
	var stream := AudioBank.get_sound(sound_name)
	if stream == null:
		return
	var player := _pool_3d[_next_3d]
	_next_3d = (_next_3d + 1) % POOL_3D
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.global_position = position
	player.play()


func play_gunshot(gun_id: String) -> void:
	var pitch := 1.0
	var volume := -6.0
	match gun_id:
		"p45":
			pitch = 1.17
		"s12":
			pitch = 0.68
			volume = -5.0
		"m240":
			pitch = 0.88
		"sr9":
			pitch = 0.77
			volume = -5.0
	play("gunshot", volume, pitch * randf_range(0.98, 1.02))


func play_footstep(speed: float) -> void:
	var running := speed > 5.0
	play("footstep", -14.0 if running else -18.0, randf_range(0.90, 1.10))


func play_land(impact_speed: float) -> void:
	var loud := clampf(-22.0 + impact_speed * 2.2, -22.0, -3.0)
	play("land", loud, randf_range(0.94, 1.06))


## Surface-specific impact: concrete chips, wood knocks, metal rings, flesh thuds.
func play_impact(position: Vector3, surface: String = "concrete") -> void:
	var sound := "impact_" + surface
	if not AudioBank.has_sound(sound):
		sound = "impact"
	var volume := -11.0
	var pitch_jitter := Vector2(0.88, 1.16)
	match surface:
		"metal":
			volume = -13.0
			pitch_jitter = Vector2(0.92, 1.10)
		"wood":
			volume = -10.0
		"flesh":
			volume = -9.0
			pitch_jitter = Vector2(0.94, 1.06)
	play_at(sound, position, volume, randf_range(pitch_jitter.x, pitch_jitter.y))


func play_hitmarker(headshot: bool) -> void:
	play("hitmarker", -5.5 if headshot else -8.0, 1.26 if headshot else 1.0)


## Silence every voice and release its stream reference (used before quitting).
func stop_all() -> void:
	for player in _pool_2d:
		player.stop()
		player.stream = null
	for player in _pool_3d:
		player.stop()
		player.stream = null
