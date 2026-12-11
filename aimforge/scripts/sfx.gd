class_name AimSfx
extends Node
## Tiny round-robin audio player. UI, weapon and impacts all share it.

const POOL_SIZE := 24
const AMBIENT_DB := -29.0

var _players: Array[AudioStreamPlayer] = []
var _ambient: AudioStreamPlayer
var _cursor := 0
var _volume := 0.72


func _ready() -> void:
	_setup_master_space()
	for i: int in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.name = "Voice%02d" % i
		add_child(player)
		_players.append(player)
	_ambient = AudioStreamPlayer.new()
	_ambient.name = "RoomTone"
	_ambient.stream = AimAudio.get_sound("ambient")
	_ambient.volume_db = AMBIENT_DB
	add_child(_ambient)
	_ambient.play()
	apply_volume(_volume)


func _exit_tree() -> void:
	# Release active playbacks before shutdown; otherwise the WAV playback
	# objects can outlive the player nodes and trip ObjectDB leak detection.
	stop_all()


func stop_all() -> void:
	if _ambient != null:
		_ambient.stop()
		_ambient.stream = null
	for player: AudioStreamPlayer in _players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null


func _setup_master_space() -> void:
	# A whisper of hall reverb glues the shot, impact and room tone together. It
	# is installed once on Master so every voice shares the same space.
	for i: int in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) is AudioEffectReverb:
			return
	var reverb := AudioEffectReverb.new()
	reverb.resource_name = "AimHall"
	reverb.room_size = 0.44
	reverb.damping = 0.58
	reverb.spread = 0.75
	reverb.dry = 1.0
	reverb.wet = 0.09
	AudioServer.add_bus_effect(0, reverb)


func apply_volume(value: float) -> void:
	_volume = clampf(value, 0.0, 1.0)
	var db := linear_to_db(maxf(_volume, 0.0001))
	AudioServer.set_bus_volume_db(0, db)
	AudioServer.set_bus_mute(0, _volume <= 0.001)


func play(sound_name: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if _players.is_empty() or _volume <= 0.001:
		return
	var player := _players[_cursor]
	_cursor = (_cursor + 1) % _players.size()
	player.stream = AimAudio.get_sound(sound_name)
	player.pitch_scale = clampf(pitch, 0.4, 2.6)
	player.volume_db = volume_db
	player.play()


func play_shot() -> void:
	var pitch := randf_range(0.93, 1.05)
	play("shot", pitch, -7.5)
	# A sub layer adds chest weight without doubling the crack into a flam.
	play("hit_body", pitch * 0.78, -15.0)


func play_impact(critical: bool = false) -> void:
	var pitch := randf_range(0.96, 1.04)
	play("hit", pitch, -4.0)
	play("hit_body", pitch * randf_range(0.94, 1.00), -7.0)
	if critical:
		play("crit", randf_range(0.99, 1.03), -3.5)


func play_miss() -> void:
	var pitch := randf_range(0.92, 1.02)
	play("miss", pitch, -14.0)
	play("whiff", pitch * 1.06, -17.0)


func play_combo(combo: int) -> void:
	var lift := clampf(float(combo) / 100.0, 0.0, 0.18)
	play("combo", 1.0 + lift, -10.0)
