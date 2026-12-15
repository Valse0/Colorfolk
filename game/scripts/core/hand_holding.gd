extends Node
class_name HandHolding

## Colorfolk - Hand Holding Groups (M2)
## Implements "El ele gruplar" - two adjacent queues release front groups together

## Group pair data
class HandHoldingPair:
	var left_group: Dictionary
	var right_group: Dictionary
	var combined_color: int = -1  # -1 if different colors
	var combined_count: int = 0
	var requires_two_bank_slots: bool = true
	
	func _init(left: Dictionary, right: Dictionary):
		left_group = left
		right_group = right
		combined_count = left.count + right.count
		if left.color_index == right.color_index:
			combined_color = left.color_index

## Check if two front groups can form a hand-holding pair
static func can_form_pair(left_queue_groups: Array, right_queue_groups: Array) -> bool:
	if left_queue_groups.is_empty() or right_queue_groups.is_empty():
		return false
	
	var left = left_queue_groups[0]
	var right = right_queue_groups[0]
	
	# Must be same size to hold hands
	if left.count != right.count:
		return false
	
	# Must be same color
	if left.color_index != right.color_index:
		return false
	
	return true

## Create a hand-holding pair from two front groups
static func create_pair(left_queue: Array, right_queue: Array) -> HandHoldingPair:
	var left = left_queue[0]
	var right = right_queue[0]
	return HandHoldingPair.new(left.duplicate(), right.duplicate())

## Process hand-holding group lap (enters houses together)
static func process_hand_holding_lap(level: LevelData, pair: HandHoldingPair, houses: Array) -> Dictionary:
	var color = pair.combined_color
	var total_count = pair.combined_count
	var remaining = total_count
	var placed = []
	
	# Hand-holding groups move together and enter houses together
	# They act as a single unit with combined count
	for road_pos in level.road_path:
		if remaining <= 0:
			break
		
		var visible = Simulation._get_visible_houses_from_road_static(level, houses, road_pos)
		
		for house in visible:
			if remaining <= 0:
				break
			
			if house.color_index == color and not house.completed:
				var space_left = house.cells.size() - house.filled_cells
				var entering = min(remaining, space_left)
				
				# Hand-holding groups enter in pairs
				# They can only enter if both can enter (or neither)
				var entering_per_group = entering // 2
				if entering_per_group * 2 != entering:
					# Can't split odd number - skip this house
					continue
				
				house.filled_cells += entering
				remaining -= entering
				placed.append({"house_id": house.id, "count": entering})
				
				if house.filled_cells >= house.cells.size():
					house.completed = true
				
				break
	
	return {
		remaining: remaining,
		placed: placed,
		pair: pair
	}

## Check if hand-holding pair can enter a house
static func can_pair_enter_house(pair: HandHoldingPair, house: Dictionary) -> bool:
	if house.completed:
		return false
	if house.color_index != pair.combined_color:
		return false
	if house.filled_cells >= house.cells.size():
		return false
	
	# Must have space for at least 2 (one per group)
	var space_left = house.cells.size() - house.filled_cells
	return space_left >= 2

## Simulate hand-holding group entering house
static func simulate_pair_enter(house: Dictionary, pair: HandHoldingPair) -> int:
	var space_left = house.cells.size() - house.filled_cells
	var entering = min(pair.combined_count, space_left)
	
	# Must enter in pairs
	var entering_per_group = entering // 2
	if entering_per_group * 2 != entering:
		entering = entering_per_group * 2
	
	return entering