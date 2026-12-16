extends Node
class_name TutorialSystem

## Colorfolk - Tutorial System
## Manages interactive tutorials, hints, and guided gameplay

const TUTORIAL_FILE = "user://tutorial.dat"

## Tutorial steps
class TutorialStep:
	var id: String = ""
	var title: String = ""
	var message: String = ""
	var target_node: NodePath = NodePath("")
	var arrow_direction: int = 0  # 0=up, 1=right, 2=down, 3=left
	var wait_for_action: bool = false
	var action_type: String = ""  # "click", "drag", "send_group", etc.
	var target_group_color: int = -1
	var skip_allowed: bool = true
	var highlight_area: Rect2 = Rect2()

## Tutorial definition
class Tutorial:
	var id: String = ""
	var name: String = ""
	var description: String = ""
	var steps: Array[TutorialStep] = []
	var required_level: int = 1
	var once_only: bool = true

## Tutorial state
class TutorialState:
	var completed: Array[String] = []
	var current_tutorial: String = ""
	var current_step: int = 0
	var step_progress: Dictionary = {}  # step_id -> progress data
	var shown_hints: Array[String] = []

func _ready() -> void:
	pass

## Tutorial definitions
static const TUTORIAL_DEFINITIONS = {
	"welcome": Tutorial.new(
		id: "welcome",
		name: "Welcome to Colorfolk",
		description: "Learn the basics of Colorfolk",
		required_level: 1,
		steps: [
			TutorialStep.new(
				id: "welcome_1",
				title: "Welcome!",
				message: "Welcome to Colorfolk! Your goal is to guide colorful characters to their matching homes.",
				wait_for_action: false
			),
			TutorialStep.new(
				id: "welcome_2",
				title: "Match Colors",
				message: "Each character has a color. They can only enter houses of the same color.",
				target_node: NodePath("../CharacterMultiMesh"),
				wait_for_action: false
			),
			TutorialStep.new(
				id: "welcome_3",
				title: "Send Groups",
				message: "Tap a group on the road to send them on their journey!",
				target_node: NodePath("../CharacterMultiMesh"),
				wait_for_action: true,
				action_type: "send_group",
				target_group_color: 0
			),
		]
	),
	
	"bank": Tutorial.new(
		id: "bank",
		name: "The Bank System",
		description: "Learn about the bank system",
		required_level: 2,
		steps: [
			TutorialStep.new(
				id: "bank_1",
				title: "The Bank",
				message: "If a group can't find a matching house, they go to the bank.",
				target_node: NodePath("../BankArea"),
				wait_for_action: false
			),
			TutorialStep.new(
				id: "bank_2",
				title: "Bank Limit",
				message: "The bank has limited space. If it's full and a group can't enter a house, you lose!",
				target_node: NodePath("../BankArea"),
				wait_for_action: false
			),
			TutorialStep.new(
				id: "bank_3",
				title: "Reusing Bank Groups",
				message: "Groups in the bank can be sent again later when their houses become available.",
				target_node: NodePath("../BankArea"),
				wait_for_action: true,
				action_type: "send_bank_group"
			),
		]
	),
	
	"jokers": Tutorial.new(
		id: "jokers",
		name: "Joker Powers",
		description: "Learn about special Joker powers",
		required_level: 3,
		steps: [
			TutorialStep.new(
				id: "joker_1",
				title: "Jokers",
				message: "Jokers are special powers that help you in tough situations.",
				wait_for_action: false
			),
			TutorialStep.new(
				id: "joker_2",
				title: "Ek Bank",
				message: "Adds an extra bank slot for this level.",
				wait_for_action: false
			),
			TutorialStep.new(
				id: "joker_3",
				title: "Çağır",
				message: "Call a group from the queue to send immediately.",
				wait_for_action: false
			),
			TutorialStep.new(
				id: "joker_4",
				title: "Parti",
				message: "Bank group enters houses from the inside out!",
				wait_for_action: false
			),
			TutorialStep.new(
				id: "joker_5",
				title: "Gözcü",
				message: "Preview where a group will go before sending.",
				wait_for_action: true,
				action_type: "use_gozcu"
			),
		]
	),
	
	"hand_holding": Tutorial.new(
		id: "hand_holding",
		name: "Hand-holding Groups",
		description: "Two groups of the same color can hold hands",
		required_level: 5,
		steps: [
			TutorialStep.new(
				id: "hh_1",
				title: "Hand-holding",
				message: "Two groups of the same color can hold hands and move together!",
				wait_for_action: false
			),
			TutorialStep.new(
				id: "hh_2",
				title: "Double Power",
				message: "They enter houses twice as fast and need 2 bank slots.",
				wait_for_action: false
			),
		]
	),
	
	"hooded": Tutorial.new(
		id: "hooded",
		name: "Hooded Groups",
		description: "Mysterious groups with hidden colors",
		required_level: 4,
		steps: [
			TutorialStep.new(
				id: "hooded_1",
				title: "Mystery Groups",
				message: "Some groups wear hoods! Their color is hidden until they reach the front.",
				wait_for_action: false
			),
			TutorialStep.new(
				id: "hooded_2",
				title: "Reveal",
				message: "Watch carefully when they reach the front - their true color is revealed!",
				wait_for_action: false
			),
		]
	),
	
	"door_houses": Tutorial.new(
		id: "door_houses",
		name: "Door Houses",
		description: "Houses with specific entry points",
		required_level: 11,
		steps: [
			TutorialStep.new(
				id: "door_1",
				title: "Door Houses",
				message: "Some houses have doors! Characters can only enter from the door side.",
				wait_for_action: false
			),
			TutorialStep.new(
				id: "door_2",
				title: "Plan Your Route",
				message: "Check the door direction before sending groups!",
				wait_for_action: false
			),
		]
	),
	
	"bank_management": Tutorial.new(
		id: "bank_management",
		name: "Advanced Bank Management",
		description: "Master the bank system",
		required_level: 6,
		steps: [
			TutorialStep.new(
				id: "bm_1",
				title: "Bank Strategy",
				message: "Plan ahead! Send groups that can't enter houses now to the bank.",
				wait_for_action: false
			),
			TutorialStep.new(
				id: "bm_2",
				title: "Bank Timing",
				message: "Send bank groups at the right time to fill houses efficiently!",
				wait_for_action: true,
				action_type: "send_bank_group"
			),
		]
	),
}

## Tutorial state
class TutorialState:
	var completed: Array[String] = []
	var current_tutorial: String = ""
	var current_step: int = 0
	var step_start_time: int = 0
	var skipped: Array[String] = []

func _ready() -> void:
	pass

## Start tutorial
static func start_tutorial(tutorial_id: String) -> bool:
	var state = _load_state()
	
	if tutorial_id in state.completed:
		print("Tutorial %s already completed" % tutorial_id)
		return false
	
	if tutorial_id not in TUTORIAL_DEFINITIONS:
		push_error("Tutorial not found: %s" % tutorial_id)
		return false
	
	var tutorial = TUTORIAL_DEFINITIONS[tutorial_id]
	var save = SaveSystem.load_game()
	
	if save.current_level < tutorial.required_level:
		print("Level requirement not met for tutorial: %s" % tutorial_id)
		return false
	
	state.current_tutorial = tutorial_id
	state.current_step = 0
	state.step_start_time = Time.get_unix_time_from_system()
	
	_save_state(state)
	
	print("Started tutorial: %s" % tutorial_id)
	return true

## Get current tutorial
static func get_current_tutorial() -> Dictionary:
	var state = _load_state()
	
	if state.current_tutorial == "":
		return {}
	
	var tutorial = TUTORIAL_DEFINITIONS.get(state.current_tutorial)
	if not tutorial:
		return {}
	
	if state.current_step >= tutorial.steps.size():
		return {"completed": true}
	
	var step = tutorial.steps[state.current_step]
	var elapsed = Time.get_unix_time_from_system() - state.step_start_time
	
	return {
		tutorial_id: state.current_tutorial,
		step_index: state.current_step,
		total_steps: tutorial.steps.size(),
		step: {
			id: step.id,
			title: step.title,
			message: step.message,
			target_node: step.target_node,
			wait_for_action: step.wait_for_action,
			action_type: step.action_type,
			target_group_color: step.target_group_color,
			skip_allowed: step.skip_allowed
		},
		elapsed_time: elapsed
	}

## Advance to next step
static func next_step() -> bool:
	var state = _load_state()
	
	if state.current_tutorial == "":
		return false
	
	var tutorial = TUTORIAL_DEFINITIONS.get(state.current_tutorial)
	if not tutorial:
		return false
	
	state.current_step += 1
	state.step_start_time = Time.get_unix_time_from_system()
	
	if state.current_step >= TUTORIAL_DEFINITIONS[state.current_tutorial].steps.size():
		# Tutorial completed
		_complete_tutorial(state)
		return true
	
	_save_state(state)
	return true

## Skip current step
static func skip_step() -> bool:
	var state = _load_state()
	
	if state.current_tutorial == "":
		return false
	
	var tutorial = TUTORIAL_DEFINITIONS.get(state.current_tutorial)
	if not tutorial:
		return false
	
	var step = tutorial.steps[state.current_step]
	
	if not step.skip_allowed:
		return false
	
	state.skipped.append(TUTORIAL_DEFINITIONS[state.current_tutorial].id + "_" + step.id)
	return next_step()

## Skip entire tutorial
static func skip_tutorial() -> bool:
	var state = _load_state()
	
	if state.current_tutorial == "":
		return false
	
	var tutorial_id = state.current_tutorial
	state.skipped.append(tutorial_id)
	return _complete_tutorial(state)

## Check if action completes current step
static func check_action(action_type: String, params: Dictionary = {}) -> bool:
	var state = _load_state()
	
	if state.current_tutorial == "":
		return false
	
	var tutorial = TUTORIAL_DEFINITIONS.get(state.current_tutorial)
	if not tutorial:
		return false
	
	if state.current_step >= tutorial.steps.size():
		return false
	
	var step = tutorial.steps[state.current_step]
	
	if step.wait_for_action and step.action_type == action_type:
		# Check specific parameters
		if action_type == "send_group" and step.target_group_color >= 0:
			var group_color = params.get("color", -1)
			if group_color != step.target_group_color:
				return false
		
		# Advance step
		next_step()
		return true
	
	return false

## Get current step info
static func get_current_step() -> Dictionary:
	return get_current_tutorial()

## Check if tutorial is completed
static func is_completed(tutorial_id: String) -> bool:
	var state = _load_state()
	return tutorial_id in state.completed

## Get all tutorials status
static func get_all_tutorials_status() -> Array[Dictionary]:
	var state = _load_state()
	var result = []
	
	for id in TUTORIAL_DEFINITIONS:
		var tutorial = TUTORIAL_DEFINITIONS[id]
		var status = {
			id: id,
			name: tutorial.name,
			description: tutorial.description,
			required_level: tutorial.required_level,
			completed: id in state.completed,
			in_progress: (state.current_tutorial == id),
			skipped: (id in state.skipped),
			total_steps: tutorial.steps.size()
		}
		result.append(status)
	
	return result

## Force complete tutorial (for testing)
static func force_complete(tutorial_id: String) -> bool:
	var state = _load_state()
	if tutorial_id in TUTORIAL_DEFINITIONS:
		if not (tutorial_id in state.completed):
			state.completed.append(tutorial_id)
			_save_state(state)
			return true
	return false

## Reset tutorial progress
static func reset_tutorial(tutorial_id: String) -> void:
	var state = _load_state()
	
	state.completed.erase(tutorial_id)
	state.skipped.erase(tutorial_id)
	
	if state.current_tutorial == tutorial_id:
		state.current_tutorial = ""
		state.current_step = 0
	
	_save_state(state)

## Reset all tutorials
static func reset_all_tutorials() -> void:
	var state = TutorialState.new()
	_save_state(state)

## Get next recommended tutorial
static func get_next_recommended() -> String:
	var save = SaveSystem.load_game()
	var state = _load_state()
	
	for id in TUTORIAL_DEFINITIONS:
		var tutorial = TUTORIAL_DEFINITIONS[id]
		
		if id in state.completed or id in state.skipped:
			continue
		
		if save.current_level >= tutorial.required_level:
			return id
	
	return ""

static func _load_state() -> TutorialState:
	var file = FileAccess.open("user://tutorial.dat", FileAccess.READ)
	if not file:
		return TutorialState.new()
	
	var json = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json)
	if data.error != OK:
		return TutorialState.new()
	
	var state = TutorialState.new()
	state.completed = data.get("completed", [])
	state.current_tutorial = data.get("current_tutorial", "")
	state.current_step = data.get("current_step", 0)
	state.step_progress = data.get("step_progress", {})
	state.shown_hints = data.get("shown_hints", [])
	state.skipped = data.get("skipped", [])
	return state

static func _save_state(state: TutorialState) -> void:
	var file = FileAccess.open("user://tutorial.dat", FileAccess.WRITE)
	if not file:
		push_error("Could not save tutorial state")
		return
	
	var dict = {
		"completed": state.completed,
		"current_tutorial": state.current_tutorial,
		"current_step": state.current_step,
		"step_progress": state.step_progress,
		"shown_hints": state.shown_hints,
		"skipped": state.skipped
	}
	
	var json = JSON.stringify(dict, "\t")
	file.store_string(json)
	file.close()

## Contextual hints (shown during gameplay)
static func show_hint(hint_id: String, message: String, condition: Callable = null) -> bool:
	var state = _load_state()
	
	if hint_id in state.shown_hints:
		return false
	
	if condition and not condition():
		return false
	
	state.shown_hints.append(hint_id)
	_save_state(state)
	
	# Show via notification system
	NotificationSystem.info("Hint", message, 5.0)
	return true

## Get tutorial progress
static func get_progress(tutorial_id: String) -> Dictionary:
	var state = _load_state()
	
	if tutorial_id not in TUTORIAL_DEFINITIONS:
		return {}
	
	var tutorial = TUTORIAL_DEFINITIONS[tutorial_id]
	var completed = tutorial_id in state.completed
	var in_progress = (state.current_tutorial == tutorial_id)
	
	var step = 0
	if in_progress:
		step = state.current_step + 1
	elif completed:
		step = TUTORIAL_DEFINITIONS[tutorial_id].steps.size()
	else:
		step = 0
	
	return {
		tutorial_id: tutorial_id,
		completed: completed,
		in_progress: in_progress,
		current_step: step,
		total_steps: tutorial.steps.size(),
		progress_percent: (step / float(TUTORIAL_DEFINITIONS[tutorial_id].steps.size())) * 100.0
	}