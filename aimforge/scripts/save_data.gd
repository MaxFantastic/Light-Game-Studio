class_name AimSave
extends RefCounted
## Small, transparent persistence layer: one ConfigFile holds settings, lifetime
## totals, per-mode personal bests and a short score history for each drill.

const DEFAULT_PATH := "user://aimforge.cfg"
const FALLBACK_PATH := "res://aimforge_save.cfg"
const HISTORY_LIMIT := 12

const MODE_IDS := ["gridshot", "microshot", "flickshot", "motionshot", "trackshot", "reactshot"]

var path := DEFAULT_PATH
var fallback_path := FALLBACK_PATH
var settings: Dictionary = {}
var profile: Dictionary = {}
var bests: Dictionary = {}
var histories: Dictionary = {}
var loaded_from_disk := false
var used_fallback := false


func _init(custom_path: String = "", custom_fallback: String = "") -> void:
	path = custom_path if not custom_path.is_empty() else DEFAULT_PATH
	fallback_path = custom_fallback if not custom_fallback.is_empty() else FALLBACK_PATH
	reset_defaults()
	load_data()
	# Some managed Windows environments deny AppData writes. Keep the profile
	# portable by reusing a save written next to the project when present.
	if not loaded_from_disk and path == DEFAULT_PATH and FileAccess.file_exists(fallback_path):
		path = fallback_path
		load_data()
		used_fallback = loaded_from_disk


func reset_defaults() -> void:
	settings = {
		"sensitivity": 0.55,
		"sensitivity_mode": "fixed",
		"room_theme": "dark",
		"fov": 75.0,
		"crosshair_color": "#f4f7fb",
		"crosshair_size": 7.0,
		"crosshair_gap": 6.0,
		"crosshair_thickness": 2.0,
		"crosshair_dot": true,
		"volume": 0.72,
		"show_fps": false,
		"target_scale": 1.0,
		"invert_y": false,
	}
	profile = {
		"tag": "OPERATOR",
		"plays": 0,
		"shots": 0,
		"hits": 0,
		"score": 0,
		"playtime": 0.0,
		"streak": 0,
	}
	bests = {}
	histories = {}
	for id: String in MODE_IDS:
		bests[id] = 0
		histories[id] = []


func load_data() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(path)
	loaded_from_disk = err == OK
	if err != OK:
		return
	for key: String in settings.keys():
		if cfg.has_section_key("settings", key):
			settings[key] = cfg.get_value("settings", key)
	for key: String in profile.keys():
		if cfg.has_section_key("profile", key):
			profile[key] = cfg.get_value("profile", key)
	if cfg.has_section("bests"):
		for id: String in MODE_IDS:
			if cfg.has_section_key("bests", id):
				bests[id] = int(cfg.get_value("bests", id))
	if cfg.has_section("history"):
		for id: String in MODE_IDS:
			if cfg.has_section_key("history", id):
				var value: Variant = cfg.get_value("history", id)
				if value is Array:
					histories[id] = value.duplicate()
	_clamp_all()


func save_data() -> bool:
	_clamp_all()
	var cfg := ConfigFile.new()
	for key: String in settings.keys():
		cfg.set_value("settings", key, settings[key])
	for key: String in profile.keys():
		cfg.set_value("profile", key, profile[key])
	for id: String in MODE_IDS:
		cfg.set_value("bests", id, int(bests.get(id, 0)))
		cfg.set_value("history", id, histories.get(id, []))
	var err := cfg.save(path)
	if err != OK and path != fallback_path:
		var fallback_err := cfg.save(fallback_path)
		if fallback_err == OK:
			path = fallback_path
			used_fallback = true
			return true
	return err == OK


func _clamp_all() -> void:
	settings["sensitivity"] = clampf(float(settings.get("sensitivity", 0.55)), 0.10, 2.50)
	var curve := String(settings.get("sensitivity_mode", "fixed"))
	if String(AimModes.sensitivity_mode(curve).get("id", "")) != curve:
		curve = "fixed"
	settings["sensitivity_mode"] = curve
	var room_theme := String(settings.get("room_theme", "dark")).to_lower()
	if room_theme != "light" and room_theme != "dark":
		room_theme = "dark"
	settings["room_theme"] = room_theme
	settings["fov"] = clampf(float(settings.get("fov", 75.0)), 60.0, 110.0)
	settings["crosshair_size"] = clampf(float(settings.get("crosshair_size", 7.0)), 1.0, 18.0)
	settings["crosshair_gap"] = clampf(float(settings.get("crosshair_gap", 6.0)), 0.0, 24.0)
	settings["crosshair_thickness"] = clampf(float(settings.get("crosshair_thickness", 2.0)), 1.0, 6.0)
	settings["volume"] = clampf(float(settings.get("volume", 0.72)), 0.0, 1.0)
	settings["target_scale"] = clampf(float(settings.get("target_scale", 1.0)), 0.65, 1.40)
	settings["crosshair_dot"] = bool(settings.get("crosshair_dot", true))
	settings["show_fps"] = bool(settings.get("show_fps", false))
	settings["invert_y"] = bool(settings.get("invert_y", false))
	if profile.get("playtime", 0.0) is int:
		profile["playtime"] = float(profile["playtime"])
	for id: String in MODE_IDS:
		bests[id] = int(bests.get(id, 0))
		var list: Array = histories.get(id, [])
		if not (list is Array):
			list = []
		histories[id] = list


func best_for(mode_id: String) -> int:
	return int(bests.get(mode_id, 0))


func history_for(mode_id: String) -> Array:
	var value: Variant = histories.get(mode_id, [])
	return value if value is Array else []


func total_plays() -> int:
	return int(profile.get("plays", 0))


func lifetime_accuracy() -> float:
	var shots := int(profile.get("shots", 0))
	var hits := int(profile.get("hits", 0))
	return 0.0 if shots <= 0 else float(hits) / float(shots) * 100.0


func level() -> int:
	return clampi(1 + int(profile.get("score", 0)) / 30000, 1, 60)


func level_progress() -> float:
	var score := int(profile.get("score", 0))
	return float(score % 30000) / 30000.0


func session_summary(mode_id: String, score: int, hits: int, shots: int, duration: float, best_streak: int) -> Dictionary:
	var previous_best := best_for(mode_id)
	var new_best := score > previous_best
	bests[mode_id] = maxi(previous_best, score)
	var history: Array = history_for(mode_id)
	history.append(score)
	while history.size() > HISTORY_LIMIT:
		history.pop_front()
	histories[mode_id] = history

	profile["plays"] = int(profile.get("plays", 0)) + 1
	profile["shots"] = int(profile.get("shots", 0)) + shots
	profile["hits"] = int(profile.get("hits", 0)) + hits
	profile["score"] = int(profile.get("score", 0)) + score
	profile["playtime"] = float(profile.get("playtime", 0.0)) + duration
	profile["streak"] = maxi(int(profile.get("streak", 0)), best_streak)
	save_data()
	return {
		"new_best": new_best,
		"previous_best": previous_best,
		"best": bests[mode_id],
		"history": history.duplicate(),
		"rank": AimModes.rank_index(score, mode_id),
	}


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	_clamp_all()


func reset_settings() -> void:
	# Only the settings dictionary is reset here. Profile totals, bests and score
	# histories are player progress and must survive a crosshair reset.
	settings = {
		"sensitivity": 0.55,
		"sensitivity_mode": "fixed",
		"room_theme": "dark",
		"fov": 75.0,
		"crosshair_color": "#f4f7fb",
		"crosshair_size": 7.0,
		"crosshair_gap": 6.0,
		"crosshair_thickness": 2.0,
		"crosshair_dot": true,
		"volume": 0.72,
		"show_fps": false,
		"target_scale": 1.0,
		"invert_y": false,
	}
	_clamp_all()
	save_data()
