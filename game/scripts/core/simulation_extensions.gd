extends Node
class_name SimulationExtensions

## Colorfolk - Simulation Extensions for M2 Mechanics
## Integrates Hand-holding, Hooded groups, Door houses, and Jokers into simulation

## Extended simulation state for M2
class ExtendedSimulationState:
	var road_groups: Array = []
	var bank_groups: Array = []
	var upcoming_groups: Array = []
	var houses: Array = []
	var left_queue: Array = []    # For hand-holding (left road)
	var right_queue: Array = []   # For hand-holding (right road)
	var hooded_groups: Array = [] # Hooded groups waiting
	var joker_inventory: Jokers.JokerInventory = null
	var active_jokers: Array = [] # Active jokers this level

## Extended simulation with M2 mechanics
class ExtendedSimulation:
	var level_data: LevelData
	var state: ExtendedSimulationState
	var solver: Solver
	
	func _init(level: LevelData):
		level_data = level
		solver = Solver.new()
		state = ExtendedSimulationState.new()
		state.joker_inventory = Jokers.JokerInventory.new()
		initialize(level)
	
	func initialize(level: LevelData) -> void:
		level_data = level
		state.road_groups.clear()
		state.bank_groups.clear()
		state.upcoming_groups.clear()
		state.houses.clear()
		state.left_queue.clear()
		state.right_queue.clear()
		state.hooded_groups.clear()
		state.active_jokers.clear()
		
		# Initialize houses
		for house_data in level.houses:
			var house = house_data.duplicate(true)
			house.filled_cells = 0
			house.completed = false
			state.houses.append(house)
		
		# Split initial groups into left/right queues for hand-holding
		# First half -> left, second half -> right
		var initial_count = min(3, level.initial_groups.size())
		var mid = initial_count // 2
		
		for i in range(initial_count):
			var group = level.initial_groups[i].duplicate()
			group.id = i
			group.position_on_road = 0.0
			
			if i < mid:
				state.left_queue.append(group)
			else:
				state.right_queue.append(group)
		
		# Remaining initial groups -> upcoming
		for i in range(initial_count, level.initial_groups.size()):
			state.upcoming_groups.append(level.initial_groups[i].duplicate())
		
		# Add level upcoming groups
		for g in level.upcoming_groups:
			state.upcoming_groups.append(g.duplicate())
		
		# Extract hooded groups from queues
		_extract_hooded_groups()
	
	func _extract_hooded_groups() -> void:
		var queues = [state.left_queue, state.right_queue, state.road_groups, state.bank_groups, state.upcoming_groups]
		
		for queue in queues:
			for i in range(queue.size() - 1, -1, -1):
				var group = queue[i]
				if Jokers.JokerEffects._is_hooded(group):
					state.hooded_groups.append(queue.remove_at(i))
	
	func send_group(queue_type: int, index: int) -> bool:
		# queue_type: 0=left, 1=right, 2=road, 3=bank
		var queue = _get_queue(queue_type)
		if index < 0 or index >= queue.size():
			return false
		
		var group = queue[index]
		queue.remove_at(index)
		
		# Reveal hooded group if at front
		if HoodedGroup.is_hooded(group) and not group.revealed:
			HoodedGroup.reveal_color(group)
		
		# Process group lap
		var result = _process_group_lap(group)
		
		# Handle hand-holding pairs
		if queue_type == 0 or queue_type == 1:  # left or right queue
			_check_and_process_hand_holding()
		
		if result.remaining > 0:
			if state.bank_groups.size() < level_data.bank_slots:
				var bank_group = group.duplicate()
				bank_group.remaining = result.remaining
				state.bank_groups.append(bank_group)
		
		_refill_queues()
		_check_win_loss()
		return true
	
	func _get_queue(type: int) -> Array:
		match type:
			0: return state.left_queue
			1: return state.right_queue
			2: return state.road_groups
			3: return state.bank_groups
			_: return []
	
	func _check_and_process_hand_holding() -> void:
		# Check if front groups of left and right can form hand-holding pair
		if HandHolding.can_form_pair(state.left_queue, state.right_queue):
			var pair = HandHolding.create_pair(state.left_queue, state.right_queue)
			state.left_queue.remove_at(0)
			state.right_queue.remove_at(0)
			
			# Process hand-holding pair lap
			var result = HandHolding.process_hand_holding_lap(level_data, pair, state.houses)
			
			if result.remaining > 0:
				if state.bank_groups.size() < level_data.bank_slots:
					var bank_group = pair.left_group.duplicate()
					bank_group.remaining = result.remaining
					state.bank_groups.append(bank_group)
	
	func _refill_queues() -> void:
		# Refill left queue
		while state.left_queue.size() < 2 and state.upcoming_groups.size() > 0:
			var group = state.upcoming_groups.pop_front()
			state.left_queue.append(group)
		
		# Refill right queue
		while state.right_queue.size() < 2 and state.upcoming_groups.size() > 0:
			var group = state.upcoming_groups.pop_front()
			state.right_queue.append(group)
		
		# Refill road
		while state.road_groups.size() < 3 and state.upcoming_groups.size() > 0:
			var group = state.upcoming_groups.pop_front()
			state.road_groups.append(group)
	
	func _check_win_loss() -> void:
		# Win: all houses completed
		var all_completed = true
		for house in state.houses:
			if not house.completed:
				all_completed = false
				break
		
		if all_completed:
			print("LEVEL COMPLETED!")
			return
		
		# Loss: bank full, queues empty, no moves possible
		if state.bank_groups.size() >= level_data.bank_slots:
			var can_move = false
			
			# Check road groups
			for group in state.road_groups:
				if _can_group_place_any(group):
					can_move = true
					break
			
			# Check bank groups
			if not can_move:
				for group in state.bank_groups:
					if _can_group_place_any(group):
						can_move = true
						break
			
			# Check left/right queues
			if not can_move:
				for group in state.left_queue:
					if _can_group_place_any(group):
						can_move = true
						break
			
			if not can_move:
				for group in state.right_queue:
					if _can_group_place_any(group):
						can_move = true
						break
			
			if not can_move and state.left_queue.is_empty() and state.right_queue.is_empty() and state.road_groups.is_empty():
				print("LEVEL FAILED!")
	
	func _can_group_place_any(group: Dictionary) -> bool:
		var color_index = group.color_index
		var count = group.remaining > 0 ? group.remaining : group.count
		
		for house in state.houses:
			if house.color_index == color_index and not house.completed:
				var space_left = house.cells.size() - house.filled_cells
				if space_left > 0:
					return true
		return false
	
	func use_joker(joker_type: int, params: Dictionary = {}) -> bool:
		if not state.joker_inventory.can_use(joker_type):
			return false
		
		var success = false
		match joker_type:
			Jokers.JokerType.EK_BANK:
				level_data.bank_slots += 1
				print("Ek Bank joker used! Bank slots: %d" % level_data.bank_slots)
				success = true
			
			Jokers.JokerType.CAGIR:
				var idx = params.get("queue_index", 0)
				if 0 <= idx < state.upcoming_groups.size():
					var group = state.upcoming_groups.remove_at(idx)
					state.road_groups.append(group)
					success = true
			
			Jokers.JokerType.PARTI:
				var idx = params.get("bank_index", 0)
				if 0 <= idx < state.bank_groups.size():
					var group = state.bank_groups.remove_at(idx)
					# Process with PARTI logic (inside out)
					var result = _process_parti_lap(group)
					if result.remaining > 0:
						if state.bank_groups.size() < level_data.bank_slots:
							var bg = group.duplicate()
							bg.remaining = result.remaining
							state.bank_groups.append(bg)
					success = true
			
			Jokers.JokerType.GOZCU:
				var idx = params.get("road_index", 0)
				var preview = _preview_group_placement(idx)
				# Return preview data for UI
				success = true
				# In real implementation, would return preview to UI
		
		if success:
			state.joker_inventory.use_joker(joker_type, level_data.level_index)
		
		return success
	
	func get_preview(joker_type: int, params: Dictionary) -> Dictionary:
		match joker_type:
			Jokers.JokerType.GOZCU:
				var idx = params.get("road_index", 0)
				return _preview_group_placement(idx)
			_: return {}
	
	func _preview_group_placement(road_index: int) -> Dictionary:
		var road_groups = _get_all_road_groups()
		if road_index < 0 or road_index >= road_groups.size():
			return {"valid": false}
		
		var group = road_groups[road_index]
		var temp_houses = state.houses.duplicate(true)
		var remaining = group.count
		var placements = []
		
		for road_pos in level_data.road_path:
			if remaining <= 0:
				break
			
			var visible = Simulation._get_visible_houses_from_road_static(level_data, temp_houses, road_pos)
			
			for house in visible:
				if remaining <= 0:
					break
				if house.color_index == group.color_index and not house.completed:
					var space_left = house.cells.size() - house.filled_cells
					var entering = min(1, remaining, space_left)
					
					placements.append({
						"house_id": house.id,
						"house_pos": house.cells[0],
						"entering": entering
					})
					
					remaining -= entering
					break
		
		return {
			"valid": true,
			"group": group,
			"placements": placements,
			"remaining": remaining
		}