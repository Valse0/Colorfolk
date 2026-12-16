extends Node
class_name Leaderboard

## Colorfolk - Leaderboard System
## Manages local and online leaderboards for scores, speed, efficiency

const LEADERBOARD_FILE = "user://leaderboard.dat"

## Leaderboard types
enum LeaderboardType {
	BEST_TIME = 0,
	FEWEST_MOVES = 1,
	MOST_STARS = 2,
	LEVELS_COMPLETED = 3,
	TOTAL_SCORE = 4,
	STREAK = 5,
	COINS_EARNED = 6
}

## Leaderboard entry
class LeaderboardEntry:
	var player_name: String = "Player"
	var score: int = 0
	var level_index: int = 0
	var timestamp: int = 0
	var stars: int = 0
	var moves: int = 0
	var time_seconds: float = 0.0

## Leaderboard data
class LeaderboardData:
	var entries: Dictionary = {}  # LeaderboardType -> Array[LeaderboardEntry]
	var player_name: String = "Player"
	var player_id: String = ""

func _ready() -> void:
	pass

## Submit score
static func submit_score(board_type: int, score: int, level_index: int = 0, stars: int = 0, moves: int = 0, time_seconds: float = 0.0) -> void:
	var state = _load_state()
	
	var entry = LeaderboardEntry.new()
	entry.player_name = state.player_name
	entry.score = score
	entry.level_index = level_index
	entry.timestamp = Time.get_unix_time_from_system()
	entry.stars = stars
	entry.moves = moves
	entry.time_seconds = time_seconds
	
	if not state.entries.has(board_type):
		state.entries[board_type] = []
	
	state.entries[board_type].append(entry)
	
	# Sort and keep top 100
	state.entries[board_type].sort_custom(_compare_entries)
	if state.entries[board_type].size() > 100:
		state.entries[board_type].resize(100)
	
	_save_state()

## Get leaderboard
static func get_leaderboard(board_type: int, limit: int = 10) -> Array[LeaderboardEntry]:
	var state = _load_state()
	
	if not state.entries.has(board_type):
		return []
	
	var entries = state.entries[board_type].duplicate()
	
	# Filter by level if specified
	var filtered = entries
	# (Could add level filtering here)
	
	# Sort by score (descending for most, ascending for time)
	var entries_copy = filtered.duplicate()
	entries_copy.sort_custom(_compare_entries)
	
	return entries_copy.slice(0, limit)

## Get player rank
static func get_player_rank(board_type: int) -> int:
	var state = _load_state()
	if not state.entries.has(board_type):
		return 0
	
	var entries = state.entries[board_type]
	var player_name = _load_state().player_name
	
	for i in range(entries.size()):
		if entries[i].player_name == state.player_name:
			return i + 1
	
	return 0

## Get player's best score
static func get_player_best(board_type: int) -> LeaderboardEntry:
	var state = _load_state()
	if not state.entries.has(board_type):
		return null
	
	var entries = state.entries[board_type]
	var player_name = _load_state().player_name
	
	for entry in entries:
		if entry.player_name == state.player_name:
			return entry
	
	return null

## Set player name
static func set_player_name(name: String) -> void:
	var state = _load_state()
	state.player_name = name
	_save_state()

## Get player name
static func get_player_name() -> String:
	var state = _load_state()
	return state.player_name

## Get leaderboard for level
static func get_level_leaderboard(level_index: int, limit: int = 10) -> Array[LeaderboardEntry]:
	var state = _load_state()
	var results = []
	
	for board_type in LeaderboardType:
		if state.entries.has(board_type):
			for entry in state.entries[board_type]:
				if entry.level_index == level_index:
					results.append(entry)
	
	results.sort_custom(_compare_entries)
	return results.slice(0, 10)

## Submit level score
static func submit_level_score(level_index: int, stars: int, moves: int, time_seconds: float) -> void:
	# Best time
	submit_score(LeaderboardType.BEST_TIME, (1000000 - int(time_seconds * 1000)), level_index, stars, moves, time_seconds)
	
	# Fewest moves
	submit_score(LeaderboardType.FEWEST_MOVES, (10000 - moves), level_index, stars, moves, 0)
	
	# Most stars
	submit_score(LeaderboardType.MOST_STARS, stars * 1000 + (100 - moves), level_index, stars, moves, 0)

## Get global stats
static func get_global_stats() -> Dictionary:
	var state = _load_state()
	
	var total_entries = 0
	var total_players = 0
	var players = {}
	
	for board_type in state.entries:
		for entry in state.entries[board_type]:
			total_entries += 1
			if not players.has(entry.player_name):
				players[entry.player_name] = true
	
	var total_players_count = players.size()
	
	return {
		total_entries: total_entries,
		total_players: total_players_count,
		total_leaderboards: LeaderboardType.KEY_COUNT
	}

static func _compare_entries(a: LeaderboardEntry, b: LeaderboardEntry) -> int:
	# Higher score first for most boards
	# For time-based (BEST_TIME), lower time = better score
	if b.score != a.score:
		return b.score - a.score
	
	# Tie-breaker: fewer moves
	if b.moves != a.moves:
		return a.moves - b.moves
	
	# Tie-breaker: more stars
	if b.stars != a.stars:
		return b.stars - a.stars
	
	# Tie-breaker: earlier timestamp
	return a.timestamp - b.timestamp

static func _load_state() -> LeaderboardData:
	var file = FileAccess.open("user://leaderboard.dat", FileAccess.READ)
	if not file:
		return LeaderboardData.new()
	
	var json = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json)
	if data.error != OK:
		return LeaderboardData.new()
	
	var state = LeaderboardData.new()
	state.entries = data.get("entries", {})
	state.player_name = data.get("player_name", "Player")
	state.player_id = data.get("player_id", _generate_player_id())
	return state

static func _save_state(state: LeaderboardData) -> void:
	var file = FileAccess.open("user://leaderboard.dat", FileAccess.WRITE)
	if not file:
		push_error("Could not save leaderboard")
		return
	
	var dict = {
		"entries": {},
		"player_name": state.player_name,
		"player_id": state.player_id
	}
	
	for board_type, entries in state.entries:
		var entries_array = []
		for entry in entries:
			entries_array.append(_entry_to_dict(entry))
		dict.entries[str(board_type)] = entries_array
	
	var json = JSON.stringify(dict, "\t")
	file.store_string(json)
	file.close()

static func _generate_player_id() -> String:
	return "player_%d_%d" % [Time.get_unix_time_from_system(), randi()]

static func _generate_player_id_static() -> String:
	return "player_%d_%d" % [Time.get_unix_time_from_system(), randi()]

static func _entry_to_dict(entry: LeaderboardEntry) -> Dictionary:
	return {
		"player_name": entry.player_name,
		"score": entry.score,
		"level_index": entry.level_index,
		"timestamp": entry.timestamp,
		"stars": entry.stars,
		"moves": entry.moves,
		"time_seconds": entry.time_seconds
	}