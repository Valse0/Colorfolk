extends Node
class_name SaveSystem

## Colorfolk - Save System
## Manages game progress, settings, and player data

const SAVE_FILE = "user://save.dat"
const SETTINGS_FILE = "user://settings.cfg"

## Save data structure
class SaveData:
	var version: int = 1
	var completed_levels: Array[int] = []  # Level indices (1-10)
	var level_stars: Dictionary = {}  # level_index -> stars (1-3)
	var total_playtime: float = 0.0
	var jokers_owned: Dictionary = {}  # JokerType -> count
	var statistics: Dictionary = {}
	var current_level: int = 1
	var last_played: int = 0  # Unix timestamp

## Settings structure
class SettingsData:
	var music_volume: float = 0.7
	var sfx_volume: float = 0.8
	var ui_volume: float = 0.9
	var language: String = "tr"
	var show_tutorial: bool = true
	var reduced_motion: bool = false
	var haptic_feedback: bool = true

func _ready() -> void:
	pass

## Save game
func save_game(data: SaveData) -> bool:
	data.last_played = Time.get_unix_time_from_system()
	data.version = 1
	
	var file = FileAccess.open(SAVE_FILE, FileAccess.WRITE)
	if not file:
		push_error("Could not open save file for writing")
		return false
	
	var json = JSON.stringify(data, "\t")
	file.store_string(json)
	file.close()
	
	print("Game saved successfully")
	return true

## Load game
func load_game() -> SaveData:
	var file = FileAccess.open(SAVE_FILE, FileAccess.READ)
	if not file:
		print("No save file found, creating new")
		return _create_default_save()
	
	var json = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json)
	if data.error != OK:
		push_error("Failed to parse save file: %s" % data.error)
		return _create_default_save()
	
	var save_data = SaveData.new()
	_fill_save_data(save_data, data)
	
	print("Game loaded successfully")
	return save_data

func _create_default_save() -> SaveData:
	var data = SaveData.new()
	data.completed_levels = []
	data.level_stars = {}
	data.total_playtime = 0.0
	data.jokers_owned = {}
	data.statistics = {
		total_moves: 0,
		total_restarts: 0,
		total_jokers_used: 0,
		perfect_levels: 0
	}
	data.current_level = 1
	data.last_played = Time.get_unix_time_from_system()
	return data

func _fill_save_data(save_data: SaveData, dict: Dictionary) -> void:
	save_data.version = dict.get("version", 1)
	save_data.completed_levels = dict.get("completed_levels", [])
	save_data.level_stars = dict.get("level_stars", {})
	save_data.total_playtime = dict.get("total_playtime", 0.0)
	save_data.jokers_owned = dict.get("jokers_owned", {})
	save_data.statistics = dict.get("statistics", {})
	save_data.current_level = dict.get("current_level", 1)
	save_data.last_played = dict.get("last_played", 0)

## Save settings
func save_settings(data: SettingsData) -> bool:
	var config = ConfigFile.new()
	
	config.set_value("audio", "music_volume", data.music_volume)
	config.set_value("audio", "sfx_volume", data.sfx_volume)
	config.set_value("audio", "ui_volume", data.ui_volume)
	config.set_value("game", "language", data.language)
	config.set_value("game", "show_tutorial", data.show_tutorial)
	config.set_value("game", "reduced_motion", data.reduced_motion)
	config.set_value("game", "haptic_feedback", data.haptic_feedback)
	
	var err = config.save(SETTINGS_FILE)
	if err != OK:
		push_error("Failed to save settings: %s" % err)
		return false
	
	return true

## Load settings
func load_settings() -> SettingsData:
	var config = ConfigFile.new()
	var err = config.load(SETTINGS_FILE)
	
	var data = SettingsData.new()
	
	if err == OK:
		data.music_volume = config.get_value("audio", "music_volume", data.music_volume)
		data.sfx_volume = config.get_value("audio", "sfx_volume", data.sfx_volume)
		data.ui_volume = config.get_value("audio", "ui_volume", data.ui_volume)
		data.language = config.get_value("game", "language", data.language)
		data.show_tutorial = config.get_value("game", "show_tutorial", data.show_tutorial)
		data.reduced_motion = config.get_value("game", "reduced_motion", data.reduced_motion)
		data.haptic_feedback = config.get_value("game", "haptic_feedback", data.haptic_feedback)
	else:
		print("No settings file found, using defaults")
	
	return data

## Level completion
func on_level_completed(level_index: int, stars: int) -> void:
	var save = load_game()
	
	if not save.completed_levels.has(level_index):
		save.completed_levels.append(level_index)
	
	save.level_stars[str(level_index)] = stars
	save.current_level = max(save.current_level, level_index + 1)
	
	# Update statistics
	save.statistics.total_moves = save.statistics.get("total_moves", 0)  # Would be updated during play
	
	if stars == 3:
		save.statistics.perfect_levels = save.statistics.get("perfect_levels", 0) + 1
	
	save_game(save)

func add_joker(joker_type: int) -> void:
	var save = load_game()
	var key = str(joker_type)
	save.jokers_owned[key] = save.jokers_owned.get(key, 0) + 1
	save_game(save)

func use_joker(joker_type: int) -> bool:
	var save = load_game()
	var key = str(joker_type)
	var count = save.jokers_owned.get(key, 0)
	
	if count <= 0:
		return false
	
	save.jokers_owned[key] = count - 1
	save.statistics.total_jokers_used = save.statistics.get("total_jokers_used", 0) + 1
	save_game(save)
	return true

func get_joker_count(joker_type: int) -> int:
	var save = load_game()
	return save.jokers_owned.get(str(joker_type), 0)

func get_stars_for_level(level_index: int) -> int:
	var save = load_game()
	return save.level_stars.get(str(level_index), 0)

func is_level_completed(level_index: int) -> bool:
	var save = load_game()
	return save.completed_levels.has(level_index)

func get_current_level() -> int:
	var save = load_game()
	return save.current_level

func get_statistics() -> Dictionary:
	var save = load_game()
	return save.statistics

func reset_save() -> void:
	var dir = DirAccess.open("user://")
	if dir.file_exists("save.dat"):
		dir.remove("save.dat")
	print("Save file deleted")