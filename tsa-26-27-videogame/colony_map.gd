extends Control
## Grid of ColonyTiles. The tiles only display data; which building sits on a
## tile is stored in GameState.buildings.
##
## The map is bigger than the screen, so it works like a camera:
##   mouse wheel = zoom,  right or middle mouse drag = move,
##   W A S D / arrow keys = move,  + / - / Reset buttons in the corner.

signal tile_selected(tile_position: Vector2i)

const TILE_SCENE = preload("res://ColonyTile.tscn")
const MIN_ZOOM := 0.4
const MAX_ZOOM := 1.5
const ZOOM_STEP := 1.15
const KEY_PAN_SPEED := 700.0

@onready var grid: GridContainer = $Grid

var selected_tile = null
var tiles: Array = []
var zoom: float = 1.0
var _panning: bool = false


func _ready() -> void:
	clip_contents = true
	grid.columns = ContentDB.MAP_COLUMNS
	for y in ContentDB.MAP_ROWS:
		var row: Array = []
		for x in ContentDB.MAP_COLUMNS:
			var tile = TILE_SCENE.instantiate()
			tile.tile_position = Vector2i(x, y)
			tile.selected.connect(_on_tile_selected)
			grid.add_child(tile)
			row.append(tile)
		tiles.append(row)
	_add_camera_controls()
	resized.connect(_clamp_camera)
	refresh()


## Updates every tile from GameState.
func refresh() -> void:
	for row in tiles:
		for tile in row:
			tile.set_locked(not GameState.is_tile_unlocked(tile.tile_position))
			tile.terrain_name = GameState.get_terrain(tile.tile_position)
			var instance: Dictionary = GameState.get_building_at(tile.tile_position)
			if instance.is_empty():
				tile.clear_building()
			else:
				var definition: Dictionary = ContentDB.get_building_by_id(instance["building_id"])
				tile.display_building(instance["building_id"], definition.get("name", ""), instance["status"])


func _on_tile_selected(tile_position: Vector2i) -> void:
	if selected_tile != null:
		selected_tile.set_selected(false)

	selected_tile = get_tile_at(tile_position)
	selected_tile.set_selected(true)

	tile_selected.emit(tile_position)


func get_tile_at(tile_position: Vector2i):
	return tiles[tile_position.y][tile_position.x]


# ---------------------------------------------------------------------------
# Camera
# ---------------------------------------------------------------------------

func _add_camera_controls() -> void:
	var buttons := HBoxContainer.new()
	for entry in [["-", "Zoom out"], ["+", "Zoom in"], ["Reset", "Reset the view"]]:
		var button := Button.new()
		button.text = entry[0]
		button.tooltip_text = entry[1]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_on_camera_button.bind(entry[0]))
		buttons.add_child(button)
	add_child(buttons)
	buttons.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 6)

	var hint := Label.new()
	hint.text = "Scroll: zoom   Right-drag or WASD: move"
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("font_size", 14)
	hint.modulate = Color(1, 1, 1, 0.7)
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 6)


func _on_camera_button(which: String) -> void:
	match which:
		"+":
			_zoom_at(ZOOM_STEP, size / 2.0)
		"-":
			_zoom_at(1.0 / ZOOM_STEP, size / 2.0)
		_:
			zoom = 1.0
			grid.scale = Vector2.ONE
			grid.position = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var inside: bool = get_global_rect().has_point(get_global_mouse_position())
	# Don't zoom or drag the map while the mouse is over a menu or popup on top of it
	# (for example the build menu list, which needs the wheel to scroll).
	var hovered: Control = get_viewport().gui_get_hovered_control()
	if hovered != null and hovered != self and not is_ancestor_of(hovered):
		inside = false
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP and mouse_button.pressed and inside:
			_zoom_at(ZOOM_STEP, get_local_mouse_position())
			get_viewport().set_input_as_handled()
		elif mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse_button.pressed and inside:
			_zoom_at(1.0 / ZOOM_STEP, get_local_mouse_position())
			get_viewport().set_input_as_handled()
		elif mouse_button.button_index == MOUSE_BUTTON_RIGHT or mouse_button.button_index == MOUSE_BUTTON_MIDDLE:
			if mouse_button.pressed and inside:
				_panning = true
				get_viewport().set_input_as_handled()
			elif not mouse_button.pressed:
				_panning = false
	elif event is InputEventMouseMotion and _panning:
		grid.position += (event as InputEventMouseMotion).relative
		_clamp_camera()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var direction := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction.y += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction.y -= 1.0
	if direction != Vector2.ZERO:
		grid.position += direction * KEY_PAN_SPEED * delta
		_clamp_camera()


## Zooms around a point (in this control's own coordinates) so that point stays put.
func _zoom_at(factor: float, local_point: Vector2) -> void:
	var new_zoom: float = clampf(zoom * factor, MIN_ZOOM, MAX_ZOOM)
	if is_equal_approx(new_zoom, zoom):
		return
	var world_point: Vector2 = (local_point - grid.position) / zoom
	zoom = new_zoom
	grid.scale = Vector2(zoom, zoom)
	grid.position = local_point - world_point * zoom
	_clamp_camera()


## Keeps the map from being dragged completely out of view.
func _clamp_camera() -> void:
	var grid_size: Vector2 = grid.get_combined_minimum_size() * zoom
	var low := Vector2(minf(0.0, size.x - grid_size.x), minf(0.0, size.y - grid_size.y))
	var high := Vector2(maxf(0.0, size.x - grid_size.x), maxf(0.0, size.y - grid_size.y))
	grid.position = grid.position.clamp(low, high)
