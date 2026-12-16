extends Node
class_name NotificationSystem

## Colorfolk - Notification System
## Manages in-game notifications, toasts, and popups

const NOTIFICATION_FILE = "user://notifications.dat"

## Notification types
enum NotificationType {
	INFO = 0,
	SUCCESS = 1,
	WARNING = 2,
	ERROR = 3,
	ACHIEVEMENT = 2,  # Same as SUCCESS for display
	REWARD = 1        # Same as SUCCESS
}

## Notification data
class Notification:
	var id: String = ""
	var type: int = NotificationType.INFO
	var title: String = ""
	var message: String = ""
	var timestamp: int = 0
	var read: bool = false
	var auto_dismiss: bool = true
	var duration: float = 3.0
	var action: String = ""  # Optional action button text
	var action_callback: Callable = null

## Notification queue
class NotificationQueue:
	var pending: Array[Notification] = []
	var history: Array[Notification] = []
	var max_history: int = 50

func _ready() -> void:
	pass

## Show notification
static func show(title: String, message: String, type: int = NotificationType.INFO, duration: float = 3.0, action: String = "", callback: Callable = null) -> String:
	var notification = Notification.new()
	notification.id = _generate_id()
	notification.type = type
	notification.title = title
	notification.message = message
	notification.timestamp = Time.get_unix_time_from_system()
	notification.duration = duration
	notification.action = action
	notification.action_callback = callback
	
	# Add to queue
	var queue = _load_queue()
	queue.pending.append(notification)
	
	# Limit history
	if queue.history.size() >= 50:
		queue.history.remove_at(0)
	queue.history.append(notification)
	
	_save_queue(notification, true)
	
	print("Notification: [%s] %s - %s" % [_get_type_name(type), title, message])
	
	return notification.id

## Convenience methods
static func info(title: String, message: String, duration: float = 3.0) -> String:
	return show(title, message, NotificationType.INFO, duration)

static func success(title: String, message: String, duration: float = 3.0) -> String:
	return show(title, message, NotificationType.SUCCESS, duration)

static func warning(title: String, message: String, duration: float = 4.0) -> String:
	return show(title, message, NotificationType.WARNING, duration)

static func error(title: String, message: String, duration: float = 5.0) -> String:
	return show(title, message, NotificationType.ERROR, duration)

static func achievement(title: String, message: String) -> String:
	return show(title, message, NotificationType.ACHIEVEMENT, 5.0)

static func reward(title: String, message: String) -> String:
	return show(title, message, NotificationType.REWARD, 4.0)

## Show with action button
static func show_with_action(title: String, message: String, action_text: String, callback: Callable, type: int = NotificationType.INFO, duration: float = 5.0) -> String:
	var notification = Notification.new()
	notification.id = _generate_id()
	notification.type = type
	notification.title = title
	notification.message = message
	notification.timestamp = Time.get_unix_time_from_system()
	notification.duration = duration
	notification.action = action_text
	notification.action_callback = callback
	notification.auto_dismiss = false
	
	var queue = _load_queue()
	queue.pending.append(notification)
	queue.history.append(notification)
	
	_save_queue(notification, true)
	
	return notification.id

## Get pending notifications
static func get_pending() -> Array[Notification]:
	var queue = _load_queue()
	return queue.pending.duplicate()

## Get history
static func get_history(limit: int = 20) -> Array[Notification]:
	var queue = _load_queue()
	var count = min(limit, queue.history.size())
	return queue.history.slice(-count)

## Mark as read
static func mark_read(notification_id: String) -> void:
	var queue = _load_queue()
	
	for notification in queue.pending:
		if notification.id == notification_id:
			notification.read = true
			_save_queue(notification, false)
			return
	
	for notification in queue.history:
		if notification.id == notification_id:
			notification.read = true
			_save_queue(notification, false)
			return

## Dismiss notification
static func dismiss(notification_id: String) -> void:
	var queue = _load_queue()
	
	for i in range(queue.pending.size()):
		if queue.pending[i].id == notification_id:
			queue.pending.remove_at(i)
			_save_queue(null, false)
			return

## Clear all pending
static func clear_all() -> void:
	var queue = NotificationQueue.new()
	_save_queue(null, false)

## Get unread count
static func get_unread_count() -> int:
	var queue = _load_queue()
	var count = 0
	for n in queue.pending:
		if not n.read:
			count += 1
	return count

## Game-specific notifications
static func notify_level_complete(level: int, stars: int) -> void:
	success("Level %d Complete!" % [level], "Earned %d stars!" % stars)

static func notify_level_failed(level: int) -> void:
	error("Level Failed", "Try again!")

static func notify_house_complete(house_name: String) -> void:
	success("House Complete", "%s is now complete!" % house_name)

static func notify_achievement_unlocked(name: String) -> void:
	achievement("Achievement Unlocked!", name)

static func notify_daily_reward(amount: int, type: String) -> void:
	reward("Daily Reward", "Received %d %s!" % [amount, type])

static func notify_joker_earned(name: String) -> void:
	reward("Joker Earned", "You got: %s" % name)

static func notify_skin_unlocked(name: String) -> void:
	achievement("Skin Unlocked", "%s is now available!" % name)

static func notify_level_up(level: int) -> void:
	achievement("Level Up!", "Reached Level %d" % level)

static func notify_streak_milestone(days: int) -> void:
	achievement("Streak Milestone", "%d day streak!" % days)

static func notify_joker_ready(joker_name: String) -> void:
	info("Joker Ready", "%s is ready to use!" % joker_name)

static func notify_bank_full() -> void:
	warning("Bank Full", "Make room for more groups!")

static func notify_no_moves() -> void:
	error("No Valid Moves", "Try using a joker or restart the level.")

static func notify_connection_lost() -> void:
	warning("Connection Lost", "Trying to reconnect...")

static func notify_update_available(version: String) -> void:
	info("Update Available", "Version %s is ready to download." % version)

## Get unread count
static func get_unread_count() -> int:
	var queue = _load_queue()
	var count = 0
	for n in queue.pending:
		if not n.read:
			count += 1
	return count

## Settings
static func set_auto_dismiss(enabled: bool) -> void:
	var queue = _load_queue()
	for n in queue.pending:
		n.auto_dismiss = enabled
	_save_queue(null, false)

static func set_default_duration(duration: float) -> void:
	# Could store in settings
	pass

## Private methods
static func _load_queue() -> NotificationQueue:
	var file = FileAccess.open("user://notifications.dat", FileAccess.READ)
	if not file:
		return NotificationQueue.new()
	
	var json = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json)
	if data.error != OK:
		return NotificationQueue.new()
	
	var queue = NotificationQueue.new()
	queue.pending = data.get("pending", [])
	queue.history = data.get("history", [])
	queue.max_history = data.get("max_history", 50)
	return queue

static func _save_queue(notification: Notification, is_new: bool) -> void:
	var queue = _load_queue()
	
	if is_new and notification:
		# Already added in show()
		pass
	
	# Limit history
	if queue.history.size() > queue.max_history:
		queue.history = queue.history.slice(-queue.max_history)
	
	var file = FileAccess.open("user://notifications.dat", FileAccess.WRITE)
	if not file:
		push_error("Could not save notifications")
		return
	
	var dict = {
		"pending": [],
		"history": [],
		"max_history": 50
	}
	
	for n in queue.pending:
		dict.pending.append(_notification_to_dict(n))
	
	for n in queue.history:
		dict.history.append(_notification_to_dict(n))
	
	var json = JSON.stringify(dict, "\t")
	file.store_string(json)
	file.close()

static func _notification_to_dict(n: Notification) -> Dictionary:
	return {
		"id": n.id,
		"type": n.type,
		"title": n.title,
		"message": n.message,
		"timestamp": n.timestamp,
		"read": n.read,
		"auto_dismiss": n.auto_dismiss,
		"duration": n.duration,
		"action": n.action
	}

static func _generate_id() -> String:
	return "%d_%d" % [Time.get_unix_time_from_system(), randi()]

static func _get_type_name(type: int) -> String:
	match type:
		NotificationType.INFO: return "INFO"
		NotificationType.SUCCESS: return "SUCCESS"
		NotificationType.WARNING: return "WARNING"
		NotificationType.ERROR: return "ERROR"
		_: return "UNKNOWN"