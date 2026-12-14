extends Control
## Story intro shown before character select. Edit PAGES to change the story.

signal navigate_requested(screen_name: String)

const PAGES: Array[Dictionary] = [
	{
		"title": "The Empire's Hunger",
		"text": "The Galaktik Empire has spread across the stars, but its engines run on one thing: Risium. When the last rich veins on the old worlds ran dry, the Empire sent colony ships to the edge of known space."
	},
	{
		"title": "A Cold, Silent Moon",
		"text": "You lead one of those colonies: a handful of settlers on an airless moon. The Empire gave you tools, a trickle of supplies and a deadline of 52 weeks. Every week it expects a Risium delivery, and it does not forgive a missed quota."
	},
	{
		"title": "More Than a Mine",
		"text": "But the moon has more to give. Its ground hides ore and ice, and with enough oxygen, nitrogen and water it could become a real home. Terraform the colony to 100% before time runs out, and the moon is yours."
	},
	{
		"title": "Who Will You Become?",
		"text": "Not everyone wants the same future. Blackstone wants rent, the miners want safety, and the settlers just want to breathe. Build, research, listen to your people, and choose what kind of leader you will be."
	}
]

var _page: int = 0
var _title_label: Label
var _text_label: Label
var _page_label: Label
var _next_button: Button


func _ready() -> void:
	resized.connect(queue_redraw)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(760, 0)
	column.add_theme_constant_override("separation", 24)
	center.add_child(column)

	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 44)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title_label)

	_text_label = Label.new()
	_text_label.add_theme_font_size_override("font_size", 26)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.custom_minimum_size = Vector2(760, 200)
	_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_text_label)

	_page_label = Label.new()
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.modulate = Color(1, 1, 1, 0.6)
	column.add_child(_page_label)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	column.add_child(buttons)

	var skip_button := Button.new()
	skip_button.text = "Skip"
	skip_button.custom_minimum_size = Vector2(140, 52)
	skip_button.pressed.connect(_finish)
	buttons.add_child(skip_button)

	_next_button = Button.new()
	_next_button.custom_minimum_size = Vector2(200, 52)
	_next_button.pressed.connect(_on_next_pressed)
	buttons.add_child(_next_button)

	_show_page()


func _show_page() -> void:
	var page: Dictionary = PAGES[_page]
	_title_label.text = page["title"]
	_text_label.text = page["text"]
	_page_label.text = "%d / %d" % [_page + 1, PAGES.size()]
	_next_button.text = "Begin" if _page == PAGES.size() - 1 else "Next"


func _on_next_pressed() -> void:
	if _page < PAGES.size() - 1:
		_page += 1
		_show_page()
	else:
		_finish()


func _finish() -> void:
	navigate_requested.emit("character_select")


## Dark space with a scatter of stars.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.08))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 160:
		var star_position := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		var brightness: float = rng.randf_range(0.3, 1.0)
		var star_size: float = 2.0 if rng.randf() < 0.85 else 3.0
		draw_rect(Rect2(star_position, Vector2(star_size, star_size)), Color(brightness, brightness, brightness))
