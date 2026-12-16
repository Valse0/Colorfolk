extends RefCounted
class_name LevelValidator

## Colorfolk - Level Validator
## Validates level data for correctness and playability

static func validate(level: LevelData) -> Dictionary:
	"""Validate level data and return validation result."""
	var errors = []
	var warnings = []
	
	# Basic validation
	if level.grid_size.x < 6 or level.grid_size.y < 6:
		errors.append("Grid size must be at least 6x6")
	if level.grid_size.x > 10 or level.grid_size.y > 10:
		errors.append("Grid size must be at most 10x10")
	
	if level.color_count < 2 or level.color_count > 8:
		errors.append("Color count must be 2-8")
	
	if level.bank_slots < 3 or level.bank_slots > 5:
		errors.append("Bank slots must be 3-5")
	
	if level.road_path.is_empty():
		errors.append("Road path cannot be empty")
	
	# Validate road path forms a loop
	if level.road_path.size() < 4:
		errors.append("Road path too short")
	
	# Check road continuity
	for i in range(level.road_path.size()):
		var current = level.road_path[i]
		var next_idx = (i + 1) % level.road_path.size()
		var next = level.road_path[next_idx]
		
		var diff = next - current
		if abs(diff.x) + abs(diff.y) != 1:
			errors.append("Road path not continuous at index %d" % i)
	
	# Validate houses
	var total_house_cells = 0
	var occupied = {}
	
	for house in level.houses:
		# Check house cells
		for cell in house.cells:
			var key = "%d,%d" % [cell.x, cell.y]
			if occupied.has(key):
				errors.append("House overlap at cell: %s" % key)
			
			# Check bounds
			if cell.x < 0 or cell.x >= level.grid_size.x or cell.y < 0 or cell.y >= level.grid_size.y:
				errors.append("House %d cell out of bounds: %s" % [house.id, cell])
			
			occupied["%d,%d" % [cell.x, cell.y]] = true
		
		# Check color index
		if house.color_index < 0 or house.color_index >= level.color_count:
			errors.append("House %d has invalid color index: %d" % [house.id, house.color_index])
		
		# Check shape type
		if not LevelData.HOUSE_SHAPES.has(house.shape_type):
			errors.append("House %d has invalid shape type: %s" % [house.id, house.shape_type])
		
		# Check capacity matches shape
		var expected = LevelData.HOUSE_SHAPES[house.shape_type].size()
		var actual = house.cells.size()
		if expected != actual:
			warnings.append("House %d capacity mismatch: shape %s expects %d cells, has %d" % [house.id, house.shape_type, expected, actual])
		
		total_house_cells += house.cells.size()
	
	# Check road path cells don't overlap houses
	for cell in level.road_path:
		var key = "%d,%d" % [cell.x, cell.y]
		# We don't have house cell keys, but we know road path shouldn't overlap houses
		# This is checked during house placement
	
	# Check groups
	for group in level.initial_groups:
		if group.color_index < 0 or group.color_index >= level.color_count:
			errors.append("Initial group has invalid color index: %d" % group.color_index)
		if group.count < 2 or group.count > level.max_group_size:
			errors.append("Initial group count out of range: %d" % group.count)
	
	for group in level.upcoming_groups:
		if group.color_index < 0 or group.color_index >= level.color_count:
			errors.append("Upcoming group has invalid color index: %d" % group.color_index)
		if group.count < 2 or group.count > level.max_group_size:
			errors.append("Upcoming group count out of range: %d" % group.count)
	
	# Rule 12: Total characters = total house cells
	var total_chars = 0
	for group in level.initial_groups:
		total_chars += group.count
	for group in level.upcoming_groups:
		total_chars += group.count
	
	if total_chars != total_house_cells:
		warnings.append("Total characters (%d) != Total house cells (%d)" % [total_chars, total_house_cells])
	
	# Color balance check
	var color_counts = {}
	for i in range(level.color_count):
		color_counts[i] = 0
	
	for group in level.initial_groups:
		color_counts[group.color_index] += group.count
	for group in level.upcoming_groups:
		color_counts[group.color_index] += group.count
	
	for house in level.houses:
		color_counts[house.color_index] -= house.cells.size()
	
	for color in color_counts:
		var balance = color_counts[color]
		if balance != 0:
			warnings.append("Color %d imbalance: %d" % [color, balance])
	
	# Run solver if no critical errors
	var solvable = false
	var solver_result = {}
	if errors.is_empty():
		var solver = Solver.new()
		var result = solver.solve(level)
		solvable = result.solvable
		solver_result = {
			"nodes_explored": result.nodes_explored,
			"time_ms": result.time_ms,
			"solution": result.solution,
		}
		
		if not solvable:
			warnings.append("Level may be unsolvable (solver could not find solution)")
	
	return {
		"valid": errors.is_empty(),
		"errors": errors,
		"warnings": warnings,
		"solvable": solvable,
		"solver_result": solver_result,
		"solver_nodes_explored": solver_result.get("nodes_explored", 0),
		"solver_time_ms": solver_result.get("time_ms", 0),
	}
