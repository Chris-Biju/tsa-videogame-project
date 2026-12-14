extends VBoxContainer
## Shows the key colony numbers. ColonyScreen calls update_status() with
## GameState.get_status() whenever GameState changes.

## Resource icon pictures. A resource with no picture just shows its text.
## Whole pictures, one file each:
const ICONS := {
	"kristals": "res://Assets/UI/icon_stack.png",
	"risium": "res://Assets/Terrain/Aqua Crystal Rock.png",
	"oxygen": "res://Assets/UI/resources/oxygen.png",
	"nitrogen": "res://Assets/UI/resources/nitrogen.png",
	"hydrogen": "res://Assets/UI/resources/hydrogen.png",
}
## Pictures cut from the ore sheet: resource id -> (column, row) of a 16x16 cell.
const ORE_SHEET := "res://Assets/Terrain/Stones_ores_gems_without_grass.png"
const ORE_CELL := 16
const ORE_ICONS := {
	"iron": Vector2i(6, 0),
	"copper": Vector2i(6, 1),
	"aluminum": Vector2i(6, 2),
	"carbon": Vector2i(6, 4),
}
## 32 is exactly twice the 16 pixel ore cells, so the pixel art stays sharp.
const ICON_SIZE := Vector2(32, 32)

## Resource id -> name of its label inside the HBoxContainer.
const RESOURCE_LABELS := {
	"kristals": "KristalsLabel",
	"oxygen": "OxygenLabel",
	"nitrogen": "NitrogenLabel",
	"carbon": "CarbonLabel",
	"hydrogen": "HydrogenLabel",
	"copper": "CopperLabel",
	"iron": "IronLabel",
	"aluminum": "AluminumLabel",
	"risium": "RisiumLabel",
}

var _resource_labels: Dictionary = {}


func _ready() -> void:
	_add_resource_icons()


## Puts each resource label next to its icon. If an icon file is missing,
## that label just stays as it was.
func _add_resource_icons() -> void:
	var flow: Control = $HBoxContainer
	for id in RESOURCE_LABELS:
		var label: Label = flow.get_node(RESOURCE_LABELS[id])
		_resource_labels[id] = label
		var texture: Texture2D = _get_icon_texture(id)
		if texture == null:
			continue
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 4)
		flow.add_child(pair)
		flow.move_child(pair, label.get_index())
		label.reparent(pair)
		var icon := TextureRect.new()
		icon.texture = texture
		icon.custom_minimum_size = ICON_SIZE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair.add_child(icon)
		pair.move_child(icon, 0)


func _get_icon_texture(id: String) -> Texture2D:
	if ICONS.has(id) and ResourceLoader.exists(ICONS[id]):
		return load(ICONS[id])
	if ORE_ICONS.has(id) and ResourceLoader.exists(ORE_SHEET):
		var atlas := AtlasTexture.new()
		atlas.atlas = load(ORE_SHEET)
		var cell: Vector2i = ORE_ICONS[id]
		atlas.region = Rect2(cell.x * ORE_CELL, cell.y * ORE_CELL, ORE_CELL, ORE_CELL)
		return atlas
	return null


func update_status(status: Dictionary) -> void:
	$ProgressRow/ProgressBar.value = float(status.get("terraform_progress", 0.0))
	$HBoxContainer/WeekLabel.text = "Week: %s (%s left)" % [status.get("current_week", 1), status.get("remaining_weeks", 0)]
	$HBoxContainer/LevelLabel.text = "Level %s (%s/%s XP)" % [status.get("level", 1), status.get("xp", 0), status.get("xp_needed", 0)]
	for id in _resource_labels:
		_resource_labels[id].text = "%s: %s" % [id.capitalize(), status.get(id, 0)]
	$HBoxContainer/PopulationLabel.text = "Population: %s (housing %s)" % [status.get("population", 0), status.get("housing", 0)]
	$HBoxContainer/MoraleLabel.text = "Morale: %s" % status.get("morale", 0)

	var warning: String = status.get("warning", "")
	$HBoxContainer/WarningLabel.text = warning
	$HBoxContainer/WarningLabel.visible = warning != ""
