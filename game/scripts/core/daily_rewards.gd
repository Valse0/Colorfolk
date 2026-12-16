extends Node
class_name DailyRewards

## Colorfolk - Daily Rewards System
## Manages daily login rewards, streak bonuses, and special events

const REWARD_FILE = "user://daily_rewards.dat"

## Reward types
enum RewardType {
	COINS = 0,
	JOKER = 1,
	SKIN = 2,
	STAR_BOOST = 3
}

## Daily reward definition
class DailyReward:
	var day: int = 1
	var type: int = RewardType.COINS
	var amount: int = 0
	var icon: String = ""

## Reward schedule (28-day cycle)
static const REWARD_SCHEDULE = [
	{day: 1, type: RewardType.COINS, amount: 100, icon: "coin"},
	{day: 2, type: RewardType.COINS, amount: 150, icon: "coin"},
	{day: 3, type: RewardType.JOKER, amount: 1, icon: "joker_gozcu"},
	{day: 4, type: RewardType.COINS, amount: 200, icon: "coin"},
	{day: 5, type: RewardType.COINS, amount: 250, icon: "coin"},
	{day: 6, type: RewardType.JOKER, amount: 1, icon: "joker_cagir"},
	{day: 7, type: RewardType.STAR_BOOST, amount: 1, icon: "star_boost"},  # Weekend bonus
	{day: 8, type: RewardType.COINS, amount: 150, icon: "coin"},
	{day: 9, type: RewardType.COINS, amount: 200, icon: "coin"},
	{day: 10, type: RewardType.JOKER, amount: 1, icon: "joker_parti"},
	{day: 11, type: RewardType.COINS, amount: 250, icon: "coin"},
	{day: 12, type: RewardType.COINS, amount: 300, icon: "coin"},
	{day: 13, type: RewardType.JOKER, amount: 1, icon: "joker_ek_bank"},
	{day: 14, type: RewardType.STAR_BOOST, amount: 2, icon: "star_boost"},  # Weekend bonus
	{day: 15, type: RewardType.COINS, amount: 200, icon: "coin"},
	{day: 16, type: RewardType.COINS, amount: 250, icon: "coin"},
	{day: 17, type: RewardType.JOKER, amount: 1, icon: "joker_gozcu"},
	{day: 18, type: RewardType.COINS, amount: 300, icon: "coin"},
	{day: 19, type: RewardType.COINS, amount: 350, icon: "coin"},
	{day: 20, type: RewardType.JOKER, amount: 1, icon: "joker_cagir"},
	{day: 21, type: RewardType.STAR_BOOST, amount: 2, icon: "star_boost"},  # Weekend bonus
	{day: 22, type: RewardType.COINS, amount: 250, icon: "coin"},
	{day: 23, type: RewardType.COINS, amount: 300, icon: "coin"},
	{day: 24, type: RewardType.JOKER, amount: 1, icon: "joker_parti"},
	{day: 25, type: RewardType.COINS, amount: 350, icon: "coin"},
	{day: 26, type: RewardType.COINS, amount: 400, icon: "coin"},
	{day: 27, type: RewardType.JOKER, amount: 1, icon: "joker_ek_bank"},
	{day: 28, type: RewardType.STAR_BOOST, amount: 3, icon: "star_boost"},  # Month end bonus
]

## Daily reward state
class DailyState:
	var last_claim_date: int = 0  # Unix timestamp (days since epoch)
	var current_streak: int = 0
	var total_claimed: int = 0
	var last_reward: Dictionary = {}

func _ready() -> void:
	pass

## Get today's reward
static func get_today_reward() -> DailyReward:
	var day_of_cycle = _get_day_of_cycle()
	if day_of_cycle > REWARD_SCHEDULE.size():
		day_of_cycle = REWARD_SCHEDULE.size()
	
	var data = REWARD_SCHEDULE[day_of_cycle - 1]
	var reward = DailyReward.new()
	reward.day = day_of_cycle
	reward.type = data.type
	reward.amount = data.amount
	reward.icon = data.icon
	return reward

static func _get_day_of_cycle() -> int:
	var now = Time.get_unix_time_from_system()
	var day = (now / 86400) + 1  # Days since epoch (1-indexed)
	return ((day - 1) % 28) + 1

## Check if reward can be claimed
static func can_claim_today() -> bool:
	var state = _load_state()
	var today = Time.get_unix_time_from_system()
	var today_start = (today / 86400) * 86400  # Start of today
	
	return state.last_claim_date < today_start

## Claim today's reward
static func claim_reward() -> Dictionary:
	if not can_claim_today():
		return {"success": false, "error": "Already claimed today"}
	
	var reward = get_today_reward()
	var state = _load_state()
	var now = Time.get_unix_time_from_system()
	var today_start = (Time.get_unix_time_from_system() / 86400) * 86400
	
	# Update streak
	if state.last_claim_date == today_start - 86400:
		state.current_streak += 1
	else:
		state.current_streak = 1
	
	state.last_claim_date = today_start
	state.total_claimed += 1
	state.last_reward = {
		type: reward.type,
		amount: reward.amount,
		day: reward.day
	}
	
	_save_state(state)
	
	# Apply reward
	_apply_reward(reward)
	
	return {
		success: true,
		reward: reward,
		streak: state.current_streak
	}

static func _apply_reward(reward: DailyReward) -> void:
	match reward.type:
		RewardType.COINS:
			_save_system.add_coins(reward.amount)
		RewardType.JOKER:
			_save_system.add_joker(reward.amount)
		RewardType.SKIN:
			_unlock_skin(reward.amount)
		RewardType.STAR_BOOST:
			_apply_star_boost(reward.amount)
	
static func _save_system() -> SaveSystem:
	return SaveSystem.new()

static func _unlock_skin(skin_id: int) -> void:
	# TODO: Implement skin unlocking
	pass

static func _apply_star_boost(amount: int) -> void:
	# TODO: Implement star boost (extra stars for next completed level)
	pass

static func _load_state() -> DailyState:
	var file = FileAccess.open("user://daily_rewards.dat", FileAccess.READ)
	if not file:
		return DailyState.new()
	
	var json = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json)
	if data.error != OK:
		return DailyState.new()
	
	var state = DailyState.new()
	state.last_claim_date = data.get("last_claim_date", 0)
	state.current_streak = data.get("current_streak", 0)
	state.total_claimed = data.get("total_claimed", 0)
	state.last_reward = data.get("last_reward", {})
	return state

static func _save_state(state: DailyState) -> void:
	var file = FileAccess.open("user://daily_rewards.dat", FileAccess.WRITE)
	if not file:
		push_error("Could not save daily rewards state")
		return
	
	var dict = {
		"last_claim_date": state.last_claim_date,
		"current_streak": state.current_streak,
		"total_claimed": state.total_claimed,
		"last_reward": state.last_reward
	}
	
	var json = JSON.stringify(dict, "\t")
	file.store_string(json)
	file.close()

## Get streak info
static func get_streak_info() -> Dictionary:
	var state = _load_state()
	var can_claim = can_claim_today()
	var reward = get_today_reward()
	
	return {
		current_streak: state.current_streak,
		total_claimed: state.total_claimed,
		can_claim_today: can_claim,
	 next_reward: reward,
	 days_in_cycle: 28
	}

## Get preview of upcoming rewards
static func get_upcoming_rewards(count: int = 7) -> Array[Dictionary]:
	var rewards = []
	var start_day = _get_day_of_cycle()
	
	for i in range(count):
		var day = ((start_day + i - 1) % 28) + 1
		if day > REWARD_SCHEDULE.size():
			day = REWARD_SCHEDULE.size()
		
		var data = REWARD_SCHEDULE[day - 1]
		rewards.append({
			day: day,
			type: data.type,
			amount: data.amount,
			icon: data.icon,
			is_today: (i == 0)
		})
	
	return rewards