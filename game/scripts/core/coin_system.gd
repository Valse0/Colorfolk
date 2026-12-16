extends Node
class_name CoinSystem

## Colorfolk - Coin System
## Manages coins, earning, spending, and economy

const COIN_FILE = "user://coins.dat"

## Coin state
class CoinState:
	var balance: int = 0
	var total_earned: int = 0
	var total_spent: int = 0
	var daily_bonus_claimed: bool = false
	var last_daily_bonus: int = 0
	var streak: int = 0

func _ready() -> void:
	pass

## Get coin balance
static func get_balance() -> int:
	var save = SaveSystem.load_game()
	return save.statistics.get("coins", 0)

## Add coins
static func add_coins(amount: int, source: String = "") -> void:
	if amount <= 0:
		return
	
	var save = SaveSystem.load_game()
	var current = save.statistics.get("coins", 0)
	save.statistics.coins = current + amount
	save.statistics.total_earned = save.statistics.get("total_earned", 0) + amount
	SaveSystem.save_game(save)
	
	print("Added %d coins (%s). New balance: %d" % [amount, source, save.statistics.coins])

## Spend coins
static func spend_coins(amount: int, reason: String = "") -> bool:
	if amount <= 0:
		return false
	
	var save = SaveSystem.load_game()
	var current = save.statistics.get("coins", 0)
	
	if current < amount:
		print("Not enough coins: %d needed, %d available" % [amount, current])
		return false
	
	save.statistics.coins = current - amount
	save.statistics.total_spent = save.statistics.get("total_spent", 0) + amount
	SaveSystem.save_game(save)
	
	print("Spent %d coins (%s). New balance: %d" % [amount, reason, save.statistics.coins])
	return true

## Get total earned
static func get_total_earned() -> int:
	var save = SaveSystem.load_game()
	return save.statistics.get("total_earned", 0)

## Get total spent
static func get_total_spent() -> int:
	var save = SaveSystem.load_game()
	return save.statistics.get("total_spent", 0)

## Daily bonus
static func claim_daily_bonus() -> Dictionary:
	var state = _load_coin_state()
	var today = Time.get_unix_time_from_system()
	var today_start = (today / 86400) * 86400
	
	if state.last_daily_bonus >= today_start:
		return {"success": false, "error": "Already claimed today"}
	
	# Calculate bonus based on streak
	var streak = 1
	if state.last_daily_bonus == today_start - 86400:
		streak = state.streak + 1
	else:
		streak = 1
	
	# Base bonus + streak bonus
	var base_bonus = 100
	var streak_bonus = min(streak * 50, 500)  # Cap at 500
	var total_bonus = base_bonus + streak_bonus
	
	# Add coins
	add_coins(total_bonus, "daily_bonus")
	
	# Update state
	state.last_daily_bonus = today_start
	state.streak = streak
	_save_coin_state(state)
	
	return {
		success: true,
		amount: total_bonus,
		streak: streak,
		base_bonus: base_bonus,
		streak_bonus: streak_bonus
	}

static func can_claim_daily_bonus() -> bool:
	var state = _load_coin_state()
	var today = Time.get_unix_time_from_system()
	var today_start = (today / 86400) * 86400
	return state.last_daily_bonus < today_start

## Get streak
static func get_streak() -> int:
	var state = _load_coin_state()
	return state.streak

## Claim level completion reward
static func claim_level_reward(level_index: int, stars: int) -> void:
	var base_reward = 100 * level_index
	var star_bonus = stars * 50
	var total = base_reward + star_bonus
	
	add_coins(total, "level_%d_complete_%d_stars" % [level_index, stars])

## Claim joker purchase reward (if applicable)
static func claim_joker_reward(joker_type: int) -> void:
	var amounts = {
		0: 100,  # EK_BANK
		1: 150,  # CAGIR
		2: 200,  # PARTI
		3: 100   # GOZCU
	}
	var amount = amounts.get(joker_type, 100)
	add_coins(amount, "joker_%d" % joker_type)

## Claim skin purchase reward
static func claim_skin_reward(skin_id: int) -> void:
	# Skins cost coins, no reward for buying
	pass

## Get balance
static func get_balance() -> int:
	var save = SaveSystem.load_game()
	return save.statistics.get("coins", 0)

## Get statistics
static func get_statistics() -> Dictionary:
	var save = SaveSystem.load_game()
	return {
		balance: save.statistics.get("coins", 0),
		total_earned: save.statistics.get("total_earned", 0),
		total_spent: save.statistics.get("total_spent", 0),
		daily_streak: _load_coin_state().streak,
		can_claim_daily: can_claim_daily_bonus()
	}

static func _load_coin_state() -> CoinState:
	var file = FileAccess.open("user://coins.dat", FileAccess.READ)
	if not file:
		return CoinState.new()
	
	var json = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json)
	if data.error != OK:
		return CoinState.new()
	
	var state = CoinState.new()
	state.balance = data.get("balance", 0)
	state.total_earned = data.get("total_earned", 0)
	state.total_spent = data.get("total_spent", 0)
	state.daily_bonus_claimed = data.get("daily_bonus_claimed", false)
	state.last_daily_bonus = data.get("last_daily_bonus", 0)
	state.streak = data.get("streak", 0)
	return state

static func _save_coin_state(state: CoinState) -> void:
	var file = FileAccess.open("user://coins.dat", FileAccess.WRITE)
	if not file:
		push_error("Could not save coin state")
		return
	
	var dict = {
		"balance": state.balance,
		"total_earned": state.total_earned,
		"total_spent": state.total_spent,
		"daily_bonus_claimed": state.daily_bonus_claimed,
		"last_daily_bonus": state.last_daily_bonus,
		"streak": state.streak
	}
	
	var json = JSON.stringify(dict, "\t")
	file.store_string(json)
	file.close()

## Check if can afford
static func can_afford(amount: int) -> bool:
	return get_balance() >= amount

## Format coin amount for display
static func format_amount(amount: int) -> String:
	if amount >= 1000000:
		return "%.1fM" % (amount / 1000000.0)
	elif amount >= 1000:
		return "%.1fK" % (amount / 1000.0)
	else:
		return str(amount)