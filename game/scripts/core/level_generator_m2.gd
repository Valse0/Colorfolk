extends RefCounted
class_name LevelGeneratorM2

## Colorfolk - M2 Level Generator
## Generates levels with M2 mechanics: door houses, hand-holding, hooded groups, jokers

const HOUSE_SHAPES = {
	"kulube": [Vector2i(0, 0)],
	"ikiz_ev": [Vector2i(0, 0), Vector2i(1, 0)],
	"sira_ev": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
	"kose_ev": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)],
	"konak": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
}

const SHAPE_CAPACITIES = {
	"kulube": 1,
	"ikiz_ev": 2,
	"sira_ev": 3,
	"kose_ev": 3,
	"konak": 4,
}

const SHAPE_WEIGHTS = {
	"kulube": 20,
	"ikiz_ev": 25,
	"sira_ev": 20,
	"kose_ev": 15,
	"konak": 20,
}

## M2 feature weights (chance to include in level)
const M2_FEATURE_WEIGHTS = {
	"door_house": 0.3,      # 30% chance per level
	"hand_holding": 0.2,    # 20% chance per level
	"hooded_group": 0.25,   # 25% chance per level
	"joker_ek_bank": 0.15,
	"joker_cagir": 0.2,
	"joker_parti": 0.15,
	"joker_gozcu": 0.15,
}

func generate_level(level_index: int, grid_size: Vector2i, color_count: int, bank_slots: int, max_group_size: int) -> LevelData:
	var level = LevelData.new()
	level.level_index = level_index
	level.grid_size = grid_size
	level.color_count = color_count
	level.bank_slots = bank_slots
	level.max_group_size = max_group_size
	
	# Road loop
	level.road_path = _generate_road_loop(grid_size)
	
	# Houses with M2 features
	level.houses = _place_houses_with_m2(grid_size, color_count, level.road_path, level_index)
	
	# Character groups
	level.initial_groups, level.upcoming_groups = _generate_groups_with_m2(level.houses, color_count, max_group_size, bank_slots, level_index)
	
	# Difficulty target
	level.target_win_rate_first_try = _calculate_target_win_rate(level_index)
	
	# Validate
	if not level.validate():
		push_error("Generated level %d failed validation" % level_index)
	
	return level

func _generate_road_loop(grid_size: Vector2i) -> Array[Vector2i]:
	var path = []
	var w = grid_size.x
	var h = grid_size.y
	
	# Top edge (left to right)
	for x in range(1, w - 1):
		path.append(Vector2i(x, 0))
	# Right edge (top to bottom)
	for y in range(1, h - 1):
		path.append(Vector2i(w - 1, y))
	# Bottom edge (right to left)
	for x in range(w - 2, 0, -1):
		path.append(Vector2i(x, h - 1))
	# Left edge (bottom to top)
	for y in range(h - 2, 0, -1):
		path.append(Vector2i(0, y))
	
	return path

func _place_houses_with_m2(grid_size: Vector2i, color_count: int, road_path: Array[Vector2i], level_index: int) -> Array[Dictionary]:
	var houses = []
	var occupied = {}
	var house_id = 0
	
	# Mark road cells
	for cell in road_path:
		occupied["%d,%d" % [cell.x, cell.y]] = true
	
	# Mark inner road cells (one cell inward)
	var road_inner = []
	for cell in road_path:
		var idx = road_path.find(cell)
		var next_idx = (idx + 1) % road_path.size()
		var next_cell = road_path[next_idx]
		var dir = Vector2i(next_cell.x - cell.x, next_cell.y - cell.y)
		var inward = Vector2i(-dir.y, dir.x)
		var inner_cell = cell + inward
		if inner_cell.x >= 0 and inner_cell.x < grid_size.x and inner_cell.y >= 0 and inner_cell.y < grid_size.y:
			road_inner.append(inner_cell)
	
	for cell in road_inner:
		occupied["%d,%d" % [cell.x, cell.y]] = true
	
	# Determine M2 features for this level
	var use_door_house = randf() < 0.3 and level_index >= 11
	var use_hand_holding = randf() < 0.2 and level_index >= 5
	var use_hooded = randf() < 0.25 and level_index >= 4
	
	# Try to place houses
	var attempts = 0
	var max_attempts = 1000
	var rng = RandomNumberGenerator.new()
	rng.seed = (uint64(grid_size.x) << 32) | uint64(grid_size.y) | uint64(level_index)
	
	while attempts < max_attempts:
		attempts += 1
		
		# Find empty cells
		var empty_cells = []
		for x in range(grid_size.x):
			for y in range(grid_size.y):
				if not occupied.has("%d,%d" % [x, y]):
					empty_cells.append(Vector2i(x, y))
		
		if empty_cells.is_empty():
			break
		
		var start_cell = rng.choose_array(empty_cells)
		
		# Pick weighted shape
		var shape_name = _choose_weighted_shape(rng)
		var shape_cells = HOUSE_SHAPES[shape_name]
		var capacity = SHAPE_CAPACITIES[shape_name]
		
		# Try all rotations
		var rotations = [0, 1, 2, 3]
		rng.shuffle(rotations)
		
		var placed = false
		for rot in rotations:
			var rotated_cells = _rotate_shape(shape_cells, rot, start_cell)
			
			var valid = true
			for cell in rotated_cells:
				if cell.x < 0 or cell.x >= grid_size.x or cell.y < 0 or cell.y >= grid_size.y:
					valid = false
					break
				if occupied.has("%d,%d" % [cell.x, cell.y]):
					valid = false
					break
			
			if valid:
				# Place house
				var color_index = rng.randi_range(0, color_count - 1)
				var house = {
					id: house_id,
					cells: rotated_cells,
					color_index: color_index,
					shape_type: shape_name,
				}
				
				# Add M2 features
				if use_door_house and houses.is_empty():
					# Make first house a door house
					var door_dir = _get_door_direction(rotated_cells, road_path)
					if door_dir != Vector2i(0, 0):
						var door_cell = _find_door_cell(rotated_cells, door_dir)
						if door_cell != Vector2i(0, 0):
							house.door_direction = door_dir
							house.door_cell = door_cell
							use_door_house = false  # Only one door house per level
				
				if use_hooded and rng.randf() < 0.3:
					# Add hooded group marker
					house.has_hooded_group = true
					use_hooded = false
				
				if use_hand_holding and houses.size() >= 1 and rng.randf() < 0.2:
					# Mark for hand-holding potential
					house.hand_holding_ready = true
					use_hand_holding = false
				
				for cell in rotated_cells:
					occupied["%d,%d" % [cell.x, cell.y]] = true
				
				houses.append(house)
				house_id += 1
				placed = true
				break
		
		if not placed:
			# Mark this cell as blocked for house placement
			occupied["%d,%d" % [start_cell.x, start_cell.y]] = true
	
	# Ensure minimum houses
	if houses.size() < 3:
		return _fallback_house_placement(grid_size, color_count, road_path)
	
	return houses

func _rotate_shape(cells: Array[Vector2i], rotation: int, origin: Vector2i) -> Array[Vector2i]:
	var result = []
	for cell in cells:
		var rel = cell
		for _ in range(rotation):
			rel = Vector2i(-rel.y, rel.x)
		result.append(origin + rel)
	return result

func _choose_weighted_shape(rng: RandomNumberGenerator) -> String:
	var total = 0
	for weight in SHAPE_WEIGHTS.values():
		total += weight
	
	var pick = rng.randi_range(1, total)
	var cumulative = 0
	for shape, weight in SHAPE_WEIGHTS:
		cumulative += weight
		if pick <= cumulative:
			return shape
	return "kulube"

func _get_door_direction(house_cells: Array[Vector2i], road_path: Array[Vector2i]) -> Vector2i:
	# Find which side of house faces the road
	for cell in house_cells:
		for road_cell in road_path:
			var diff = road_cell - cell
			if abs(diff.x) + abs(diff.y) == 1:
				return Vector2i(-diff.x, -diff.y)  # From road to house
	return Vector2i(0, 0)

func _find_door_cell(house_cells: Array[Vector2i], door_dir: Vector2i) -> Vector2i:
	# Find cell on the side facing the door direction
	for cell in house_cells:
		var adjacent = cell + door_dir
		# Check if adjacent is not part of house
		var in_house = false
		for hc in house_cells:
			if hc == adjacent:
				in_house = true
				break
		if not in_house:
			return cell
	return house_cells[0]

func _generate_groups_with_m2(houses: Array, color_count: int, max_group_size: int, bank_slots: int, level_index: int) -> Array:
	var color_totals = {}
	for i in range(color_count):
		color_totals[i] = 0
	
	for house in houses:
		color_totals[house.color_index] += house.cells.size()
	
	# Add hooded groups
	var all_groups = []
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	
	for color_idx in range(color_count):
		var remaining = color_totals[color_idx]
		while remaining > 0:
			var group_size = min(rng.randi_range(2, max_group_size), remaining)
			var group = {
				color_index: color_idx,
				count: group_size,
			}
			
			# Add M2 features
			if level_index >= 4 and rng.randf() < 0.15:
				group.hooded = true
				group.true_color = color_idx
				group.color_index = 0  # Gray/hidden
			
			if level_index >= 5 and rng.randf() < 0.1:
				group.hand_holding = true
			
			all_groups.append(group)
			remaining -= group_size
	
	# Shuffle and split
	rng.shuffle(all_groups)
	
	var initial = all_groups.slice(0, min(3, all_groups.size()))
	var upcoming = all_groups.slice(min(3, all_groups.size()))
	
	return [initial, upcoming]

func _calculate_target_win_rate(level_index: int) -> float:
	if level_index < 3:
		return 0.9
	elif level_index < 10:
		return 0.6
	elif level_index < 20:
		return 0.4
	else:
		return 0.25

func _fallback_house_placement(grid_size: Vector2i, color_count: int, road_path: Array[Vector2i]) -> Array[Dictionary]:
	# Simple fallback
	var houses = []
	var occupied = {}
	
	for cell in road_path:
		occupied["%d,%d" % [cell.x, cell.y]] = true
	
	var inner_positions = [
		Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 3),
		Vector2i(4, 2), Vector2i(4, 3), Vector2i(2, 4), Vector2i(3, 4),
	]
	
	var shapes = ["kulube", "ikiz_ev", "sira_ev", "kose_ev", "konak"]
	var shape_idx = 0
	var house_id = 0
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	
	for pos in inner_positions:
		if shape_idx >= shapes.size():
			break
		
		var shape = shapes[shape_idx]
		var cells = HOUSE_SHAPES[shape]
		var world_cells = []
		var valid = true
		
		for cell in cells:
			var wc = pos + cell
			if wc.x >= grid_size.x or wc.y >= grid_size.y or occupied.has("%d,%d" % [wc.x, wc.y]):
				valid = false
				break
			world_cells.append(wc)
		
		if valid:
			for wc in world_cells:
				occupied["%d,%d" % [wc.x, wc.y]] = true
			
			houses.append({
				id: house_id,
				cells: world_cells,
				color_index: rng.randi_range(0, 3),
				shape_type: shape,
			})
			house_id += 1
			shape_idx += 1
	
	return houses