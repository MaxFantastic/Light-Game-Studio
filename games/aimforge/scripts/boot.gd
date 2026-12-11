extends Node
## Registers every input action in code so the project has no editor-only setup.

const KEY_ACTIONS := {
	"pause": [KEY_ESCAPE],
	"restart": [KEY_R],
	"fullscreen": [KEY_F11],
}

const MOUSE_ACTIONS := {
	"fire": MOUSE_BUTTON_LEFT,
	"aim": MOUSE_BUTTON_RIGHT,
}


func _enter_tree() -> void:
	for action: String in KEY_ACTIONS:
		_ensure_action(action)
		for key: Key in KEY_ACTIONS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
	for action: String in MOUSE_ACTIONS:
		_ensure_action(action)
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_ACTIONS[action]
		InputMap.action_add_event(action, event)


func _ensure_action(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.15)
	else:
		InputMap.action_erase_events(action)
