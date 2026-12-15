extends Node
class_name SoundManager

## Colorfolk - Sound Manager
## Manages all audio: music, SFX, dynamic audio

## Audio buses (configured in Project Settings > Audio)
const BUS_MASTER = "Master"
const BUS_MUSIC = "Music"
const BUS_SFX = "SFX"
const BUS_UI = "UI"

## Sound events
signal music_changed(music_name: String)

## Music tracks
@export var music_tracks: Dictionary = {}

## SFX samples
@export var sfx_samples: Dictionary = {}

## Current state
var current_music: String = ""
var music_volume: float = 0.7
var sfx_volume: float = 0.8
var ui_volume: float = 0.9

func _ready() -> void:
	# Set default bus volumes
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_MUSIC), linear_to_db(music_volume))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_SFX), linear_to_db(sfx_volume))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_UI), linear_to_db(ui_volume))

## Music management
func play_music(track_name: String, fade_time: float = 1.0) -> void:
	if not music_tracks.has(track_name):
		push_error("Music track not found: %s" % track_name)
		return
	
	if current_music == track_name:
		return
	
	var track = music_tracks[track_name]
	if not track:
		push_error("Music track resource missing: %s" % track_name)
		return
	
	# Fade out current music
	if current_music != "":
		fade_out_music(0.5)
		await get_tree().create_timer(0.5).timeout
	
	# Play new track
	AudioServer.play_stream(track, AudioServer.get_bus_index(BUS_MUSIC))
	current_music = track_name
	music_changed.emit(track_name)

func fade_out_music(fade_time: float = 1.0) -> void:
	if current_music == "":
		return
	
	var tween = create_tween()
	tween.tween_callback(Callable(AudioServer, "set_bus_volume_db").bind(AudioServer.get_bus_index(BUS_MUSIC), linear_to_db(0.0)))
		# Note: Godot 4 tween for bus volume needs different approach
	
	# Simple approach: just stop
	AudioServer.stop_bus(AudioServer.get_bus_index(BUS_MUSIC))
	current_music = ""

func stop_music() -> void:
	AudioServer.stop_bus(AudioServer.get_bus_index(BUS_MUSIC))
	current_music = ""

func set_music_volume(volume: float) -> void:
	music_volume = clamp(volume, 0.0, 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_MUSIC), linear_to_db(music_volume))

## SFX management
func play_sfx(sfx_name: String, volume: float = 1.0, pitch: float = 1.0) -> AudioStreamPlayer3D:
	if not sfx_samples.has(sfx_name):
		push_warning("SFX not found: %s" % sfx_name)
		return null
	
	var sample = sfx_samples[sfx_name]
	if not sample:
		push_error("SFX resource missing: %s" % sfx_name)
		return null
	
	var player = AudioStreamPlayer3D.new()
	player.stream = sample
	player.volume_db = linear_to_db(sfx_volume * volume)
	player.pitch_scale = pitch
	player.bus = BUS_SFX
	
	# Add to scene temporarily
	get_tree().root.add_child(player)
	player.play()
	
	# Auto-cleanup
	var timer = Timer.new()
	timer.one_shot = true
	timer.wait_time = sample.get_length() / pitch + 0.1
	player.add_child(timer)
	timer.timeout.connect(player.queue_free.bind())
	timer.start()
	
	return player

func play_sfx_2d(sfx_name: String, volume: float = 1.0, pitch: float = 1.0) -> AudioStreamPlayer:
	if not sfx_samples.has(sfx_name):
		push_warning("SFX not found: %s" % sfx_name)
		return null
	
	var sample = sfx_samples[sfx_name]
	if not sample:
		push_error("SFX resource missing: %s" % sfx_name)
		return null
	
	var player = AudioStreamPlayer.new()
	player.stream = sample
	player.volume_db = linear_to_db(sfx_volume * volume)
	player.pitch_scale = pitch
	player.bus = BUS_SFX
	
	get_tree().root.add_child(player)
	player.play()
	
	var timer = Timer.new()
	timer.one_shot = true
	timer.wait_time = sample.get_length() / pitch + 0.1
	player.add_child(timer)
	timer.timeout.connect(player.queue_free.bind())
	timer.start()
	
	return player

func set_sfx_volume(volume: float) -> void:
	sfx_volume = clamp(volume, 0.0, 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_SFX), linear_to_db(sfx_volume))

## UI sounds
func play_ui_sfx(sfx_name: String) -> void:
	play_sfx_2d(sfx_name, ui_volume)

func set_ui_volume(volume: float) -> void:
	ui_volume = clamp(volume, 0.0, 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_UI), linear_to_db(ui_volume))

## Utility
static func linear_to_db(linear: float) -> float:
	if linear <= 0.0:
		return -80.0
	return 20.0 * log10(linear)

static func db_to_linear(db: float) -> float:
	return pow(10.0, db / 20.0)

## Game-specific sounds
func play_house_complete() -> void:
	play_sfx_2d("house_complete")

func play_character_enter() -> void:
	play_sfx_2d("character_enter")

func play_character_step() -> void:
	play_sfx_2d("step", 0.3)

func play_bank_sound() -> void:
	play_sfx_2d("bank")

func play_level_complete() -> void:
	play_sfx_2d("level_complete")

func play_button_click() -> void:
	play_ui_sfx("button_click")

func play_button_hover() -> void:
	play_ui_sfx("button_hover")

## Dynamic music based on game state
func update_dynamic_music(game_state: Dictionary) -> void:
	# Could implement adaptive music based on:
	# - Number of houses completed
	# - Bank usage
	# - Time pressure
	# - etc.
	pass