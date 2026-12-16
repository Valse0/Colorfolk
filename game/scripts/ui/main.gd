extends Control
class_name MainUI

## Colorfolk - Main UI Controller
## Coordinates all UI screens and manages game state

@onready var main_menu = %MainMenu
@onready var level_select = %LevelSelect
@onready var level_progression = %LevelProgression
@onready var settings_menu = %SettingsMenu
@onready var daily_rewards = %DailyRewards
@onready var shop = %Shop
@onready var level_editor = %LevelEditor
@onready var game_test = %GameTest
@onready var integration_test = %IntegrationTest

## Signals
signal play_level(level_index: int)
signal open_settings
signal open_shop
signal open_daily_rewards
signal open_level_editor
signal run_tests

func _ready() -> void:
	# Connect signals
	main_menu.play_pressed.connect(_on_play_pressed)
	main_menu.settings_pressed.connect(_on_settings_pressed)
	main_menu.credits_pressed.connect(_on_credits_pressed)
	
	level_select.back_pressed.connect(_on_back_to_main)
	level_select.level_selected.connect(_on_level_selected)
	
	level_progression.back_pressed.connect(_on_back_to_main)
	level_progression.level_selected.connect(_on_level_selected)
	
	settings_menu.back_pressed.connect(_on_back_to_main)
	settings_menu.reset_requested.connect(_on_reset_requested)
	settings_menu.settings_changed.connect(_on_settings_changed)
	
	daily_rewards.closed.connect(_on_daily_rewards_closed)
	daily_rewards.reward_claimed.connect(_on_reward_claimed)
	
	shop.purchase_complete.connect(_on_purchase_complete)
	shop.closed.connect(_on_shop_closed)
	
	level_editor.closed.connect(_on_editor_closed)
	
	game_test.level_completed.connect(_on_test_level_completed)
	game_test.level_failed.connect(_on_test_level_failed)
	
	integration_test.finished.connect(_on_integration_test_finished)
	
	# Show main menu initially
	show_main_menu()

func show_main_menu() -> void:
	main_menu.show()
	level_select.hide()
	level_progression.hide()
	settings_menu.hide()
	daily_rewards.hide()
	shop.hide()
	level_editor.hide()
	game_test.hide()
	integration_test.hide()

func show_level_select() -> void:
	main_menu.hide()
	level_select.show()
	level_progression.hide()
	settings_menu.hide()
	daily_rewards.hide()
	shop.hide()
	level_editor.hide()
	game_test.hide()
	integration_test.hide()

func show_level_progression() -> void:
	main_menu.hide()
	level_select.hide()
	level_progression.show()
	settings_menu.hide()
	daily_rewards.hide()
	shop.hide()
	level_editor.hide()
	game_test.hide()
	integration_test.hide()

func show_settings() -> void:
	main_menu.hide()
	level_select.hide()
	level_progression.hide()
	settings_menu.show()
	daily_rewards.hide()
	shop.hide()
	level_editor.hide()
	game_test.hide()
	integration_test.hide()

func show_daily_rewards() -> void:
	main_menu.hide()
	level_select.hide()
	level_progression.hide()
	settings_menu.hide()
	daily_rewards.show()
	shop.hide()
	level_editor.hide()
	game_test.hide()
	integration_test.hide()

func show_shop() -> void:
	main_menu.hide()
	level_select.hide()
	level_progression.hide()
	settings_menu.hide()
	daily_rewards.hide()
	shop.show()
	level_editor.hide()
	game_test.hide()
	integration_test.hide()

func show_level_editor() -> void:
	main_menu.hide()
	level_select.hide()
	level_progression.hide()
	settings_menu.hide()
	daily_rewards.hide()
	shop.hide()
	level_editor.show()
	game_test.hide()
	integration_test.hide()

func show_game_test() -> void:
	main_menu.hide()
	level_select.hide()
	level_progression.hide()
	settings_menu.hide()
	daily_rewards.hide()
	shop.hide()
	level_editor.hide()
	game_test.show()
	integration_test.hide()

func show_integration_test() -> void:
	main_menu.hide()
	level_select.hide()
	level_progression.hide()
	settings_menu.hide()
	daily_rewards.hide()
	shop.hide()
	level_editor.hide()
	game_test.hide()
	integration_test.show()

func _on_play_pressed() -> void:
	show_level_select()

func _on_settings_pressed() -> void:
	show_settings()

func _on_credits_pressed() -> void:
	# Show credits
	NotificationSystem.info("Credits", "Colorfolk v0.1.0\nDeveloped by the Colorfolk Team")

func _on_back_to_main() -> void:
	show_main_menu()

func _on_level_selected(level_index: int) -> void:
	play_level.emit(level_index)

func _on_settings_changed() -> void:
	# Settings changed, apply immediately
	pass

func _on_reset_requested() -> void:
	# Show confirmation dialog
	NotificationSystem.show_with_action(
		"Reset Progress?",
		"This will delete all your progress, stars, and settings. Are you sure?",
		"YES, RESET",
		Callable(self, "_confirm_reset"),
		NotificationSystem.NotificationType.WARNING
	)

func _confirm_reset() -> void:
	SaveSystem.reset_save()
	NotificationSystem.success("Reset Complete", "All progress has been reset.")
	_load_main_menu_data()

func _on_daily_rewards_closed() -> void:
	show_main_menu()

func _on_reward_claimed(reward: Dictionary) -> void:
	NotificationSystem.reward("Reward Claimed!", "Received %d %s" % [reward.amount, _get_reward_type_name(reward.type)])
	_refresh_main_menu()

func _on_purchase_complete(item_id: String) -> void:
	NotificationSystem.success("Purchase Successful", "Item purchased!")
	_refresh_main_menu()

func _on_shop_closed() -> void:
	show_main_menu()

func _on_editor_closed() -> void:
	show_main_menu()

func _on_test_level_completed(level_index: int) -> void:
	NotificationSystem.success("Test Passed", "Level %d completed successfully!" % level_index)
	show_main_menu()

func _on_test_level_failed(level_index: int) -> void:
	NotificationSystem.error("Test Failed", "Level %d failed!" % level_index)
	show_main_menu()

func _on_integration_test_finished(success: bool) -> void:
	if success:
		NotificationSystem.success("Integration Test Passed", "All systems working correctly!")
	else:
		NotificationSystem.error("Integration Test Failed", "Some tests failed.")
	show_main_menu()

func _refresh_main_menu() -> void:
	# Refresh UI elements that depend on save data
	# (coin count, stars, etc.)
	pass

func _load_main_menu_data() -> void:
	# Refresh main menu with current save data
	pass

func _get_reward_type_name(type: int) -> String:
	match type:
		DailyRewards.RewardType.COINS: return "Coins"
		DailyRewards.RewardType.JOKER: return "Joker"
		DailyRewards.RewardType.SKIN: return "Skin"
		DailyRewards.RewardType.STAR_BOOST: return "Star Boost"
		_: return "Reward"