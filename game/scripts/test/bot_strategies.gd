extends RefCounted
class_name BotStrategy

## Colorfolk - Bot Strategy Base Class
## Abstract base class for bot strategies

func play(level: LevelData, solver: Solver) -> Dictionary:
	"""Play a level and return result dictionary"""
	push_error("play() must be implemented by subclass")
	return {}

func _get_valid_moves(sim: Simulation) -> Array[Dictionary]:
	"""Get all valid moves from current simulation state"""
	var moves = []
	
	# Road groups (front 3)
	var road_groups = sim.get_road_groups()
	for i in range(road_groups.size()):
		var group = road_groups[i]
		if _can_group_place(sim, group):
			moves.append({
				type: "road",
				index: i,
				group: group,
				priority: _calculate_priority(sim, group, "road")
			})
	
	# Bank groups
	var bank_groups = sim.get_bank_groups()
	for i in range(bank_groups.size()):
		var group = bank_groups[i]
		if _can_group_place(sim, group):
			moves.append({
				type: "bank",
				index: i,
				group: group,
				priority: _calculate_priority(sim, group, "bank")
			})
	
	# Upcoming groups (can't play directly, but can be called with jokers)
	return moves

func _can_group_place(sim: Simulation, group: Dictionary) -> bool:
	var color_index = group.color_index
	var count = group.remaining > 0 ? group.remaining : group.count
	
	var houses = sim.get_houses()
	for house in houses:
		if house.color_index == color_index and not house.completed:
			var space_left = house.cells.size() - house.filled_cells
			if space_left > 0:
				return true
	return false

func _calculate_priority(sim: Simulation, group: Dictionary, source: String) -> int:
	var priority = 0
	
	# Higher priority for groups that can complete houses
	var houses = sim.get_houses()
	for house in houses:
		if house.color_index == group.color_index and not house.completed:
			var space_left = house.cells.size() - house.filled_cells
			if space_left > 0:
				var count = group.remaining > 0 ? group.remaining : group.count
				var can_complete = count >= space_left
				if can_complete:
					priority += 100
				else:
					priority += space_left * 10
	
	# Prefer road over bank
	if source == "road":
		priority += 5
	
	return priority

## RandomBot - chooses random valid move
class RandomBot extends BotStrategy:
	func play(level: LevelData, solver: Solver) -> Dictionary:
		var sim = Simulation.new()
		sim.initialize(level)
		
		var moves = 0
		var max_moves = 100
		
		while not sim.level_completed and not sim.level_failed and moves < max_moves:
			var moves_list = _get_valid_moves(sim)
			if moves_list.is_empty():
				break
			
			var move = moves_list[randi() % moves_list.size()]
			_execute_move(sim, move)
			moves += 1
		
		var result = {
			won: sim.level_completed,
			moves: moves,
			level: level.level_index
		}
		
		if sim.level_failed:
			result.failed = true
		
		return result

func _execute_move(sim: Simulation, move: Dictionary) -> void:
	match move.type:
		"road":
			sim.send_group(move.index)
		"bank":
			sim.send_bank_group(move.index)

## GreedyBot - always picks highest priority move
class GreedyBot extends BotStrategy:
	func play(level: LevelData, solver: Solver) -> Dictionary:
		var sim = Simulation.new()
		sim.initialize(level)
		
		var moves = 0
		var max_moves = 100
		
		while not sim.level_completed and not sim.level_failed and moves < max_moves:
			var moves_list = _get_valid_moves(sim)
			if moves_list.is_empty():
				break
			
			# Sort by priority (descending)
			moves_list.sort_custom(self, "_compare_priority")
			var move = moves_list[0]
			_execute_move(sim, move)
			moves += 1
		
		var result = {
			won: sim.level_completed,
			moves: moves,
			level: level.level_index
		}
		
		if sim.level_failed:
			result.failed = true
		
		return result

func _compare_priority(a: Dictionary, b: Dictionary) -> int:
	return b.priority - a.priority  # Descending (higher priority first)

## SolverBot - uses the solver to find optimal moves
class SolverBot extends BotStrategy:
	func play(level: LevelData, solver: Solver) -> Dictionary:
		var sim = Simulation.new()
		sim.initialize(level)
		
		var moves = 0
		var max_moves = 100
		
		# Get optimal solution from solver
		var result = solver.solve(level, 5000)
		
		if not result.success:
			# Fall back to greedy
			return GreedyBot.new().play(level, solver)
		
		# Execute solution
		for action in result.solution:
			if action.type == "road":
				sim.send_group(action.index)
			elif action.type == "bank":
				sim.send_bank_group(action.index)
			moves += 1
			
			if sim.level_completed or sim.level_failed:
				break
		
		var result_dict = {
			won: sim.level_completed,
			moves: moves,
			level: level.level_index,
			optimal: result.success
		}
		
		if sim.level_failed:
			result_dict.failed = true
		
		return result_dict

## HeuristicBot - uses heuristics with some randomness
class HeuristicBot extends BotStrategy:
	func play(level: LevelData, solver: Solver) -> Dictionary:
		var sim = Simulation.new()
		sim.initialize(level)
		
		var moves = 0
		var max_moves = 100
		
		while not sim.level_completed and not sim.level_failed and moves < max_moves:
			var moves_list = _get_valid_moves(sim)
			if moves_list.is_empty():
				break
			
			# 70% greedy, 30% random
			if randf() < 0.7:
				moves_list.sort_custom(self, "_compare_priority")
				var move = moves_list[0]
				_execute_move(sim, move)
			else:
				var move = moves_list[randi() % moves_list.size()]
				_execute_move(sim, move)
			moves += 1
		
		var result = {
			won: sim.level_completed,
			moves: moves,
			level: level.level_index
		}
		
		if sim.level_failed:
			result.failed = true
		
		return result