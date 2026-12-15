extends Node

## Colorfolk - Oyun Yöneticisi
## Mantık ve görsel ayrımı: Bu sınıf sadece oyun mantığını tutar, görselden bağımsızdır.

signal level_completed(level_index: int)
signal level_failed(level_index: int)
signal house_completed(house_id: int, color_index: int)
signal character_entered_house(character_id: int, house_id: int)

@export var current_level_index: int = 0
@export var max_levels: int = 30

## Oyun durumu
var is_playing: bool = false
var is_paused: bool = false

## Benzersiz ID sayaçları
var _next_character_id: int = 0
var _next_house_id: int = 0
var _next_group_id: int = 0

func _ready() -> void:
	randomize()

func start_level(level_index: int) -> void:
	current_level_index = level_index
	is_playing = true
	is_paused = false
	_next_character_id = 0
	_next_house_id = 0
	_next_group_id = 0
	# Level verisi LevelData'dan yüklenecek

func pause_game() -> void:
	is_paused = true

func resume_game() -> void:
	is_paused = false

func end_level(success: bool) -> void:
	is_playing = false
	if success:
		level_completed.emit(current_level_index)
	else:
		level_failed.emit(current_level_index)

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

func reset_ids() -> void:
	_next_character_id = 0
	_next_house_id = 0
	_next_group_id = 0