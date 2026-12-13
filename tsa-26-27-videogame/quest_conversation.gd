extends Control
## Plays a villager's dialogue from ContentDB, then offers their quest.
## GameRoot calls start_conversation() and forwards accept/decline to GameState.

signal quest_accepted(quest: Dictionary)
signal quest_declined(quest: Dictionary)

const CONTENT := "DimBackground/CenterContainer/ConversationPanel/MarginContainer/Content/"

## Villager portraits are Assets/Characters/portraits/<character_id>.png.
const PORTRAIT_DIR := "res://Assets/Characters/portraits/"
## The player's portrait is their chosen leader class, one frame of this sheet.
const PLAYER_SHEET := "res://Assets/Characters/spritesheet_512x128.png"
const PLAYER_FRAME := Vector2(128, 128)
const PLAYER_COLUMN := {"commander": 0, "engineer": 1, "scientist": 2, "diplomat": 3}
const PORTRAIT_SIZE := Vector2(128, 128)
const DIMMED := Color(0.45, 0.45, 0.45)

@onready var speaker_name: Label = get_node(CONTENT + "SpeakerName")
@onready var dialogue_text: Label = get_node(CONTENT + "DialogueText")
@onready var portrait: TextureRect = get_node(CONTENT + "SpeakerRow/Portrait")

@onready var quest_summary: VBoxContainer = get_node(CONTENT + "QuestSummary")
@onready var quest_title: Label = get_node(CONTENT + "QuestSummary/QuestTitle")
@onready var objective_text: Label = get_node(CONTENT + "QuestSummary/ObjectiveText")
@onready var deadline_text: Label = get_node(CONTENT + "QuestSummary/DeadlineText")
@onready var reward_text: Label = get_node(CONTENT + "QuestSummary/RewardText")

@onready var continue_button: Button = get_node(CONTENT + "Buttons/ContinueButton")
@onready var accept_button: Button = get_node(CONTENT + "Buttons/AcceptButton")
@onready var decline_button: Button = get_node(CONTENT + "Buttons/DeclineButton")

var player_portrait: TextureRect
var current_quest: Dictionary = {}
var dialogue_lines: Array = []
var line_index: int = 0


func _ready() -> void:
	_setup_portraits()
	continue_button.pressed.connect(_on_continue_pressed)
	accept_button.pressed.connect(_on_accept_pressed)
	decline_button.pressed.connect(_on_decline_pressed)

	# Lets this scene run on its own (F6) for testing with a random quest.
	if get_tree().current_scene == self:
		GameState.start_preview_game_if_needed()
		start_conversation(ContentDB.get_random_villager_quest())
	else:
		hide()


func start_conversation(quest: Dictionary) -> void:
	current_quest = quest
	dialogue_lines = ContentDB.get_dialogue(str(quest.get("id", "")))
	line_index = 0

	_load_portraits(str(quest.get("character_id", "")))

	quest_summary.hide()
	accept_button.hide()
	decline_button.hide()
	continue_button.show()

	if dialogue_lines.is_empty():
		_show_quest_offer()
	else:
		_show_current_line()

	show()


## Villager on the left, the player's leader on the right, facing each other.
func _setup_portraits() -> void:
	_style_portrait(portrait)
	var row: Control = portrait.get_parent()
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	player_portrait = TextureRect.new()
	_style_portrait(player_portrait)
	player_portrait.flip_h = true
	row.add_child(player_portrait)


func _style_portrait(art: TextureRect) -> void:
	art.custom_minimum_size = PORTRAIT_SIZE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED


func _load_portraits(character_id: String) -> void:
	var villager_path: String = PORTRAIT_DIR + character_id + ".png"
	if ResourceLoader.exists(villager_path):
		portrait.texture = load(villager_path)
	else:
		var character: Dictionary = ContentDB.get_character_by_id(character_id)
		var fallback: String = str(character.get("portrait", ContentDB.DEFAULT_PORTRAIT))
		if ResourceLoader.exists(fallback):
			portrait.texture = load(fallback)

	var class_id: String = GameState.selected_character
	player_portrait.visible = PLAYER_COLUMN.has(class_id) and ResourceLoader.exists(PLAYER_SHEET)
	if player_portrait.visible:
		var atlas := AtlasTexture.new()
		atlas.atlas = load(PLAYER_SHEET)
		atlas.region = Rect2(Vector2(PLAYER_COLUMN[class_id] * PLAYER_FRAME.x, 0), PLAYER_FRAME)
		player_portrait.texture = atlas


## Dims whoever is not talking.
func _focus_speaker(player_speaking: bool) -> void:
	portrait.modulate = DIMMED if player_speaking else Color.WHITE
	player_portrait.modulate = Color.WHITE if player_speaking else DIMMED


func _show_current_line() -> void:
	var line: Dictionary = dialogue_lines[line_index]
	speaker_name.text = line.get("speaker", "Unknown")
	dialogue_text.text = line.get("text", "")
	_focus_speaker(line.get("speaker", "") == "You")


func _on_continue_pressed() -> void:
	if line_index < dialogue_lines.size() - 1:
		line_index += 1
		_show_current_line()
	else:
		_show_quest_offer()


func _show_quest_offer() -> void:
	speaker_name.text = "Quest Request"
	_focus_speaker(false)
	dialogue_text.text = current_quest.get("description", "")

	quest_title.text = current_quest.get("title", "New Request")
	objective_text.text = "Goal: " + current_quest.get("objective", "")
	deadline_text.text = "Deadline: In %s week(s)" % str(current_quest.get("deadline_weeks", 0))
	reward_text.text = "Reward: " + current_quest.get("reward", "")

	continue_button.hide()
	quest_summary.show()
	accept_button.show()
	decline_button.show()


func _on_accept_pressed() -> void:
	hide()
	quest_accepted.emit(current_quest)


func _on_decline_pressed() -> void:
	hide()
	quest_declined.emit(current_quest)
