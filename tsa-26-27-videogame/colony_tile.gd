extends Panel
## One clickable map cell. Purely visual: ColonyMap tells it what to show
## based on GameState, and it reports clicks with the selected signal.

signal selected(tile_position: Vector2i)

const BUILDING_SCENE = preload("res://Building.tscn")
const SELECTED_TINT := Color(1.0, 1.0, 0.55)

## Moon ground: moon_ground.png holds two 128x128 looks side by side. Swap the path
## to change the look of every tile.
const GROUND_SHEET := "res://Assets/Terrain/moon_ground.png"
const GROUND_CELL := 128

## Selection frame and the damaged / unstable warning icons.
const SELECTION_ART := "res://Assets/UI/selection_border.png"
const DAMAGED_ART := "res://Assets/UI/condition_damaged.png"
const UNSTABLE_ART := "res://Assets/UI/condition_unstable.png"

## Shown instead of the ground on tiles that have not been bought yet.
const LOCKED_ART := "res://Assets/Terrain/locked_tile.png"

## Building pictures already loaded and cropped, keyed by building id.
static var _art_cache: Dictionary = {}

@export var terrain_texture: Texture2D

var tile_position: Vector2i = Vector2i.ZERO
var terrain_name: String = "Flat"
var building_id: String = ""
var building_name: String = ""
var building_status: String = ""
var is_locked: bool = false

var _building_visual = null


func _ready() -> void:
	$TerrainSprite.texture = _make_ground_texture(terrain_texture, _ground_variant())
	$BuildingSprite.visible = false
	$ConditionIcon.visible = false
	$SelectionBorder.visible = false
	if ResourceLoader.exists(SELECTION_ART):
		$SelectionBorder.texture = load(SELECTION_ART)


## Locked tiles show the padlock picture; unlocked ones show the ground.
func set_locked(value: bool) -> void:
	if value == is_locked:
		return
	is_locked = value
	if value and ResourceLoader.exists(LOCKED_ART):
		$TerrainSprite.texture = load(LOCKED_ART)
	else:
		$TerrainSprite.texture = _make_ground_texture(terrain_texture, _ground_variant())


func set_selected(value: bool) -> void:
	$SelectionBorder.visible = value
	$TerrainSprite.modulate = SELECTED_TINT if value else Color.WHITE


func set_building(texture: Texture2D) -> void:
	$BuildingSprite.texture = texture
	$BuildingSprite.visible = texture != null


func has_building() -> bool:
	return building_id != ""


func display_building(id: String, display_name: String, status: String) -> void:
	if _building_visual == null or building_id != id:
		clear_building()
		_building_visual = BUILDING_SCENE.instantiate()
		add_child(_building_visual)
		_building_visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_building_visual.setup(id, display_name, _get_building_art(id))
	building_id = id
	building_name = display_name
	building_status = status
	_building_visual.set_status(status)
	$ConditionIcon.texture = _condition_art(status)
	$ConditionIcon.visible = status != GameState.STATUS_OPERATIONAL


## Loads Assets/Buildings/<id>.png and crops away its transparent padding so the
## building fills the tile. Returns null when there is no picture for this id.
static func _get_building_art(id: String) -> Texture2D:
	if _art_cache.has(id):
		return _art_cache[id]
	var art: Texture2D = null
	var path := "res://Assets/Buildings/%s.png" % id
	if ResourceLoader.exists(path):
		var full: Texture2D = load(path)
		var used: Rect2i = full.get_image().get_used_rect()
		if used.size.x > 0 and used.size.y > 0:
			var atlas := AtlasTexture.new()
			atlas.atlas = full
			atlas.region = Rect2(used)
			art = atlas
		else:
			art = full
	_art_cache[id] = art
	return art


## Warning icon for a damaged or unstable building, or null when there is none.
static func _condition_art(status: String) -> Texture2D:
	var path := ""
	match status:
		GameState.STATUS_DAMAGED:
			path = DAMAGED_ART
		GameState.STATUS_UNSTABLE:
			path = UNSTABLE_ART
	if path != "" and ResourceLoader.exists(path):
		return load(path)
	return null


## The tile's ground picture, or the fallback if the sheet is missing.
## Two moon looks, mixed so neighbouring tiles differ.
func _ground_variant() -> int:
	return (tile_position.x * 3 + tile_position.y * 5) % 2


static func _make_ground_texture(fallback: Texture2D, variant: int = 0) -> Texture2D:
	if not ResourceLoader.exists(GROUND_SHEET):
		return fallback
	var atlas := AtlasTexture.new()
	atlas.atlas = load(GROUND_SHEET)
	atlas.region = Rect2(variant * GROUND_CELL, 0, GROUND_CELL, GROUND_CELL)
	return atlas


func clear_building() -> void:
	if _building_visual != null:
		_building_visual.queue_free()
		_building_visual = null
	building_id = ""
	building_name = ""
	building_status = ""
	$ConditionIcon.visible = false


func _on_click_area_pressed() -> void:
	selected.emit(tile_position)
