extends Control
class_name DailyRewardsUI

## Colorfolk - Daily Rewards UI
## Displays daily reward, streak, and upcoming rewards

@onready var claim_button = %ClaimButton
@onready var streak_label = %StreakLabel
@onready var today_reward_container = %TodayRewardContainer
@onready var upcoming_list = %UpcomingList
@onready var close_button = %CloseButton
@onready var streak_icon = %StreakIcon

## Signals
signal reward_claimed(reward: Dictionary)
signal closed

func _ready() -> void:
	claim_button.pressed.connect(_on_claim_pressed)
	close_button.pressed.connect(_on_close_pressed)
	_refresh_ui()

func _refresh_ui() -> void:
	var info = DailyRewards.get_streak_info()
	
	# Update streak
	streak_label.text = "Streak: %d" % info.current_streak
	
	# Update today's reward
	_refresh_today_reward(info.next_reward)
	
	# Update upcoming rewards
	_refresh_upcoming_rewards()
	
	# Update claim button
	var can_claim = info.can_claim_today
	claim_button.disabled = not can_claim
	claim_button.text = can_claim ? "CLAIM" : "COME BACK TOMORROW"

func _refresh_today_reward(reward: Dictionary) -> void:
	# Clear existing
	for child in today_reward_container.get_children():
		child.queue_free()
	
	var reward_info = reward
	var type = reward_info.type
	var amount = reward_info.amount
	var icon_name = reward_info.icon
	
	# Create reward display
	var hbox = HBoxContainer.new()
	hbox.separation = 10
	today_reward_container.add_child(hbox)
	
	var icon = TextureRect.new()
	icon.texture = load("res://assets/ui/%s.png" % icon_name)
	icon.custom_minimum_size = Vector2(64, 64)
	hbox.add_child(icon)
	
	var vbox = VBoxContainer.new()
	hbox.add_child(vbox)
	
	var type_label = Label.new()
	type_label.text = _get_reward_type_name(type)
	type_label.theme_override_font_size = 18
	vbox.add_child(type_label)
	
	var amount_label = Label.new()
	amount_label.text = "x%d" % amount
	amount_label.theme_override_font_size = 24
	amount_label.add_theme_color_override("font_color", Color(1, 0.9, 0.3))
	vbox.add_child(amount_label)
	
	var day_label = Label.new()
	day_label.text = "Day %d of 28" % reward.day
	day_label.theme_override_font_size = 14
	vbox.add_child(day_label)

func _get_reward_type_name(type: int) -> String:
	match type:
		DailyRewards.RewardType.COINS: return "Coins"
		DailyRewards.RewardType.JOKER: return "Joker"
		DailyRewards.RewardType.SKIN: return "Skin"
		DailyRewards.RewardType.STAR_BOOST: return "Star Boost"
		_: return "Reward"

func _refresh_upcoming_rewards() -> void:
	# Clear existing
	for child in upcoming_list.get_children():
		child.queue_free()
	
	var upcoming = DailyRewards.get_upcoming_rewards(7)
	
	for reward in upcoming:
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(0, 80)
		upcoming_list.add_child(btn)
		
		var hbox = HBoxContainer.new()
		hbox.separation = 8
		btn.add_child(hbox)
		
		var icon = TextureRect.new()
		icon.texture = load("res://assets/ui/%s.png" % reward.icon)
		icon.custom_minimum_size = Vector2(48, 48)
		hbox.add_child(icon)
		
		var vbox = VBoxContainer.new()
		hbox.add_child(vbox)
		
		var day_label = Label.new()
		day_label.text = "Day %d" % reward.day
		day_label.theme_override_font_size = 14
		if reward.is_today:
			day_label.add_theme_color_override("font_color", Color(1, 0.9, 0.3))
		vbox.add_child(day_label)
		
		var type_label = Label.new()
		type_label.text = _get_reward_type_name(reward.type)
		type_label.theme_override_font_size = 12
		vbox.add_child(type_label)
		
		var amount_label = Label.new()
		amount_label.text = "x%d" % reward.amount
		amount_label.theme_override_font_size = 16
		vbox.add_child(amount_label)
		
		if reward.is_today:
			btn.add_theme_stylebox_override("normal", _get_today_stylebox())

func _get_today_stylebox() -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.3, 0.5, 0.3, 0.3)
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_color = Color(0.2, 0.8, 0.2)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	return sb

func _on_claim_pressed() -> void:
	var result = DailyRewards.claim_reward()
	
	if result.success:
		reward_claimed.emit(result.reward)
		_refresh_ui()
		
		# Show celebration animation
		_show_claim_animation()
	else:
		_show_error(result.error)

func _show_claim_animation() -> void:
	# Show celebration particles/animation
	var tween = create_tween()
	tween.tween_callback(claim_button, "set_text", "CLAIMED!")
	tween.tween_callback(claim_button, "set_disabled", true)
	await get_tree().create_timer(1.5).timeout
	_refresh_ui()

func _show_error(message: String) -> void:
	# Show error toast
	print("Error: %s" % message)

func _on_close_pressed() -> void:
	closed.emit()