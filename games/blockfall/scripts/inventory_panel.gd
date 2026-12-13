class_name InventoryPanel
extends CanvasLayer
## Backpack / loadout screen (Tab). The player carries three slots — primary,
## secondary and item — so the left column is those three buckets and the right
## column only lets you pick something that fits the selected bucket.

const BOX_SIZE := Vector2(980, 560)

var _weapon: Weapon
var _player: FpsPlayer

var _root: Control
var _slot_buttons: Array[Button] = []
var _item_buttons: Array[Button] = []
var _title: Label
var _hint: Label
var _selected := 0
var _open := false


func setup(weapon: Weapon, player: FpsPlayer) -> void:
	_weapon = weapon
	_player = player
	_refresh()


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	add_child(_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.025, 0.03, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	var panel := ColorRect.new()
	panel.color = Color(0.075, 0.085, 0.095, 0.98)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -BOX_SIZE.x * 0.5
	panel.offset_top = -BOX_SIZE.y * 0.5
	panel.offset_right = BOX_SIZE.x * 0.5
	panel.offset_bottom = BOX_SIZE.y * 0.5
	_root.add_child(panel)

	var accent := ColorRect.new()
	accent.color = Color(0.88, 0.64, 0.17, 0.95)
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	accent.position = Vector2(0, 0)
	accent.size = Vector2(BOX_SIZE.x, 4)
	panel.add_child(accent)

	_title = _make_label(panel, 28, Color(0.90, 0.92, 0.88), Vector2(32, 22), Vector2(560, 40))
	_title.text = "背包 / LOADOUT"
	var _subtitle := _make_label(panel, 16, Color(0.62, 0.65, 0.62), Vector2(32, 62), Vector2(900, 24))
	_subtitle.text = "携带上限：1 把主武器 + 1 把副武器 + 1 个道具。先点左侧槽位，再点右侧可放进该槽位的东西。"

	# Left column: the three carrying slots.
	for i in WeaponData.SLOT_KINDS.size():
		var b := _make_button(panel, Vector2(32, 104 + i * 48), Vector2(430, 40), 16, HORIZONTAL_ALIGNMENT_LEFT)
		var index := i
		b.pressed.connect(func() -> void: _select_slot(index))
		_slot_buttons.append(b)

	# Right column: everything the player owns; incompatible rows are disabled.
	var items: Array = WeaponData.all()
	for j in items.size():
		var entry: WeaponData = items[j]
		var b := _make_button(panel, Vector2(500, 104 + j * 48), Vector2(448, 40), 16, HORIZONTAL_ALIGNMENT_LEFT)
		b.text = "%s   ·   %s · %s" % [entry.display_name, WeaponData.SLOT_LABELS.get(entry.slot_kind, ""), _kind_label(entry)]
		var gun_id := entry.id
		b.pressed.connect(func() -> void: _assign(gun_id))
		_item_buttons.append(b)

	_hint = _make_label(panel, 16, Color(0.72, 0.74, 0.70), Vector2(32, BOX_SIZE.y - 52), Vector2(880, 26))
	_hint.text = "Tab 或 ESC 关闭 ·  关闭后自动切到当前槽位"


func _make_label(parent: Control, font_size: int, color: Color, pos: Vector2, size: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _make_button(parent: Control, pos: Vector2, size: Vector2, font_size: int, align: int) -> Button:
	var b := Button.new()
	b.position = pos
	b.size = size
	b.alignment = align
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_stylebox_override("normal", _box_style(Color(0.135, 0.150, 0.160, 0.92), Color(0.24, 0.26, 0.26)))
	b.add_theme_stylebox_override("hover", _box_style(Color(0.205, 0.220, 0.205, 0.96), Color(0.88, 0.64, 0.17, 0.85)))
	b.add_theme_stylebox_override("pressed", _box_style(Color(0.255, 0.230, 0.180, 0.98), Color(0.88, 0.64, 0.17)))
	b.add_theme_stylebox_override("disabled", _box_style(Color(0.100, 0.110, 0.115, 0.70), Color(0.18, 0.19, 0.19)))
	b.add_theme_color_override("font_color", Color(0.86, 0.88, 0.84))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.86))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.92, 0.72))
	b.add_theme_color_override("font_disabled_color", Color(0.42, 0.44, 0.42))
	parent.add_child(b)
	return b


func _box_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 12.0
	style.content_margin_right = 10.0
	return style


func _kind_label(entry: WeaponData) -> String:
	match entry.kind:
		"melee":
			return "近战"
		"throwable":
			return "投掷"
	return "枪械"


func _select_slot(index: int) -> void:
	_selected = clampi(index, 0, maxi(_weapon.slots.size() - 1, 0))
	_refresh()


## Public wrappers so the capture / self-test scripts can drive the panel.
func select_slot(index: int) -> void:
	_select_slot(index)


func assign_weapon(gun_id: String) -> void:
	_assign(gun_id)


func _assign(gun_id: String) -> void:
	var ids: Array = _weapon.loadout_ids()
	if ids.is_empty():
		return
	_selected = clampi(_selected, 0, WeaponData.SLOT_KINDS.size() - 1)
	var want_kind: String = WeaponData.SLOT_KINDS[_selected]
	if WeaponData.slot_kind_for(gun_id) != want_kind:
		return
	while ids.size() <= _selected:
		ids.append(WeaponData.DEFAULT_LOADOUT[ids.size()])
	ids[_selected] = gun_id
	_weapon.apply_loadout(ids)
	_refresh()


func _refresh() -> void:
	if _weapon == null:
		return
	var want_kind: String = WeaponData.SLOT_KINDS[_selected] if _selected < WeaponData.SLOT_KINDS.size() else ""
	for i in _slot_buttons.size():
		var b := _slot_buttons[i]
		var has_slot := i < _weapon.slots.size()
		b.disabled = not has_slot
		if not has_slot:
			b.text = "—"
			continue
		var entry: WeaponData = _weapon.slots[i]
		var marker := "▶" if i == _selected else " "
		var bucket: String = WeaponData.SLOT_LABELS.get(WeaponData.SLOT_KINDS[i], "")
		b.text = "%s %d  %s   %s" % [marker, i + 1, bucket, entry.display_name]
	var items: Array = WeaponData.all()
	for j in items.size():
		if j >= _item_buttons.size():
			continue
		var entry: WeaponData = items[j]
		_item_buttons[j].disabled = entry.slot_kind != want_kind
	if _hint != null:
		_hint.text = "Tab 或 ESC 关闭 ·  当前编辑：%d 号位（%s）" % [
			_selected + 1, WeaponData.SLOT_LABELS.get(want_kind, "")]


func is_open() -> bool:
	return _open


func open() -> void:
	if _open:
		return
	_open = true
	_root.visible = true
	if _player != null:
		_player.input_enabled = false
	if _weapon != null:
		_weapon.clear_fire_input()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()


func close() -> void:
	if not _open:
		return
	_open = false
	_root.visible = false
	if _player != null:
		_player.input_enabled = true
	if _weapon != null:
		_weapon.clear_fire_input()
	if not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func toggle() -> void:
	if _open:
		close()
	else:
		open()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		toggle()
		get_viewport().set_input_as_handled()
		return
	if _open and event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()
