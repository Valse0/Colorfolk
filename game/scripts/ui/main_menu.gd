extends Control
class_name MainMenuUI

## Colorfolk - Main Menu UI
## Entry point for the game

@onready var play_button = %PlayButton
@onready var settings_button = %SettingsButton
@onready var credits_button = %CreditsButton
@onready var title_label = %TitleLabel
@onready var version_label = %VersionLabel
@onready var animated_background = %AnimatedBackground

## Signals
signal play_pressed
signal settings_pressed
signal credits_pressed

var background_tween: Tween = null

func _ready() -> void:
	play_button.pressed.connect(_on_play_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	credits_button.pressed.connect(_on_credits_pressed)
	
	version_label.text = "v0.1.0"
	
	# Start background animation
	_start_background_animation()

func _start_background_animation() -> void:
	# Animate background elements (colorful particles, etc.)
	background_tween = animated_background.create_tween()
	background_tween.set_loops()
	background_tween.tween_property(animated_background, "modulate", Color(1, 1, 1, 0.5), 3.0)
		.set_trans(Tween.TRANS_SINE)
		.set_ease(Tween.EASE_IN_OUT)
	background_tween.tween_property(animated_background, "modulate", Color(1, 1, 1, 1.0), 3.0)
		.set_trans(Tween.TRANS_SINE)
		.set_ease(Tween.EASE_IN_OUT)

func _on_play_pressed() -> void:
	play_pressed.emit()

func _on_settings_pressed() -> void:
	settings_pressed.emit()

func _on_credits_pressed() -> void:
	credits_pressed.emit()