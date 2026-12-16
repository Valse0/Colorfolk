extends RefCounted

## Colorfolk - Puzzle Solver
## Determines if a level is solvable and finds optimal solution sequences.
## Pure logic, no visual dependencies.

class_name Solver

## Solver result container
class SolverResult:
	var solvable: bool = false
	var solution: Array[int] = []  # Sequence of actions: positive = road index (0-2), negative = bank index (-1 = bank slot 0, etc.)
	var nodes_explored: int = 0
	var time_ms: float = 0.0
	var max_depth: int = 0
	
	func to_string_() -> String:
		if not solvable:
			return "UNSOLVABLE (nodes: %d, time: %.2fms)" % [nodes_explored, time_ms]
		return "SOLVED in %d moves (nodes: %d, time: %.2fms)" % [solution.size(), nodes_explored, time_ms]

## Action encoding
## Road actions: 0, 1, 2 (road group index)
## Bank actions: -1, -2, -3, -4, -5 (bank slot index, 0-based -> -1 = slot 0)
const MAX_BANK_SLOTS = 5

## Solver configuration
@export_group("Solver Settings")
@export var max_nodes: int = 100000  # Hard limit on explored states
@export var max_depth: int = 200     # Max solution length
@export var time_limit_ms: float = 100.0  # Time budget
@export var use_heuristic: bool = true  # Use A* style heuristic

## Internal state
var level_data
var start_time: float = 0.0
var nodes_explored: int = 0
var visited: Dictionary = {}

## Public API

## Solve a level and return result
func solve(level) -> SolverResult:
	var result = SolverResult.new()
	level_data = level
	start_time = Time.get_ticks_msec()
	nodes_explored = 0
	visited.clear()
	
	if not level.validate():
		result.solvable = false
		result.time_ms = Time.get_ticks_msec() - start_time
		return result
	
	# Build initial state
	var initial_state = _build_initial_state(level)
	
	# Check if already solved (edge case)
	if _is_goal_state(initial_state):
		result.solvable = true
		result.time_ms = Time.get_ticks_msec() - start_time
		return result
	
	# Run search
	var solution_path: Array[int] = _search(initial_state)
	
	result.solvable = not solution_path.is_empty()
	if result.solvable:
		result.solution = solution_path
	result.nodes_explored = nodes_explored
	result.time_ms = Time.get_ticks_msec() - start_time
	result.max_depth = solution_path.size()
	
	return result

## Quick solvability check (no full solution path)
func is_solvable(level: Object) -> bool:
	var result = solve(level)
	return result.solvable

## Get difficulty metrics for a level
func analyze_difficulty(level: Object) -> Dictionary:
	var result = solve(level)
	var metrics = {
		"solvable": result.solvable,
		"optimal_moves": result.solution.size() if result.solvable else -1,
		"nodes_explored": result.nodes_explored,
		"solve_time_ms": result.time_ms,
		"branching_factor": 0.0,
		"bank_pressure": 0.0,
		"color_balance": 0.0,
	}
	
	if not result.solvable:
		return metrics
	
	# Calculate branching factor from search
	var total_branches = 0
	var decision_points = 0
	var state = _build_initial_state(level)
	for action in result.solution:
		var actions = _get_valid_actions(state)
		total_branches += actions.size()
		if actions.size() > 1:
			decision_points += 1
		state = _apply_action(state, action)
	
	metrics.branching_factor = total_branches / max(1, result.solution.size())
	metrics.decision_points = decision_points
	
	# Bank pressure: how often bank fills up during solution
	var bank_usage = 0
	var max_bank_used = 0
	state = _build_initial_state(level)
	for action in result.solution:
		if action < 0:
			bank_usage += 1
		state = _apply_action(state, action)
		max_bank_used = max(max_bank_used, state.bank_groups.size())
	
	metrics.bank_pressure = max_bank_used / level.bank_slots
	metrics.bank_usage_count = bank_usage
	
	# Color balance: variance in remaining characters per color
	var color_remaining = {}
	for house in level.houses:
		color_remaining[house.color_index] = color_remaining.get(house.color_index, 0) + house.cells.size()
	
	var total_per_color = []
	for i in range(level.color_count):
		total_per_color.append(color_remaining.get(i, 0))
	
	var mean = 0.0
	for v in total_per_color:
		mean += v
	mean /= max(1, total_per_color.size())
	
	var variance = 0.0
	for v in total_per_color:
		variance += pow(v - mean, 2)
	variance /= max(1, total_per_color.size())
	
	metrics.color_balance = variance / max(1.0, mean * mean)  # Coefficient of variation squared
	
	return metrics

## Private: State Representation

## Internal state structure for search
class SolverState:
	var road_groups: Array[Dictionary] = []  # [{color_index, count, id}, ...] max 3
	var bank_groups: Array[Dictionary] = []  # [{color_index, remaining, id}, ...] max bank_slots
	var upcoming_groups: Array[Dictionary] = []  # [{color_index, count}, ...]
	var houses: Array[Dictionary] = []  # [{id, filled_cells, completed, color_index, capacity}, ...]
	var next_group_id: int = 0
	var action_history: Array[int] = []  # For path reconstruction

func _build_initial_state(level) -> SolverState:
	var state = SolverState.new()
	
	# Road groups: first 3 from initial_groups
	var initial_count = min(3, level.initial_groups.size())
	for i in range(initial_count):
		var g = level.initial_groups[i].duplicate()
		g.id = i
		state.road_groups.append(g)
	
	# Remaining initial_groups go to upcoming
	for i in range(initial_count, level.initial_groups.size()):
		state.upcoming_groups.append(level.initial_groups[i].duplicate())
	
	# Add level.upcoming_groups
	for g in level.upcoming_groups:
		state.upcoming_groups.append(g.duplicate())
	
	# Houses
	for h in level.houses:
		var house = {
			"id": h.id,
			"color_index": h.color_index,
			"capacity": h.cells.size(),
			"filled_cells": 0,
			"completed": false,
			"cells": h.cells.duplicate()
		}
		state.houses.append(house)
	
	state.next_group_id = level.initial_groups.size() + level.upcoming_groups.size()
	
	return state

## Check if all houses are completed
func _is_goal_state(state: SolverState) -> bool:
	for house in state.houses:
		if not house.completed:
			return false
	return true

## Check loss condition: bank full, road empty, no bank group can place
func _is_dead_state(state: SolverState, level) -> bool:
	if state.road_groups.is_empty() and state.bank_groups.size() >= level.bank_slots:
		for group in state.bank_groups:
			if _can_group_place_any_in_state(group, state):
				return false
		return true
	return false

## State hashing for visited detection
func _hash_state(state: SolverState) -> String:
	# Create a compact hash of the essential state
	var parts = []
	
	# Road groups (order matters)
	for g in state.road_groups:
		parts.append("R%d_%d" % [g.color_index, g.count])
	
	# Bank groups (order doesn't matter for equivalence, sort by color then count)
	var bank_sorted = state.bank_groups.duplicate()
	bank_sorted.sort_custom(_bank_group_sort)
	for g in bank_sorted:
		parts.append("B%d_%d" % [g.color_index, g.remaining])
	
	# Upcoming groups (order matters - queue)
	for g in state.upcoming_groups:
		parts.append("U%d_%d" % [g.color_index, g.count])
	
	# House states (only filled_cells and completed matter, id order is fixed)
	for h in state.houses:
		parts.append("H%d_%d" % [h.filled_cells, int(h.completed)])
	
	return ",".join(parts)

func _bank_group_sort(a: Dictionary, b: Dictionary) -> int:
	if a.color_index != b.color_index:
		return a.color_index - b.color_index
	return a.remaining - b.remaining

## Check if state was visited
func _is_visited(state: SolverState) -> bool:
	var hash = _hash_state(state)
	return visited.has(hash)

func _mark_visited(state: SolverState) -> void:
	var hash = _hash_state(state)
	visited[hash] = true

## Get all valid actions from current state
## Returns array of action codes: 0,1,2 for road; -1,-2,... for bank
func _get_valid_actions(state: SolverState) -> Array[int]:
	var actions: Array[int] = []
	
	# Road actions (can send any road group, but front-first is optimal)
	# Kural 38: Yoldaki gruplar için mantık sırası yol sırasıdır: öndeki grup önce bakar.
	# For solver, we consider all valid road indices but prioritize front.
	for i in range(state.road_groups.size()):
		actions.append(i)
	
	# Bank actions
	for i in range(state.bank_groups.size()):
		actions.append(-(i + 1))
	
	return actions

## Apply action to state, return new state (immutable)
func _apply_action(state: SolverState, action: int) -> SolverState:
	var new_state = _duplicate_state(state)
	new_state.action_history = state.action_history.duplicate()
	new_state.action_history.append(action)
	
	if action >= 0:
		# Road group action
		_apply_road_action(new_state, action)
	else:
		# Bank group action
		_apply_bank_action(new_state, -action - 1)
	
	return new_state

## Process a road group's full lap
func _apply_road_action(state: SolverState, road_index: int) -> void:
	if road_index < 0 or road_index >= state.road_groups.size():
		return
	
	var group = state.road_groups[road_index]
	state.road_groups.remove_at(road_index)
	
	# Process group lap
	var result = _process_group_lap(group, state)
	
	# If remaining, try to put in bank
	if result.remaining > 0:
		if state.bank_groups.size() < level_data.bank_slots:
			var bank_group = group.duplicate()
			bank_group.remaining = result.remaining
			state.bank_groups.append(bank_group)
	
	# Fill road gap from upcoming
	_fill_road_gap(state)

## Process a bank group (send to road, do lap, return to bank if needed)
func _apply_bank_action(state: SolverState, bank_index: int) -> void:
	if bank_index < 0 or bank_index >= state.bank_groups.size():
		return
	
	var group = state.bank_groups[bank_index]
	state.bank_groups.remove_at(bank_index)
	
	# Add to road (at the end)
	group.position_on_road = 0.0
	state.road_groups.append(group)
	
	# Process lap
	var result = _process_group_lap(group, state)
	
	# If remaining, put back in bank
	if result.remaining > 0:
		if state.bank_groups.size() < level_data.bank_slots:
			var bank_group = group.duplicate()
			bank_group.remaining = result.remaining
			state.bank_groups.append(bank_group)

## Process one full lap of a group on the road
func _process_group_lap(group: Dictionary, state: SolverState) -> Dictionary:
	var color_index = group.color_index
	var count = group.count
	if group.has("remaining") and group.remaining > 0:
		count = group.remaining
	var remaining = count
	var placed_in_houses = []
	
	# Iterate through all road positions (viewing points)
	for road_pos in level_data.road_path:
		if remaining <= 0:
			break
		
		# Get visible houses from this road position
		var visible_houses = _get_visible_houses_from_road(road_pos, state)
		
		for house in visible_houses:
			if remaining <= 0:
				break
			
			# Rule 6: First unfilled house matching color gets 1 person
			if house.color_index == color_index and not house.completed:
				var space_left = house.capacity - house.filled_cells
				var entering = min(1, remaining, space_left)
				
				house.filled_cells += entering
				remaining -= entering
				placed_in_houses.append({"house_id": house.id, "count": entering})
				
				# Check if house completed
				if house.filled_cells >= house.capacity:
					house.completed = true
				
				# Rule 6: Stop at first matching house
				break
	
	return {
		"remaining": remaining,
		"placed": placed_in_houses,
		"group_id": group.id
	}

## Get visible houses from a road position (uses level_data for geometry)
func _get_visible_houses_from_road(road_pos: Vector2i, state: SolverState) -> Array[Dictionary]:
	var visible: Array[Dictionary] = []
	var line = _get_line_for_road_pos(road_pos)
	
	for cell in line:
		if cell == road_pos:
			continue
		
		# Find house at this cell
		for house in state.houses:
			for house_cell in house.cells:
				if house_cell == cell:
					visible.append(house)
					break
			if visible and visible[-1] == house:
				break
	
	# Deduplicate by house id
	var unique: Array[Dictionary] = []
	var seen = []
	for h in visible:
		if h.id not in seen:
			unique.append(h)
			seen.append(h.id)
	
	return unique

## Calculate line of sight from road position (same as Simulation)
func _get_line_for_road_pos(road_pos: Vector2i) -> Array[Vector2i]:
	var line: Array[Vector2i] = []
	var x = road_pos.x
	var y = road_pos.y
	var w = level_data.grid_size.x
	var h = level_data.grid_size.y
	
	if y == 0:  # Top edge, look down
		for d in range(h):
			line.append(Vector2i(x, d))
	elif x == w - 1:  # Right edge, look left
		for d in range(w):
			line.append(Vector2i(w - 1 - d, y))
	elif y == h - 1:  # Bottom edge, look up
		for d in range(h):
			line.append(Vector2i(x, h - 1 - d))
	elif x == 0:  # Left edge, look right
		for d in range(w):
			line.append(Vector2i(d, y))
	
	return line

## Fill road gaps from upcoming groups
func _fill_road_gap(state: SolverState) -> void:
	while state.road_groups.size() < 3 and state.upcoming_groups.size() > 0:
		var group = state.upcoming_groups.pop_front()
		group.id = state.next_group_id
		state.next_group_id += 1
		state.road_groups.append(group)

## Check if a group can place at least one person in current state
func _can_group_place_any_in_state(group: Dictionary, state: SolverState) -> bool:
	var color_index = group.color_index
	var count = group.count
	if group.has("remaining") and group.remaining > 0:
		count = group.remaining
	
	if count <= 0:
		return false
	
	for house in state.houses:
		if house.color_index == color_index and not house.completed:
			var space_left = house.capacity - house.filled_cells
			if space_left > 0:
				return true
	
	return false

## Deep duplicate state
func _duplicate_state(state: SolverState) -> SolverState:
	var new_state = SolverState.new()
	new_state.road_groups = []
	for g in state.road_groups:
		new_state.road_groups.append(g.duplicate(true))
	new_state.bank_groups = []
	for g in state.bank_groups:
		new_state.bank_groups.append(g.duplicate(true))
	new_state.upcoming_groups = []
	for g in state.upcoming_groups:
		new_state.upcoming_groups.append(g.duplicate(true))
	new_state.houses = []
	for h in state.houses:
		var nh = h.duplicate(true)
		# cells array needs explicit duplicate
		nh.cells = h.cells.duplicate()
		new_state.houses.append(nh)
	new_state.next_group_id = state.next_group_id
	return new_state

## Search Algorithms

## Main search entry point - uses BFS for optimal solution
func _search(initial_state) -> Array[int]:
	# Use BFS with heuristic ordering for optimal (shortest) solution
	# Queue elements: [state, priority]
	var queue = []
	queue.append([initial_state, 0])
	
	var best_solution = null
	var best_depth = max_depth
	
	while queue.size() > 0:
		# Time check
		if Time.get_ticks_msec() - start_time > time_limit_ms:
			break
		
		# Node limit check
		if nodes_explored >= max_nodes:
			break
		
		nodes_explored += 1
		
		# Pop front (BFS)
		var current = queue.pop_front()
		var state = current[0]
		var priority = current[1]
		
		# Depth limit
		if state.action_history.size() >= max_depth:
			continue
		
		# Goal check
		if _is_goal_state(state):
			return state.action_history
		
		# Dead state check
		if _is_dead_state(state, level_data):
			continue
		
		# Visited check
		if _is_visited(state):
			continue
		_mark_visited(state)
		
		# Get valid actions
		var actions = _get_valid_actions(state)
		
		# Heuristic ordering: prioritize promising actions
		if use_heuristic:
			actions = _order_actions_heuristic(state, actions)
		
		# Expand
		for action in actions:
			var new_state = _apply_action(state, action)
			
			# Calculate priority for queue ordering
			var new_priority = _calculate_priority(new_state, action)
			
			# Insert based on priority (best-first within same depth)
			var inserted = false
			for i in range(queue.size()):
				if new_priority < queue[i][1]:
					queue.insert(i, [new_state, new_priority])
					inserted = true
					break
			if not inserted:
				queue.append([new_state, new_priority])
	
	var empty_solution: Array[int] = []
	return empty_solution

## Heuristic action ordering
func _order_actions_heuristic(state: SolverState, actions: Array[int]) -> Array[int]:
	var scored = []
	
	for action in actions:
		var score = 0.0
		
		# Simulate action to evaluate
		var test_state = _apply_action(state, action)
		
		# Prefer actions that complete houses
		var houses_completed = 0
		for h in test_state.houses:
			if h.completed and (state.houses[h.id].filled_cells < state.houses[h.id].capacity):
				houses_completed += 1
		score -= houses_completed * 100.0
		
		# Prefer actions that place more people
		var total_placed = 0
		for h in test_state.houses:
			total_placed += h.filled_cells
		for h in state.houses:
			total_placed -= h.filled_cells
		score -= total_placed * 10.0
		
		# Prefer road actions over bank actions (bank is last resort)
		if action < 0:
			score += 50.0
		
		# Prefer front road group (rule 38)
		if action == 0:
			score -= 5.0
		
		# Penalize bank usage when not full
		if action < 0 and state.bank_groups.size() < level_data.bank_slots - 1:
			score += 20.0
		
		scored.append({"action": action, "score": score})
	
	# Sort by score (lower is better)
	scored.sort_custom(func(a, b): return a.score - b.score)
	
	var ordered: Array[int] = []
	for s in scored:
		ordered.append(s.action)
	
	return ordered

## Priority for queue ordering (A* style: depth + heuristic)
func _calculate_priority(state: SolverState, last_action: int) -> float:
	var depth = state.action_history.size()
	var heuristic = 0.0
	
	# Heuristic: remaining unfilled house cells
	var remaining_cells = 0
	for h in state.houses:
		if not h.completed:
			remaining_cells += h.capacity - h.filled_cells
	
	# Each action can place at most road_path.size() people (one per viewing point)
	# But realistically much less. Estimate remaining actions needed.
	var max_per_lap = level_data.road_path.size()
	heuristic = remaining_cells / max(1, max_per_lap * 0.3)  # Rough estimate
	
	return depth + heuristic

## Utility: Convert solution to human-readable format
func solution_to_string(solution: Array[int], level) -> String:
	if solution.is_empty():
		return "(empty - already solved)"
	
	var lines = []
	var state = _build_initial_state(level)
	var step = 1
	
	for action in solution:
		var desc = ""
		if action >= 0:
			if action < state.road_groups.size():
				var g = state.road_groups[action]
				desc = "Send road[%d]: color=%d, count=%d" % [action, g.color_index, g.count]
			else:
				desc = "Send road[%d]: INVALID" % action
		else:
			var bank_idx = -action - 1
			if bank_idx < state.bank_groups.size():
				var g = state.bank_groups[bank_idx]
				desc = "Send bank[%d]: color=%d, remaining=%d" % [bank_idx, g.color_index, g.remaining]
			else:
				desc = "Send bank[%d]: INVALID" % bank_idx
		
		lines.append("Step %d: %s" % [step, desc])
		state = _apply_action(state, action)
		step += 1
	
	return "\n".join(lines)

## Debug: Print state
func _print_state(state: SolverState) -> void:
	print("  Road: %d groups" % state.road_groups.size())
	for i in range(state.road_groups.size()):
		var g = state.road_groups[i]
		print("    [%d] color=%d, count=%d" % [i, g.color_index, g.count])
	print("  Bank: %d groups" % state.bank_groups.size())
	for i in range(state.bank_groups.size()):
		var g = state.bank_groups[i]
		print("    [%d] color=%d, rem=%d" % [i, g.color_index, g.remaining])
	print("  Upcoming: %d groups" % state.upcoming_groups.size())
	for i in range(state.upcoming_groups.size()):
		var g = state.upcoming_groups[i]
		print("    [%d] color=%d, count=%d" % [i, g.color_index, g.count])
	print("  Houses:")
	for h in state.houses:
		var status = "DONE" if h.completed else "%d/%d" % [h.filled_cells, h.capacity]
		print("    H%d: color=%d, %s" % [h.id, h.color_index, status])