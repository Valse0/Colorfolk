extends Control
class_name LevelProgressionUI

## Colorfolk - Level Progression UI
## Shows level map with progress, stars, and unlock states

@onready var map_container = %MapContainer
@onready var level_button_template = %LevelButtonTemplate
@onready var back_button = %BackButton
@onready var current_level_label = %CurrentLevelLabel
@onready var total_stars_label = %TotalStarsLabel
@onready var scroll_container = %ScrollContainer

## Signals
signal level_selected(level_index: int)
signal back_pressed

var current_level: int = 1

func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	_refresh_map()

func _refresh_map() -> void:
	# Clear existing buttons
	for child in map_container.get_children():
		child.queue_free()
	
	# Update stats
	var save = SaveSystem.load_game()
	current_level_label.text = "Level: %d" % save.current_level
	var total_stars = 0
	for stars in save.level_stars.values():
		total_stars += stars
	total_stars_label.text = "Total Stars: %d / 30" % total_stars
	
	# Load all 10 levels
	for i in range(1, 11):
		var path = "res://levels/level_%02d.tres" % i
		var level = load(path)
		
		if not level:
			continue
		
		var btn = level_button_template.duplicate()
		btn.name = "LevelBtn_%d" % i
		map_container.add_child(btn)
		
		# Set level number
		var number_label = btn.get_node("NumberLabel")
		if number_label:
			number_label.text = str(i)
		
		# Set stars
		var stars = SaveSystem.get_stars_for_level(i)
		var stars_container = btn.get_node("StarsContainer")
		if stars_container:
			_set_stars(stars_container, stars)
		
		# Lock state
		var locked = i > save.current_level
		btn.disabled = locked
		if locked:
			btn.add_theme_stylebox_override("disabled", _get_locked_stylebox())
		
		# Set level name
		var name_label = btn.get_node("NameLabel")
		if name_label:
			name_label.text = level.level_index.to_string()  # or custom name
		
		# Connect button
		btn.pressed.connect(_on_level_button_pressed.bind(i))

func _set_stars(container: HBoxContainer, stars: int) -> void:
	for i in range(3):
		var star = container.get_child(i) if i < container.get_child_count() else null
		if not star:
			star = TextureRect.new()
			star.custom_minimum_size = Vector2(24, 24)
			container.add_child(star)
		
		if i < stars:
			star.texture = load("res://assets/ui/star_filled.png")
		else:
			star.texture = load("res://assets/ui/star_empty.png")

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