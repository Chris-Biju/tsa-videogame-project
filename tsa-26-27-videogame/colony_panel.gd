extends PanelContainer
## Shows details for the selected tile, read from GameState and ContentDB.

signal build_requested
signal repair_requested
signal buy_requested

@onready var title_label: Label = $VBoxContainer/TitleLabel
@onready var terrain_label: Label = $VBoxContainer/TerrainLabel
@onready var building_label: Label = $VBoxContainer/BuildingLabel
@onready var details_label: Label = $VBoxContainer/DetailsLabel
@onready var build_button: Button = $VBoxContainer/BuildButton
@onready var repair_button: Button = $VBoxContainer/RepairButton

const ColonyTileScript = preload("res://colony_tile.gd")
const ART_SIZE := Vector2(96, 96)

var building_art: TextureRect
var buy_button: Button


func _ready() -> void:
	# Picture of the selected building, shown under the title.
	building_art = TextureRect.new()
	building_art.custom_minimum_size = ART_SIZE
	building_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	building_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	building_art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	building_art.visible = false
	$VBoxContainer.add_child(building_art)
	$VBoxContainer.move_child(building_art, title_label.get_index() + 1)

	# Shown instead of Build on locked tiles.
	buy_button = Button.new()
	buy_button.visible = false
	buy_button.pressed.connect(buy_requested.emit)
	$VBoxContainer.add_child(buy_button)
	$VBoxContainer.move_child(buy_button, build_button.get_index() + 1)


func show_tile(tile_position: Vector2i) -> void:
	title_label.text = "Tile %s, %s" % [tile_position.x, tile_position.y]
	terrain_label.text = "Terrain: %s" % GameState.get_terrain(tile_position)

	if not GameState.is_tile_unlocked(tile_position):
		terrain_label.text = "Locked land"
		building_label.visible = false
		build_button.visible = false
		repair_button.visible = false
		building_art.visible = false
		var price: Dictionary = GameState.get_tile_price()
		var reason: String = GameState.get_tile_buy_block_reason(tile_position)
		details_label.text = "Buy this tile to build on it."
		if reason != "":
			details_label.text += "\n" + reason
		buy_button.visible = true
		buy_button.text = "Buy tile (%s)" % ContentDB.format_cost(price)
		buy_button.disabled = reason != ""
		return
	buy_button.visible = false

	var instance: Dictionary = GameState.get_building_at(tile_position)
	var occupied: bool = not instance.is_empty()
	building_label.visible = occupied
	build_button.visible = not occupied
	repair_button.visible = false
	building_art.visible = false

	if not occupied:
		details_label.text = "Empty tile. Choose Build to see what you can place here."
		return

	var definition: Dictionary = ContentDB.get_building_by_id(instance["building_id"])
	building_label.text = "Building: %s" % definition.get("name", instance["building_id"])
	building_art.texture = ColonyTileScript._get_building_art(instance["building_id"])
	building_art.visible = building_art.texture != null
	details_label.text = "\n".join(describe_building(definition, instance))

	if instance["status"] != GameState.STATUS_OPERATIONAL:
		var cost: Dictionary = GameState.get_repair_cost(instance)
		repair_button.visible = true
		repair_button.text = "Repair (%s)" % ContentDB.format_cost(cost)
		repair_button.disabled = not GameState.can_afford(cost)


func show_no_selection() -> void:
	title_label.text = "Select a tile"
	terrain_label.text = ""
	building_label.visible = false
	building_art.visible = false
	buy_button.visible = false
	details_label.text = ""
	build_button.visible = false
	repair_button.visible = false


## Human-readable lines describing what a building does. Also used by BuildMenu.
static func describe_building(definition: Dictionary, instance: Dictionary = {}) -> PackedStringArray:
	var lines: PackedStringArray = []
	lines.append("Category: %s" % str(definition.get("category", "")).capitalize())
	if not instance.is_empty():
		lines.append("Status: %s" % str(instance.get("status", "")).capitalize())
	if definition.get("output_per_week") != null:
		lines.append("+%d Kristals per week" % int(definition["output_per_week"]))
	if definition.get("resource_produced") != null and definition.get("production_per_week") != null:
		lines.append("+%d %s per week" % [int(definition["production_per_week"]), ContentDB.get_resource_name(definition["resource_produced"])])
	if definition.get("morale_change") != null:
		lines.append("+%d morale when built" % int(definition["morale_change"]))
	if definition.get("terraform_progress_once") != null:
		lines.append("+%s terraform progress when built" % str(definition["terraform_progress_once"]))
	if definition.get("atmosphere_output") != null:
		lines.append("+%s terraform progress per week" % str(definition["atmosphere_output"]))
	if definition.get("output") is Dictionary:
		lines.append("+%s terraform progress per week" % str(definition["output"].get("co2", 0)))
	if definition.get("inputs") is Dictionary:
		lines.append("Uses %s per week" % ContentDB.format_cost(definition["inputs"]))
	if definition.get("production") is Dictionary:
		lines.append("Makes %s per week" % ContentDB.format_cost(definition["production"]))
	if definition.has("purpose"):
		lines.append(str(definition["purpose"]))
	return lines


func _on_build_button_pressed() -> void:
	build_requested.emit()


func _on_repair_button_pressed() -> void:
	repair_requested.emit()
