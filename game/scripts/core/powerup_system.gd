extends Node
class_name PowerUpSystem

## Colorfolk - Power-Up System
## Manages temporary power-ups and boosts during gameplay

const POWERUP_FILE = "user://powerups.dat"

## Power-up types
enum PowerUpType {
	DOUBLE_COINS = 0,      # 2x coin earnings
	EXTRA_BANK_SLOT = 1,   # +1 bank slot for current level
	INSTANT_COMPLETE = 2,  # Instantly complete a house
	REVEAL_PATH = 3,       # Show optimal path for current group
	FREEZE_BANK = 4,       # Prevent bank from filling for 3 moves
	COLOR_WILD = 5,        # Next group can be any color
	DOOR_KEY = 6,          # Open any door for current group
	STAR_MULTIPLIER = 7    # 2x stars for next level
}

## Power-up definitions
static const POWERUP_DEFINITIONS = {
	PowerUpType.DOUBLE_COINS: {
		name: "Double Coins",
		description: "Earn 2x coins for 3 levels",
		duration_levels: 3,
		icon: "powerup_double_coins",
		price: 200,
		rarity: 2
	},
	PowerUpType.EXTRA_BANK_SLOT: {
		name: "Extra Bank Slot",
		description: "+1 bank slot for 5 levels",
		duration_levels: 5,
		icon: "powerup_bank",
		price: 300,
		rarity: 2
	},
	PowerUpType.INSTANT_COMPLETE: {
		name: "Instant Complete",
		description: "Instantly complete one house",
		duration_levels: 1,
		icon: "powerup_instant",
		price: 500,
		rarity: 3
	},
	PowerUpType.REVEAL_PATH: {
		name: "Path Reveal",
		description: "Show optimal path for 3 groups",
		duration_levels: 3,
		icon: "powerup_path",
		price: 300,
		rarity: 2
	},
	PowerUpType.FREEZE_BANK: {
		name: "Bank Freeze",
		description: "Prevent bank from filling for 3 groups",
		duration_levels: 3,
		icon: "powerup_freeze",
		price: 400,
		rarity: 3
	},
	PowerUpType.COLOR_WILD: {
		name: "Wild Color",
		description: "Next group matches any house color",
		duration_levels: 1,
		icon: "powerup_wild",
		price: 500,
		rarity: 3
	},
	PowerUpType.DOOR_KEY: {
		name: "Master Key",
		description: "Open any door for 3 groups",
		duration_levels: 3,
		icon: "powerup_key",
		price: 400,
		rarity: 3
	},
	PowerUpType.STAR_MULTIPLIER: {
		name: "Star Multiplier",
		description: "Earn 2x stars for next level",
		duration_levels: 1,
		icon: "powerup_star",
		price: 300,
		rarity: 2
	}
}

## Power-up state
class PowerUpState:
	var active: Dictionary = {}  # PowerUpType -> remaining_levels
	var owned: Array[int] = []   # Owned power-up types
	var cooldowns: Dictionary = {}  # PowerUpType -> cooldown_end_level

func _ready() -> void:
	pass

## Activate power-up
static func activate_powerup(type: int) -> Dictionary:
	if type not in POWERUP_DEFINITIONS:
		return {"success": false, "error": "Invalid power-up type"}
	
	var def = POWERUP_DEFINITIONS[type]
	var state = _load_state()
	
	# Check if already active
	if type in state.active:
		return {"success": false, "error": "Power-up already active"}
	
	# Check cooldown
	if type in state.cooldowns:
		var current_level = SaveSystem.load_game().current_level
		if state.cooldowns[type] >= current_level:
			return {"success": false, "error": "Power-up on cooldown"}
	
	# Activate
	state.active[type] = def.duration_levels
	_save_state(state)
	
	print("Power-up activated: %s for %d levels" % [def.name, def.duration_levels])
	
	return {"success": true, "powerup": def, "remaining": def.duration_levels}

## Check if power-up is active
static func is_active(type: int) -> bool:
	var state = _load_state()
	return type in state.active

## Get remaining duration
static func get_remaining(type: int) -> int:
	var state = _load_state()
	return state.active.get(type, 0)

## Decrement active power-ups (call at level start)
static func decrement_active() -> void:
	var state = _load_state()
	var to_remove = []
	
	for type in state.active:
		state.active[type] -= 1
		if state.active[type] <= 0:
			to_remove.append(type)
	
	for type in to_remove:
		state.active.erase(type)
		# Start cooldown (3 levels)
		var current_level = SaveSystem.load_game().current_level
		state.cooldowns[type] = current_level + 3
	
	_save_state(state)

## Get active power-ups
static func get_active() -> Array[Dictionary]:
	var state = _load_state()
	var result = []
	
	for type, remaining in state.active:
		var def = POWERUP_DEFINITIONS[type]
		result.append({
			type: type,
			name: def.name,
			icon: def.icon,
			remaining: remaining,
			duration: def.duration_levels
		})
	
	return result

## Purchase power-up
static func purchase_powerup(type: int) -> Dictionary:
	if type not in POWERUP_DEFINITIONS:
		return {"success": false, "error": "Invalid power-up"}
	
	var def = POWERUP_DEFINITIONS[type]
	var state = _load_state()
	
	if type in state.owned:
		return {"success": false, "error": "Already owned"}
	
	# Check if can afford
	if not CoinSystem.can_afford(def.price):
		return {"success": false, "error": "Not enough coins"}
	
	# Purchase
	CoinSystem.spend_coins(def.price, "powerup_%d" % type)
	state.owned.append(type)
	_save_state(state)
	
	return {"success": true, "type": type}

## Check if owned
static func is_owned(type: int) -> bool:
	var state = _load_state()
	return type in state.owned

## Get owned power-ups
static func get_owned() -> Array[int]:
	var state = _load_state()
	return state.owned.duplicate()

## Get available power-ups for shop
static func get_shop_items() -> Array[Dictionary]:
	var result = []
	var state = _load_state()
	
	for type in PowerUpType:
		var def = POWERUP_DEFINITIONS[type]
		var owned = type in state.owned
		var on_cooldown = type in state.cooldowns
		
		result.append({
			type: type,
			name: def.name,
			description: def.description,
			icon: def.icon,
			price: def.price,
			rarity: def.rarity,
			owned: owned,
			on_cooldown: on_cooldown,
			duration: def.duration_levels
		})
	
	return result

## Use power-up instantly (consumable)
static func use_powerup(type: int) -> Dictionary:
	if type not in POWERUP_DEFINITIONS:
		return {"success": false, "error": "Invalid power-up"}
	
	var def = POWERUP_DEFINITIONS[type]
	var state = _load_state()
	
	# Check if owned
	if type not in state.owned:
		return {"success": false, "error": "Not owned"}
	
	# Check cooldown
	if type in state.cooldowns:
		var current_level = SaveSystem.load_game().current_level
		if state.cooldowns[type] >= current_level:
			return {"success": false, "error": "On cooldown"}
	
	# Activate
	state.active[type] = def.duration_levels
	_save_state(state)
	
	return {"success": true, "powerup": def, "remaining": def.duration_levels}

## Get active power-ups for UI
static func get_active_for_ui() -> Array[Dictionary]:
	return get_active()

## Get cooldown info
static func get_cooldown(type: int) -> int:
	var state = _load_state()
	if type in state.cooldowns:
		var current_level = SaveSystem.load_game().current_level
		return max(0, state.cooldowns[type] - current_level)
	return 0

## Private methods
static func _load_state() -> PowerUpState:
	var file = FileAccess.open("user://powerups.dat", FileAccess.READ)
	if not file:
		return PowerUpState.new()
	
	var json = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json)
	if data.error != OK:
		return PowerUpState.new()
	
	var state = PowerUpState.new()
	state.active = data.get("active", {})
	state.owned = data.get("owned", [])
	state.cooldowns = data.get("cooldowns", {})
	return state

static func _save_state(state: PowerUpState) -> void:
	var file = FileAccess.open("user://powerups.dat", FileAccess.WRITE)
	if not file:
		push_error("Could not save power-ups state")
		return
	
	var dict = {
		"active": state.active,
		"owned": state.owned,
		"cooldowns": state.cooldowns
	}
	
	var json = JSON.stringify(dict, "\t")
	file.store_string(json)
	file.close()

## M2 Integration hooks
## Call at level start
static func on_level_start(level_index: int) -> void:
	decrement_active()

## Call when level completed
static func on_level_complete(level_index: int, stars: int) -> void:
	# Some power-ups might give bonus stars
	pass

## Call when group sent
static func on_group_sent(group: Dictionary) -> void:
	# Check for power-up effects
	var state = _load_state()
	for type in state.active:
		var def = POWERUP_DEFINITIONS[type]
		# Apply power-up effects
		pass