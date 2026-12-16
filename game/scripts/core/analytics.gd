extends Node
class_name Analytics

## Colorfolk - Analytics System
## Tracks player behavior, level performance, and game metrics

const ANALYTICS_FILE = "user://analytics.dat"

## Event types
enum EventType {
	LEVEL_START = 0,
	LEVEL_COMPLETE = 1,
	LEVEL_FAIL = 2,
	LEVEL_RESTART = 3,
	GROUP_SEND = 4,
	GROUP_BANK = 5,
	HOUSE_COMPLETE = 6,
	LEVEL_COMPLETE = 7,
	JOKER_USE = 8,
	SKIN_PURCHASE = 9,
	COIN_EARN = 10,
	COIN_SPEND = 11,
	DAILY_CLAIM = 11,
	ACHIEVEMENT_UNLOCK = 12,
	SETTINGS_CHANGE = 13,
	SESSION_START = 13,
	SESSION_END = 14
}

## Analytics event
class AnalyticsEvent:
	var timestamp: int = 0
	var event_type: int = 0
	var level_index: int = 0
	var data: Dictionary = {}

## Session data
class SessionData:
	var session_id: String = ""
	var start_time: int = 0
	var end_time: int = 0
	var level_index: int = 0
	var events: Array[AnalyticsEvent] = []
	var moves: int = 0
	var groups_sent: int = 0
	var bank_uses: int = 0
	var jokers_used: int = 0

## Analytics state
class AnalyticsState:
	var sessions: Array[SessionData] = []
	var current_session: SessionData = null
	var total_sessions: int = 0
	var total_playtime: float = 0.0

func _ready() -> void:
	pass

## Start new session
static func start_session(level_index: int = 0) -> String:
	var state = _load_state()
	
	var session = SessionData.new()
	session.session_id = _generate_session_id()
	session.start_time = Time.get_unix_time_from_system()
	session.level_index = level_index
	session.events = []
	session.moves = 0
	session.groups_sent = 0
	session.bank_uses = 0
	session.jokers_used = 0
	
	state.current_session = session
	state.total_sessions += 1
	
	_save_state(state)
	
	# Track session start event
	track_event(Analytics.EventType.SESSION_START, {"level": level_index})
	
	return session.session_id

## End current session
static func end_session() -> void:
	var state = _load_state()
	
	if state.current_session:
		state.current_session.end_time = Time.get_unix_time_from_system()
		state.sessions.append(state.current_session)
		state.total_playtime += (state.current_session.end_time - state.current_session.start_time) / 1000.0
		state.current_session = null
		
		_save_state(state)
		
		# Track session end event
		track_event(Analytics.EventType.SESSION_END, {"playtime": state.total_playtime})

## Track event
static func track_event(event_type: int, data: Dictionary = {}) -> void:
	var state = _load_state()
	
	if not state.current_session:
		return
	
	var event = AnalyticsEvent.new()
	event.timestamp = Time.get_unix_time_from_system()
	event.event_type = event_type
	event.level_index = state.current_session.level_index
	event.data = data
	
	state.current_session.events.append(event)
	
	# Update session counters
	match event_type:
		Analytics.EventType.GROUP_SEND:
			state.current_session.groups_sent += 1
		Analytics.EventType.GROUP_BANK:
			state.current_session.bank_uses += 1
		Analytics.EventType.JOKER_USE:
			state.current_session.jokers_used += 1
	
	_save_state(state)

## Track level start
static func track_level_start(level_index: int) -> void:
	track_event(Analytics.EventType.LEVEL_START, {"level": level_index})

## Track level complete
static func track_level_complete(level_index: int, stars: int, moves: int, time_seconds: float) -> void:
	track_event(Analytics.EventType.LEVEL_COMPLETE, {
		"level": level_index,
		"stars": stars,
		"moves": moves,
		"time": time_seconds
	})

## Track level fail
static func track_level_fail(level_index: int, moves: int) -> void:
	track_event(Analytics.EventType.LEVEL_FAIL, {
		"level": level_index,
		"moves": moves
	})

## Track group send
static func track_group_send(group_index: int, color: int, count: int) -> void:
	track_event(Analytics.EventType.GROUP_SEND, {
		"group_index": group_index,
		"color": color,
		"count": count
	})

## Track joker use
static func track_joker_use(joker_type: int) -> void:
	track_event(Analytics.EventType.JOKER_USE, {"type": joker_type})

## Track skin purchase
static func track_skin_purchase(skin_id: int, price: int) -> void:
	track_event(Analytics.EventType.SKIN_PURCHASE, {
		"skin_id": skin_id,
		"price": price
	})

## Track coin earn/spend
static func track_coin_change(amount: int, source: String) -> void:
	if amount > 0:
		track_event(Analytics.EventType.COIN_EARN, {"amount": amount, "source": source})
	else:
		track_event(Analytics.EventType.COIN_SPEND, {"amount": abs(amount), "source": source})

## Track daily claim
static func track_daily_claim(reward_type: int, amount: int) -> void:
	track_event(Analytics.EventType.DAILY_CLAIM, {
		"reward_type": reward_type,
		"amount": amount
	})

## Track achievement unlock
static func track_achievement_unlock(achievement_id: String) -> void:
	track_event(Analytics.EventType.ACHIEVEMENT_UNLOCK, {"id": achievement_id})

## Track settings change
static func track_settings_change(setting: String, value: Variant) -> void:
	track_event(Analytics.EventType.SETTINGS_CHANGE, {
		"setting": setting,
		"value": value
	})

## Get session summary
static func get_session_summary() -> Dictionary:
	var state = _load_state()
	
	if not state.current_session:
		return {}
	
	var session = state.current_session
	var duration = (Time.get_unix_time_from_system() - session.start_time) / 1000.0
	
	return {
		"session_id": session.session_id,
		"level": session.level_index,
		"duration_seconds": duration,
		"moves": session.moves,
		"groups_sent": session.groups_sent,
		"bank_uses": session.bank_uses,
		"jokers_used": session.jokers_used,
		"events": session.events.size()
	}

## Get total playtime
static func get_total_playtime() -> float:
	var state = _load_state()
	return state.total_playtime

## Get total sessions
static func get_total_sessions() -> int:
	var state = _load_state()
	return state.total_sessions

## Get level statistics
static func get_level_stats(level_index: int) -> Dictionary:
	var state = _load_state()
	var stats = {
		"plays": 0,
		"completions": 0,
		"failures": 0,
		"total_moves": 0,
		"avg_moves": 0.0,
		"total_time": 0.0
	}
	
	for session in state.sessions:
		if session.level_index == level_index:
			stats.plays += 1
			
			for event in session.events:
				if event.event_type == Analytics.EventType.LEVEL_COMPLETE:
					stats.completions += 1
					stats.total_moves += event.data.get("moves", 0)
					stats.total_time += event.data.get("time", 0.0)
				elif event.event_type == Analytics.EventType.LEVEL_FAIL:
					stats.failures += 1
	
	if stats.completions > 0:
		stats.avg_moves = float(stats.total_moves) / float(stats.completions)
	
	return stats

## Export analytics data
static func export_data() -> String:
	var state = _load_state()
	var data = {
		"sessions": [],
		"total_sessions": state.total_sessions,
		"total_playtime": state.total_playtime
	}
	
	for session in state.sessions:
		data.sessions.append({
			"session_id": session.session_id,
			"level": session.level_index,
			"start": session.start_time,
			"end": session.end_time,
			"moves": session.moves,
			"groups_sent": session.groups_sent,
			"bank_uses": session.bank_uses,
			"jokers_used": session.jokers_used,
			"events": session.events
		})
	
	return JSON.stringify(data, "\t")

## Clear all analytics
static func clear_analytics() -> void:
	var file = FileAccess.open("user://analytics.dat", FileAccess.WRITE)
	if file:
		file.store_string("{}")
		file.close()

static func _generate_session_id() -> String:
	var now = Time.get_unix_time_from_system()
	return "%d_%d" % [now, randi()]

static func _load_state() -> AnalyticsState:
	var file = FileAccess.open("user://analytics.dat", FileAccess.READ)
	if not file:
		return AnalyticsState.new()
	
	var json = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json)
	if data.error != OK:
		return AnalyticsState.new()
	
	var state = AnalyticsState.new()
	state.sessions = data.get("sessions", [])
	state.total_sessions = data.get("total_sessions", 0)
	state.total_playtime = data.get("total_playtime", 0.0)
	return state

static func _save_state(state: AnalyticsState) -> void:
	var file = FileAccess.open("user://analytics.dat", FileAccess.WRITE)
	if not file:
		push_error("Could not save analytics")
		return
	
	var dict = {
		"sessions": [],
		"total_sessions": state.total_sessions,
		"total_playtime": state.total_playtime
	}
	
	for session in state.sessions:
		var session_dict = {
			"session_id": session.session_id,
			"level_index": session.level_index,
			"start_time": session.start_time,
			"end_time": session.end_time,
			"moves": session.moves,
			"groups_sent": session.groups_sent,
			"bank_uses": session.bank_uses,
			"jokers_used": session.jokers_used,
			"events": []
		}
		
		for event in session.events:
			dict.events.append({
				"timestamp": event.timestamp,
				"event_type": event.event_type,
				"level_index": event.level_index,
				"data": event.data
			})
		
		dict.sessions.append(session_dict)
	
	var json = JSON.stringify(dict, "\t")
	file.store_string(json)
	file.close()