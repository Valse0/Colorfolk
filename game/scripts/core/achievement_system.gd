extends Node
class_name AchievementSystem

## Colorfolk - Achievement System
## Manages achievements, progress tracking, and rewards

const ACHIEVEMENT_FILE = "user://achievements.dat"

## Achievement categories
enum AchievementCategory {
	PROGRESS = 0,      # Level completion, stars
	COLLECTION = 1,    # Skins, jokers, coins
	SKILL = 2,         # Perfect levels, speed, efficiency
	SOCIAL = 3,        # Sharing, daily streaks
	MASTERY = 4        # Perfect play, expert challenges
}

## Achievement data
class Achievement:
	var id: String = ""
	var name: String = ""
	var description: String = ""
	var category: int = AchievementCategory.PROGRESS
	var icon: String = ""
	var unlocked: bool = false
	var progress: int = 0
	var target: int = 1
	var reward_coins: int = 0
	var reward_stars: int = 0
	var reward_joker: int = -1
	var hidden: bool = false

## Achievement definitions
static const ACHIEVEMENT_DEFINITIONS = [
	# Progress achievements
	{id: "first_level", name: "First Steps", description: "Complete your first level", category: AchievementCategory.PROGRESS, icon: "achievement_first", target: 1, reward_coins: 100},
	{id: "level_5", name: "Getting Started", description: "Complete 5 levels", category: AchievementCategory.PROGRESS, icon: "achievement_progress", target: 5, reward_coins: 500},
	{id: "level_10", name: "Decade", description: "Complete all 10 base levels", category: AchievementCategory.PROGRESS, icon: "achievement_10", target: 10, reward_coins: 1000},
	{id: "level_20", name: "Veteran", description: "Complete 20 levels", category: AchievementCategory.PROGRESS, icon: "achievement_20", target: 20, reward_coins: 2000},
	{id: "level_30", name: "Master", description: "Complete all 30 levels", category: AchievementCategory.PROGRESS, icon: "achievement_30", target: 30, reward_coins: 5000},
	
	# Star achievements
	{id: "star_5", name: "Stargazer", description: "Earn 5 stars", category: AchievementCategory.PROGRESS, icon: "achievement_star", target: 5, reward_coins: 200},
	{id: "star_15", name: "Star Collector", description: "Earn 15 stars", category: AchievementCategory.PROGRESS, icon: "achievement_stars", target: 15, reward_coins: 500},
	{id: "star_30", name: "Constellation", description: "Earn all 30 stars", category: AchievementCategory.PROGRESS, icon: "achievement_constellation", target: 30, reward_coins: 2000},
	
	# Perfect level achievements
	{id: "perfect_1", name: "Perfectionist", description: "Complete a level with 3 stars", category: AchievementCategory.SKILL, icon: "achievement_perfect", target: 1, reward_coins: 200},
	{id: "perfect_5", name: "Perfect Streak", description: "Complete 5 levels with 3 stars", category: AchievementCategory.SKILL, icon: "achievement_streak", target: 5, reward_coins: 1000},
	{id: "perfect_10", name: "Flawless", description: "Complete 10 levels with 3 stars", category: AchievementCategory.SKILL, icon: "achievement_flawless", target: 10, reward_coins: 3000},
	
	# Bank management achievements
	{id: "bank_0", name: "Clean Slate", description: "Complete a level without using bank", category: AchievementCategory.SKILL, icon: "achievement_bank_zero", target: 1, reward_coins: 500},
	{id: "bank_5", name: "Bank Manager", description: "Complete 5 levels without using bank", category: AchievementCategory.SKILL, icon: "achievement_bank", target: 5, reward_coins: 2000},
	
	# Joker achievements
	{id: "joker_1", name: "Joker User", description: "Use your first joker", category: AchievementCategory.COLLECTION, icon: "achievement_joker", target: 1, reward_coins: 200},
	{id: "joker_5", name: "Joker Master", description: "Use 5 jokers", category: AchievementCategory.COLLECTION, icon: "achievement_joker_master", target: 5, reward_coins: 1000},
	{id: "joker_all", name: "Joker Collector", description: "Own all 4 joker types", category: AchievementCategory.COLLECTION, icon: "achievement_joker_all", target: 4, reward_coins: 2000},
	
	# Skin achievements
	{id: "skin_1", name: "Fashionista", description: "Buy your first skin", category: AchievementCategory.COLLECTION, icon: "achievement_skin", target: 1, reward_coins: 200},
	{id: "skin_5", name: "Wardrobe", description: "Own 5 skins", category: AchievementCategory.COLLECTION, icon: "achievement_wardrobe", target: 5, reward_coins: 1000},
	{id: "skin_all", name: "Collector", description: "Own all 16 skins", category: AchievementCategory.COLLECTION, icon: "achievement_collector", target: 16, reward_coins: 5000},
	
	# Coin achievements
	{id: "coins_1000", name: "Thousandaire", description: "Earn 1000 total coins", category: AchievementCategory.COLLECTION, icon: "achievement_coins", target: 1000, reward_coins: 100},
	{id: "coins_10000", name: "Millionaire", description: "Earn 10000 total coins", category: AchievementCategory.COLLECTION, icon: "achievement_rich", target: 10000, reward_coins: 5000},
	
	# Daily streak achievements
	{id: "streak_3", name: "Consistent", description: "Claim daily reward 3 days in a row", category: AchievementCategory.SOCIAL, icon: "achievement_streak", target: 3, reward_coins: 300},
	{id: "streak_7", name: "Week Warrior", description: "Claim daily reward 7 days in a row", category: AchievementCategory.SOCIAL, icon: "achievement_week", target: 7, reward_coins: 1000},
	{id: "streak_30", name: "Dedicated", description: "Claim daily reward 30 days in a row", category: AchievementCategory.SOCIAL, icon: "achievement_month", target: 30, reward_coins: 5000},
	
	# Special achievements
	{id: "speed_1", name: "Speedrunner", description: "Complete a level in minimum moves", category: AchievementCategory.MASTERY, icon: "achievement_speed", target: 1, reward_coins: 1000},
	{id: "no_bank_10", name: "Iron Will", description: "Complete 10 levels without bank", category: AchievementCategory.MASTERY, icon: "achievement_iron", target: 10, reward_coins: 5000},
	{id: "all_achievements", name: "Completionist", description: "Unlock all achievements", category: AchievementCategory.MASTERY, icon: "achievement_all", target: 30, reward_coins: 10000, hidden: true},
]

## Achievement state
class AchievementState:
	var unlocked: Array[String] = []  # Unlocked achievement IDs
	var progress: Dictionary = {}     # Achievement ID -> current progress
	var total_unlocked: int = 0
	var total_coins_rewarded: int = 0

func _ready() -> void:
	pass

## Initialize achievements
static func initialize_achievements() -> AchievementState:
	var state = AchievementState.new()
	
	# Load from file
	var file = FileAccess.open("user://achievements.dat", FileAccess.READ)
	if file:
		var json = file.get_as_text()
		file.close()
		var data = JSON.parse_string(json)
		if data.error == OK:
			state.unlocked = data.get("unlocked", [])
			state.progress = data.get("progress", {})
			state.total_unlocked = data.get("total_unlocked", 0)
			state.total_coins_rewarded = data.get("total_coins_rewarded", 0)
	
	# Ensure all achievements have progress tracking
	for ach in ACHIEVEMENT_DEFINITIONS:
		if not state.progress.has(ach.id):
			state.progress[ach.id] = 0
	
	return state

## Update achievement progress
static func update_progress(achievement_id: String, amount: int = 1) -> bool:
	var state = _load_state()
	var achievement = _find_achievement(achievement_id)
	
	if not achievement:
		return false
	
	if achievement_id in state.unlocked:
		return false  # Already unlocked
	
	state.progress[achievement_id] = state.progress.get(achievement_id, 0) + amount
	
	# Check if unlocked
	if state.progress[achievement_id] >= achievement.target:
		return _unlock_achievement(achievement_id, state)
	
	_save_state(state)
	return false

## Check if achievement is unlocked
static func is_unlocked(achievement_id: String) -> bool:
	var state = _load_state()
	return achievement_id in state.unlocked

## Get achievement progress
static func get_progress(achievement_id: String) -> Dictionary:
	var state = _load_state()
	var achievement = _find_achievement(achievement_id)
	
	if not achievement:
		return {}
	
	var current = state.progress.get(achievement_id, 0)
	var unlocked = achievement_id in state.unlocked
	
	return {
		id: achievement_id,
		name: achievement.name,
		description: achievement.description,
		category: achievement.category,
		icon: achievement.icon,
		progress: current,
		target: achievement.target,
		unlocked: unlocked,
		reward_coins: achievement.reward_coins,
		reward_stars: achievement.reward_stars,
		reward_joker: achievement.reward_joker,
		hidden: achievement.hidden
	}

## Get all achievements
static func get_all_achievements() -> Array[Dictionary]:
	var state = _load_state()
	var result = []
	
	for ach in ACHIEVEMENT_DEFINITIONS:
		var entry = get_progress(ach.id)
		if not entry.hidden or entry.unlocked:
			result.append(entry)
	
	return result

## Get achievements by category
static func get_achievements_by_category(category: int) -> Array[Dictionary]:
	var all = get_all_achievements()
	var result = []
	for ach in all:
		if ach.category == category:
			result.append(ach)
	return result

## Get unlocked count
static func get_unlocked_count() -> int:
	var state = _load_state()
	return state.unlocked.size()

## Get total achievement count
static func get_total_count() -> int:
	return ACHIEVEMENT_DEFINITIONS.size()

## Get completion percentage
static func get_completion_percentage() -> float:
	var state = _load_state()
	var total = ACHIEVEMENT_DEFINITIONS.size()
	if total == 0:
		return 0.0
	return float(state.unlocked.size()) / float(total) * 100.0

## Get recent unlocks
static func get_recent_unlocks(count: int = 5) -> Array[Dictionary]:
	var state = _load_state()
	var recent = state.unlocked.slice(-count)
	var result = []
	for id in recent:
		var ach = _find_achievement(id)
		if ach:
			result.append({
				id: ach.id,
				name: ach.name,
				icon: ach.icon,
				reward_coins: ach.reward_coins
			})
	return result

static func _find_achievement(id: String) -> Dictionary:
	for ach in ACHIEVEMENT_DEFINITIONS:
		if ach.id == id:
			return ach
	return {}

static func _unlock_achievement(achievement_id: String, state: AchievementState) -> bool:
	if achievement_id in state.unlocked:
		return false
	
	state.unlocked.append(achievement_id)
	state.total_unlocked += 1
	
	var achievement = _find_achievement(achievement_id)
	if achievement:
		state.total_coins_rewarded += achievement.reward_coins
		CoinSystem.add_coins(achievement.reward_coins, "achievement_%s" % achievement_id)
	
	print("Achievement unlocked: %s" % achievement_id)
	_save_state(state)
	return true

static func _load_state() -> AchievementState:
	var file = FileAccess.open("user://achievements.dat", FileAccess.READ)
	if not file:
		return AchievementState.new()
	
	var json = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json)
	if data.error != OK:
		return AchievementState.new()
	
	var state = AchievementState.new()
	state.unlocked = data.get("unlocked", [])
	state.progress = data.get("progress", {})
	state.total_unlocked = data.get("total_unlocked", 0)
	state.total_coins_rewarded = data.get("total_coins_rewarded", 0)
	return state

static func _save_state(state: AchievementState) -> void:
	var file = FileAccess.open("user://achievements.dat", FileAccess.WRITE)
	if not file:
		push_error("Could not save achievements")
		return
	
	var dict = {
		"unlocked": state.unlocked,
		"progress": state.progress,
		"total_unlocked": state.total_unlocked,
		"total_coins_rewarded": state.total_coins_rewarded
	}
	
	var json = JSON.stringify(dict, "\t")
	file.store_string(json)
	file.close()

## Check and update common triggers
static func check_level_complete(level_index: int, stars: int, moves: int, bank_used: bool) -> void:
	# Level completion
	update_progress("first_level", 1)
	update_progress("level_5", 1)
	update_progress("level_10", 1)
	update_progress("level_20", 1)
	update_progress("level_30", 1)
	
	# Stars
	update_progress("star_5", stars)
	update_progress("star_15", stars)
	update_progress("star_30", stars)
	
	# Perfect level
	if stars == 3:
		update_progress("perfect_1", 1)
		update_progress("perfect_5", 1)
		update_progress("perfect_10", 1)
	
	# No bank used
	if not bank_used:
		update_progress("bank_0", 1)
		update_progress("bank_5", 1)
		update_progress("no_bank_10", 1)
	
	# Speed run
	if moves <= _get_min_moves_for_level(level_index):
		update_progress("speed_1", 1)
		if not bank_used:
			update_progress("no_bank_10", 1)

static func check_joker_use(joker_type: int) -> void:
	update_progress("joker_1", 1)
	update_progress("joker_5", 1)
	
	if joker_type == 0: update_progress("joker_all", 1)  # EK_BANK
	if joker_type == 1: update_progress("joker_all", 1)  # CAGIR
	if joker_type == 2: update_progress("joker_all", 1)  # PARTI
	if joker_type == 3: update_progress("joker_all", 1)  # GOZCU

static func check_skin_purchase() -> void:
	update_progress("skin_1", 1)
	update_progress("skin_5", 1)
	update_progress("skin_all", 1)

static func check_coin_milestone() -> void:
	var coins = CoinSystem.get_total_earned()
	if coins >= 1000: update_progress("coins_1000", 1)
	if coins >= 10000: update_progress("coins_10000", 1)

static func check_daily_streak(streak: int) -> void:
	if streak >= 3: update_progress("streak_3", 1)
	if streak >= 7: update_progress("streak_7", 1)
	if streak >= 30: update_progress("streak_30", 1)

static func check_all_achievements() -> void:
	var state = _load_state()
	var total = ACHIEVEMENT_DEFINITIONS.size()
	if state.total_unlocked >= total - 1:  # All but hidden one
		update_progress("all_achievements", 1)

static func _find_achievement(id: String) -> Dictionary:
	for ach in ACHIEVEMENT_DEFINITIONS:
		if ach.id == id:
			return ach
	return {}

static func _load_state() -> AchievementState:
	var file = FileAccess.open("user://achievements.dat", FileAccess.READ)
	if not file:
		return AchievementState.new()
	
	var json = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json)
	if data.error != OK:
		return AchievementState.new()
	
	var state = AchievementState.new()
	state.unlocked = data.get("unlocked", [])
	state.progress = data.get("progress", {})
	state.total_unlocked = data.get("total_unlocked", 0)
	state.total_coins_rewarded = data.get("total_coins_rewarded", 0)
	return state

static func _save_state(state: AchievementState) -> void:
	var file = FileAccess.open("user://achievements.dat", FileAccess.WRITE)
	if not file:
		push_error("Could not save achievements")
		return
	
	var dict = {
		"unlocked": state.unlocked,
		"progress": state.progress,
		"total_unlocked": state.total_unlocked,
		"total_coins_rewarded": state.total_coins_rewarded
	}
	
	var json = JSON.stringify(dict, "\t")
	file.store_string(json)
	file.close()