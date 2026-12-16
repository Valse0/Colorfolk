extends Control
class_name SettingsMenuUI

## Colorfolk - Settings Menu UI
## Handles audio, graphics, gameplay, and language settings

@onready var music_slider = %MusicSlider
@onready var sfx_slider = %SfxSlider
@onready var ui_slider = %UiSlider
@onready var language_dropdown = %LanguageDropdown
@onready var tutorial_checkbox = %TutorialCheckbox
@onready var reduced_motion_checkbox = %ReducedMotionCheckbox
@onready var haptic_checkbox = %HapticCheckbox
@onready var back_button = %BackButton
@onready var reset_button = %ResetButton
@onready var version_label = %VersionLabel

## Signals
signal settings_changed
signal back_pressed
signal reset_requested

var settings: SettingsData = null

func _ready() -> void:
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	ui_slider.value_changed.connect(_on_ui_changed)
	language_dropdown.item_selected.connect(_on_language_changed)
	tutorial_checkbox.toggled.connect(_on_tutorial_toggled)
	reduced_motion_checkbox.toggled.connect(_on_reduced_motion_toggled)
	haptic_checkbox.toggled.connect(_on_haptic_toggled)
	back_button.pressed.connect(_on_back_pressed)
	reset_button.pressed.connect(_on_reset_requested)
	
	_load_settings()

func _load_settings() -> void:
	settings = SaveSystem.load_settings()
	
	music_slider.value = settings.music_volume
	sfx_slider.value = settings.sfx_volume
	ui_slider.value = settings.ui_volume
	
	language_dropdown.selected = _get_language_index(settings.language)
	tutorial_checkbox.button_pressed = settings.show_tutorial
	reduced_motion_checkbox.button_pressed = settings.reduced_motion
	haptic_checkbox.button_pressed = settings.haptic_feedback
	
	version_label.text = "v0.1.0"

func _get_language_index(lang: String) -> int:
	match lang:
		"en": return 0
		"tr": return 1
		"de": return 2
		"fr": return 3
		"es": return 4
		_: return 0

func _on_music_changed(value: float) -> void:
	settings.music_volume = value
	SoundManager.set_music_volume(value)
	settings_changed.emit()

func _on_sfx_changed(value: float) -> void:
	settings.sfx_volume = value
	SoundManager.set_sfx_volume(value)
	settings_changed.emit()

func _on_ui_changed(value: float) -> void:
	settings.ui_volume = value
	SoundManager.set_ui_volume(value)
	settings_changed.emit()

func _on_language_changed(index: int) -> void:
	var langs = ["en", "tr", "de", "fr", "es"]
	settings.language = langs[index]
	settings_changed.emit()

func _on_tutorial_toggled(pressed: bool) -> void:
	settings.show_tutorial = pressed
	settings_changed.emit()

func _on_reduced_motion_toggled(pressed: bool) -> void:
	settings.reduced_motion = pressed
	# Apply immediately
	if pressed:
		OS.set_low_processor_usage_mode(true)
	else:
		OS.set_low_processor_usage_mode(false)
	settings_changed.emit()

func _on_haptic_toggled(pressed: bool) -> void:
	settings.haptic_feedback = pressed
	settings_changed.emit()

func _on_back_pressed() -> void:
	SaveSystem.save_settings(settings)
	back_pressed.emit()

func _on_reset_requested() -> void:
	reset_requested.emit()