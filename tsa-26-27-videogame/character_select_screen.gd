extends Control
## Leader selection. Card text comes from ContentDB.PLAYER_CLASSES; confirming
## emits character_confirmed and GameRoot starts the game in GameState.

signal character_confirmed(class_id: String)

const SELECTED_TINT := Color(1.0, 0.9, 0.4)

## Character art: one 128x128 frame per class in a single sprite sheet.
const PORTRAIT_SHEET := "res://Assets/Characters/spritesheet_512x128.png"
const PORTRAIT_FRAME := Vector2(128, 128)
const PORTRAIT_COLUMN := {"commander": 0, "engineer": 1, "scientist": 2, "diplomat": 3}

## Maps each class id to its card's content container in the scene.
@onready var cards: Dictionary = {
	"engineer": $maincontainer/cardscontainer/engineercard/engineercontent,
	"scientist": $maincontainer/cardscontainer/scientistcard/scientistcontent,
	"diplomat": $maincontainer/cardscontainer/diplomatcard/diplomatcontent,
	"commander": $maincontainer/cardscontainer/commandercard/VBoxContainer,
}
@onready var confirm_button: Button = $button

var selected_character: String = ""


func _ready() -> void:
	for class_id in cards:
		var content: Control = cards[class_id]
		var player_class: Dictionary = ContentDB.get_player_class(class_id)
		content.get_node("title").text = player_class.get("name", class_id.capitalize())
		_add_portrait(content, class_id)
		_add_description(content, player_class)
		content.get_node("button").pressed.connect(select_character.bind(class_id))

	confirm_button.pressed.connect(confirm_selection)
	confirm_button.disabled = true


## Shows the class's sprite inside the card's grey portrait box.
func _add_portrait(content: Control, class_id: String) -> void:
	if not PORTRAIT_COLUMN.has(class_id) or not ResourceLoader.exists(PORTRAIT_SHEET):
		return
	var atlas := AtlasTexture.new()
	atlas.atlas = load(PORTRAIT_SHEET)
	atlas.region = Rect2(Vector2(PORTRAIT_COLUMN[class_id] * PORTRAIT_FRAME.x, 0), PORTRAIT_FRAME)
	var art := TextureRect.new()
	art.texture = atlas
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.get_node("portrait").add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _add_description(content: Control, player_class: Dictionary) -> void:
	var stats: Dictionary = player_class.get("starting_stats", {})
	var stat_lines: PackedStringArray = []
	for stat in stats:
		stat_lines.append("%s %d" % [str(stat).capitalize(), int(stats[stat])])
	var description := Label.new()
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size = Vector2(180, 0)
	description.add_theme_font_size_override("font_size", 16)
	description.text = "%s\nBonus: %s\n%s" % [
		player_class.get("perk", ""),
		ContentDB.format_cost(player_class.get("starting_bonus", {})),
		"\n".join(stat_lines)
	]
	content.add_child(description)
	content.move_child(description, content.get_node("button").get_index())


func select_character(class_id: String) -> void:
	selected_character = class_id
	for id in cards:
		cards[id].get_parent().modulate = SELECTED_TINT if id == class_id else Color.WHITE
	confirm_button.disabled = false
	confirm_button.text = "CONFIRM: %s" % ContentDB.get_player_class(class_id).get("name", class_id)


func confirm_selection() -> void:
	if selected_character != "":
		character_confirmed.emit(selected_character)
