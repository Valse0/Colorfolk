extends Control
class_name LevelSelectUI

## Colorfolk - Level Selection UI
## Displays available levels with star ratings and lock states

@onready var level_grid = %LevelGrid
@onready var level_button_template = %LevelButtonTemplate
@onready var back_button = %BackButton
@onready var title_label = %TitleLabel

## Signals
signal level_selected(level_index: int)
signal back_pressed()

var current_level_data: Array[Dictionary] = []

func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	_refresh_level_list()

func _refresh_level_list() -> void:
	# Clear existing buttons
	for child in level_grid.get_children():
		child.queue_free()
	
	# Load level data for all 10 levels
	for i in range(1, 11):
		var path = "res://levels/level_%02d.tres" % i
		var level = load(path)
		
		if level:
			var btn = level_button_template.duplicate()
			btn.name = "LevelBtn_%d" % i
			level_grid.add_child(btn)
			
			# Set button text
			var label = btn.get_node("Label")
			if label:
				label.text = str(i)
			
			# Set star rating (placeholder - would come from save data)
			var stars = _get_stars_for_level(i)
			var stars_container = btn.get_node("StarsContainer")
			if stars_container:
				_set_stars(stars_container, stars)
			
			# Lock state
			var locked = i > 1  # Only level 1 unlocked initially
			btn.disabled = locked
			if locked:
				btn.add_theme_stylebox_override("disabled", _get_locked_stylebox())
			
			# Connect button
			btn.pressed.connect(_on_level_button_pressed.bind(i))
	
	# Update title
	title_label.text = "LEVEL SELECT"

func _get_stars_for_level(level_index: int) -> int:
	# TODO: Load from save file
	# For now, return based on level index
	if level_index <= 3:
		return 3
	elif level_index <= 6:
		return 2
	else:
		return 1

func _set_stars(container: HBoxContainer, stars: int) -> void:
	for i in range(3):
		var star = container.get_child(i) if i < container.get_child_count() else null
		if not star:
			star = TextureRect.new()
			star.texture = load("res://assets/ui/star_empty.png") if i >= stars else load("res://assets/ui/star_filled.png")
			star.set_custom_minimum_size(Vector2(24, 24))
			container.add_child(star)
		else:
			# Update texture
			star.texture = load("res://assets/ui/star_empty.png") if i >= stars else load("res://assets/ui/star_filled.png")

func _get_locked_stylebox() -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.3, 0.3, 0.3, 0.8)
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_color = Color(0.5, 0.5, 0.5)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	return sb

func _on_level_button_pressed(level_index: int) -> void:
	level_selected.emit(level_index)

func _on_back_pressed() -> void:
	back_pressed.emit()