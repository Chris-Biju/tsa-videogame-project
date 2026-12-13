extends Control
## Popup describing this week's event (GameState.current_event).
## GameRoot shows it after the week report and when the event banner is clicked.

signal continue_pressed

const CONTENT := "Background/CenterContainer/EventPanel/EventMargin/EventContent/"

## Event pictures: Assets/UI/events/<event id>.png, unless listed here.
const EVENT_ART_DIR := "res://Assets/UI/events/"
const EVENT_ART_OVERRIDE := {
	"dust_storm_damage": "res://Assets/UI/dust_storm.png",
}
const EVENT_ART_SIZE := Vector2(200, 200)

@onready var event_type: Label = get_node(CONTENT + "EventType")
@onready var event_title: Label = get_node(CONTENT + "EventTitle")
@onready var event_description: Label = get_node(CONTENT + "EventDescription")
@onready var event_effect: Label = get_node(CONTENT + "EventEffect")
@onready var continue_button: Button = get_node(CONTENT + "ContinueButton")


var event_art: TextureRect


func _ready() -> void:
	_setup_event_art()
	continue_button.pressed.connect(_on_continue_button_pressed)

	# Lets this scene run on its own (F6) for testing with a random event.
	if get_tree().current_scene == self:
		show_event(ContentDB.get_random_weekly_event())
	else:
		hide()


func _setup_event_art() -> void:
	event_art = TextureRect.new()
	event_art.custom_minimum_size = EVENT_ART_SIZE
	event_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	event_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	event_art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var content: Control = get_node(CONTENT.trim_suffix("/"))
	content.add_child(event_art)
	content.move_child(event_art, 0)


func _load_event_art(event_id: String) -> void:
	var path: String = EVENT_ART_OVERRIDE.get(event_id, EVENT_ART_DIR + event_id + ".png")
	event_art.visible = ResourceLoader.exists(path)
	if event_art.visible:
		event_art.texture = load(path)


func show_event(event: Dictionary) -> void:
	_load_event_art(str(event.get("id", "")))
	event_type.text = event.get("type", "WEEKLY EVENT")
	event_title.text = event.get("title", "Unknown Event")
	event_description.text = event.get("description", "")
	# "result" is filled in by GameState once the event has been applied.
	event_effect.text = "Effect: " + str(event.get("result", event.get("effect_description", "No effect listed.")))
	show()


func _on_continue_button_pressed() -> void:
	hide()
	continue_pressed.emit()
