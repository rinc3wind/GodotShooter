extends CanvasLayer
class_name Inventory

const COLUMNS := 16
const ROWS := 8
const SLOT_SIZE := 64

var panel: PanelContainer
var grid: GridContainer
var grid_area: Control
var item_visuals: Control
var preview_layer: Control
var title: Label
var held_icon: TextureRect
var is_open := false
var items: Array = []
var placements: Dictionary = {}
var held_item: Weapon
var held_origin := Vector2i(-1, -1)
var hovered_cell := Vector2i(-1, -1)
var items_initialized := false

func _ready() -> void:
	layer = 20
	_build_ui()
	visible = false

func _build_ui() -> void:
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -555.0
	panel.offset_top = -310.0
	panel.offset_right = 555.0
	panel.offset_bottom = 310.0
	add_child(panel)

	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", 8)
	panel.add_child(contents)

	held_icon = TextureRect.new()
	held_icon.custom_minimum_size = Vector2(72, 72)
	held_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	held_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	held_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	held_icon.z_index = 100
	add_child(held_icon)

	title = Label.new()
	title.text = "INVENTORY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size = Vector2(0, 32)
	contents.add_child(title)

	grid = GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	grid.custom_minimum_size = Vector2(COLUMNS * SLOT_SIZE + 15 * 4, ROWS * SLOT_SIZE + 7 * 4)
	grid_area = Control.new()
	grid_area.custom_minimum_size = grid.custom_minimum_size
	contents.add_child(grid_area)
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grid_area.add_child(grid)

	preview_layer = Control.new()
	preview_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_layer.z_index = 10
	grid_area.add_child(preview_layer)

	item_visuals = Control.new()
	item_visuals.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	item_visuals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid_area.add_child(item_visuals)

	for _index in COLUMNS * ROWS:
		var slot := _create_slot()
		grid.add_child(slot)
		slot.pressed.connect(_on_slot_pressed.bind(_index))
		slot.mouse_entered.connect(_on_slot_mouse_entered.bind(_index))
		slot.mouse_exited.connect(_on_slot_mouse_exited.bind(_index))

func set_weapons(weapons: Array[Weapon]) -> void:
	if not grid or items_initialized:
		return

	items.resize(COLUMNS * ROWS)
	var starting_positions := [
		Vector2i(0, 0),
		Vector2i(4, 0),
		Vector2i(6, 0),
		Vector2i(0, 2),
	]
	for index in weapons.size():
		if index >= starting_positions.size():
			break
		if not _place_item(weapons[index], starting_positions[index]):
			_place_item(weapons[index], _find_first_fit(weapons[index]))
	items_initialized = true
	_refresh_slots()

func _create_slot() -> Button:
	var slot := Button.new()
	slot.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	slot.flat = false
	slot.focus_mode = Control.FOCUS_NONE
	slot.mouse_filter = Control.MOUSE_FILTER_STOP

	var normal_style := StyleBoxFlat.new()
	normal_style.bg_color = Color(0.08, 0.1, 0.14, 0.9)
	normal_style.border_color = Color(0.3, 0.35, 0.45, 1.0)
	normal_style.set_border_width_all(1)
	normal_style.set_corner_radius_all(3)
	slot.add_theme_stylebox_override("normal", normal_style)

	var hover_style := normal_style.duplicate()
	hover_style.bg_color = Color(0.18, 0.22, 0.3, 0.95)
	hover_style.border_color = Color(0.8, 0.85, 1.0, 1.0)
	slot.add_theme_stylebox_override("hover", hover_style)
	return slot

func _fill_slot(slot: Button, weapon: Weapon) -> void:
	for child in slot.get_children():
		child.queue_free()

	_set_slot_style(slot, weapon != null)

func _on_slot_pressed(index: int) -> void:
	var cell := Vector2i(index % COLUMNS, index / COLUMNS)

	if held_item:
		var target_item: Weapon = items[index]
		if target_item and target_item != held_item:
			var target_origin: Vector2i = placements[target_item]
			_remove_item(target_item)
			if _can_place(held_item, target_origin):
				_place_item(held_item, target_origin)
				held_item = target_item
			else:
				_place_item(target_item, target_origin)
		elif _can_place(held_item, cell):
			_place_item(held_item, cell)
			held_item = null
			held_origin = Vector2i(-1, -1)
	else:
		held_item = items[index]
		if held_item:
			held_origin = placements[held_item]
			_remove_item(held_item)

	_refresh_slots()
	_update_title()
	_update_held_icon()

func _refresh_slots() -> void:
	if not grid:
		return
	for index in grid.get_child_count():
		_fill_slot(grid.get_child(index), items[index])
	_refresh_item_visuals()
	_refresh_preview()

func _refresh_item_visuals() -> void:
	if not item_visuals:
		return
	for child in item_visuals.get_children():
		child.queue_free()

	for item in placements:
		var weapon: Weapon = item
		var origin: Vector2i = placements[weapon]
		var size: Vector2i = weapon.inventory_size
		var visual := Control.new()
		visual.position = Vector2(
			origin.x * (SLOT_SIZE + 4),
			origin.y * (SLOT_SIZE + 4)
		)
		visual.size = Vector2(
			size.x * SLOT_SIZE + (size.x - 1) * 4,
			size.y * SLOT_SIZE + (size.y - 1) * 4
		)
		visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item_visuals.add_child(visual)

		var icon := TextureRect.new()
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_SCALE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture = _get_weapon_texture(weapon)
		visual.add_child(icon)

		var label := Label.new()
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		label.text = weapon.name
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		label.add_theme_font_size_override("font_size", 10)
		label.add_theme_color_override("font_color", Color.WHITE)
		label.add_theme_color_override("font_shadow_color", Color.BLACK)
		label.add_theme_constant_override("shadow_offset_x", 2)
		label.add_theme_constant_override("shadow_offset_y", 2)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		visual.add_child(label)

func _set_slot_style(slot: Button, occupied: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.2, 0.28, 0.95) if occupied else Color(0.08, 0.1, 0.14, 0.9)
	style.border_color = Color(0.55, 0.65, 0.9, 1.0) if occupied else Color(0.3, 0.35, 0.45, 1.0)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	slot.add_theme_stylebox_override("normal", style)

func _update_title() -> void:
	if held_item:
		title.text = "INVENTORY - HOLDING: " + held_item.name
	else:
		title.text = "INVENTORY"

func _update_held_icon() -> void:
	if not held_icon:
		return
	held_icon.texture = _get_weapon_texture(held_item) if held_item else null
	held_icon.visible = is_open and held_item != null
	_refresh_preview()

func _on_slot_mouse_entered(index: int) -> void:
	hovered_cell = Vector2i(index % COLUMNS, index / COLUMNS)
	_refresh_preview()

func _on_slot_mouse_exited(index: int) -> void:
	if hovered_cell == Vector2i(index % COLUMNS, index / COLUMNS):
		hovered_cell = Vector2i(-1, -1)
		_refresh_preview()

func _refresh_preview() -> void:
	if not preview_layer:
		return
	for child in preview_layer.get_children():
		child.queue_free()
	if not held_item or hovered_cell.x < 0:
		return

	var preview_origin := hovered_cell
	var target: Weapon = items[hovered_cell.y * COLUMNS + hovered_cell.x]
	if target and target != held_item:
		preview_origin = placements[target]

	var valid := _can_place(held_item, preview_origin, target)
	var preview_color := Color(0.2, 0.9, 0.35, 0.35) if valid else Color(0.95, 0.2, 0.2, 0.4)
	var size: Vector2i = held_item.inventory_size
	for y in size.y:
		for x in size.x:
			var cell := preview_origin + Vector2i(x, y)
			if cell.x < 0 or cell.y < 0 or cell.x >= COLUMNS or cell.y >= ROWS:
				continue
			var highlight := ColorRect.new()
			highlight.position = Vector2(cell.x * (SLOT_SIZE + 4), cell.y * (SLOT_SIZE + 4))
			highlight.size = Vector2(SLOT_SIZE, SLOT_SIZE)
			highlight.color = preview_color
			highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
			preview_layer.add_child(highlight)

func _process(_delta: float) -> void:
	if held_icon and held_icon.visible:
		held_icon.position = get_viewport().get_mouse_position() - held_icon.size * 0.5

func _get_weapon_texture(weapon: Weapon) -> Texture2D:
	if weapon is Firearm:
		return weapon.idle_texture
	if weapon is Shotgun and weapon.sprite and weapon.sprite.sprite_frames:
		return weapon.sprite.sprite_frames.get_frame_texture("idle", 0)
	return null

func _can_place(weapon: Weapon, origin: Vector2i, ignored_weapon: Weapon = null) -> bool:
	if origin.x < 0 or origin.y < 0:
		return false
	var size: Vector2i = weapon.inventory_size
	if origin.x + size.x > COLUMNS or origin.y + size.y > ROWS:
		return false
	for y in size.y:
		for x in size.x:
			var occupant: Weapon = items[(origin.y + y) * COLUMNS + origin.x + x]
			if occupant != null and occupant != ignored_weapon:
				return false
	return true

func _place_item(weapon: Weapon, origin: Vector2i) -> bool:
	if not _can_place(weapon, origin):
		return false
	var size: Vector2i = weapon.inventory_size
	for y in size.y:
		for x in size.x:
			items[(origin.y + y) * COLUMNS + origin.x + x] = weapon
	placements[weapon] = origin
	return true

func _remove_item(weapon: Weapon) -> void:
	var origin: Vector2i = placements.get(weapon, Vector2i(-1, -1))
	if origin.x < 0:
		return
	var size: Vector2i = weapon.inventory_size
	for y in size.y:
		for x in size.x:
			items[(origin.y + y) * COLUMNS + origin.x + x] = null
	placements.erase(weapon)

func _find_first_fit(weapon: Weapon) -> Vector2i:
	for y in ROWS:
		for x in COLUMNS:
			var origin := Vector2i(x, y)
			if _can_place(weapon, origin):
				return origin
	return Vector2i(-1, -1)

func toggle() -> void:
	set_open(not is_open)

func set_open(open: bool) -> void:
	is_open = open
	visible = open
	_update_held_icon()
