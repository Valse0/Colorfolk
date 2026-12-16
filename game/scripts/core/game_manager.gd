extends Node

## Colorfolk - Main Game Manager (Autoload Singleton)
## Coordinates game state, level loading, and system integration.

signal level_started(level_index: int)
signal level_completed(level_index: int, stars: int)
signal level_failed(level_index: int)
signal house_completed(house_id: int, color_index: int)

## Configuration
@export var start_level_index: int = 1
@export var max_levels: int = 10

## Internal state
var current_level_index: int = 0
var current_level = null
var is_playing: bool = false
var is_paused: bool = false

## System references (loaded dynamically to avoid autoload order issues)
var simulation = null
var level_validator = null
var solver = null

## ID generators
var _next_character_id: int = 0
var _next_house_id: int = 0
var _next_group_id: int = 0

func _ready() -> void:
	# Initialize systems (load classes dynamically to avoid autoload order issues)
	var SimulationClass = load("res://scripts/core/simulation.gd")
	var LevelValidatorClass = load("res://scripts/core/level_validator.gd")
	var SolverClass = load("res://scripts/core/solver.gd")
	
	simulation = SimulationClass.new()
	level_validator = LevelValidatorClass
	solver = SolverClass.new()
	
	# Connect simulation signals
	simulation.house_completed.connect(_on_house_completed)
	simulation.level_completed.connect(_on_level_completed)
	simulation.level_failed.connect(_on_level_failed)
	
	# Load starting level
	start_level(start_level_index)

func start_level(level_index: int) -> void:
	current_level_index = level_index
	current_level = load("res://levels/level_%02d.tres" % level_index)
	
	if not current_level:
		push_error("Could not load level: %d" % level_index)
		return
	
	# Validate level
	var validation = level_validator.validate(current_level)
	if not validation.get("valid", false):
		push_error("Level %d validation failed: %s" % [level_index, validation.get("errors", [])])
		return
	
	if not validation.get("solvable", false):
		push_warning("Level %d may not be solvable" % level_index)
	
	# Initialize simulation
	simulation.initialize(current_level)
	
	# Reset ID generators
	_next_character_id = 0
	_next_house_id = 0
	_next_group_id = 0
	
	is_playing = true
	is_paused = false
	
	level_started.emit(level_index)

func pause_game() -> void:
	is_paused = true

func resume_game() -> void:
	is_paused = false

func end_level(success: bool) -> void:
	is_playing = false
	if success:
		var stars = _calculate_stars()
		level_completed.emit(current_level_index, stars)
	else:
		level_failed.emit(current_level_index)

func _calculate_stars() -> int:
	# Rule 13: star based on max bank usage
	# This is simplified - real implementation would track max bank usage during play
	var max_bank_used = 0
	for group in simulation.get_bank_groups():
		max_bank_used = max(max_bank_used, 1)  # Simplified
	
	if max_bank_used <= 1:
		return 3
	elif max_bank_used <= 3:
		return 2
	else:
		return 1

func next_level() -> void:
	if current_level_index < max_levels:
		start_level(current_level_index + 1)
	else:
		print("All levels completed!")

func retry_level() -> void:
	start_level(current_level_index)

func _on_house_completed(house_id: int) -> void:
	var houses = simulation.get_houses()
	for h in houses:
		if h.id == house_id:
			house_completed.emit(house_id, h.color_index)
			break

func _on_level_completed() -> void:
	print("Level %d completed!" % current_level_index)
	end_level(true)

func _on_level_failed() -> void:
	print("Level %d failed!" % current_level_index)
	end_level(false)

func generate_character_id() -> int:
	var id = _next_character_id
	_next_character_id += 1
	return id

func generate_house_id() -> int:
	var id = _next_house_id
	_next_house_id += 1
	return id

func generate_group_id() -> int:
	var id = _next_group_id
	_next_group_id += 1
	return id

func get_simulation():
	return simulation

func get_current_level():
	return current_level

func is_level_solvable() -> bool:
	if not current_level:
		return false
	var validation = level_validator.validate(current_level)
	return validation.get("solvable", false)