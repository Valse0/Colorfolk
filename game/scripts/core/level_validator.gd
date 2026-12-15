extends RefCounted
class_name LevelValidator

## Colorfolk - Level Validator
## Validates level data and checks solvability using the solver.

static func validate(level) -> Dictionary:
	"""Validate level data and return validation result."""
	var errors = []
	var warnings = []
	
	# Load HOUSE_SHAPES from LevelData (avoid circular dependency)
	var LevelDataClass = load("res://scripts/core/level_data.gd")
	var HOUSE_SHAPES = LevelDataClass.HOUSE_SHAPES
	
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
	
	# Validate houses
	var total_house_cells = 0
	var occupied = {}
	
	for house in level.houses:
		# Check house cells
		for cell in house.cells:
			var key = "%d,%d" % [cell.x, cell.y]
			if occupied.has(key):
				errors.append("House overlap at cell: %s" % key)
			occupied[key] = true
			
			# Check bounds
			if cell.x < 0 or cell.x >= level.grid_size.x or cell.y < 0 or cell.y >= level.grid_size.y:
				errors.append("House %d cell out of bounds: %s" % [house.id, cell])
		
		# Check color index
		if house.color_index < 0 or house.color_index >= level.color_count:
			errors.append("House %d has invalid color index: %d" % [house.id, house.color_index])
		
		# Check shape type
		if not HOUSE_SHAPES.has(house.shape_type):
			errors.append("House %d has invalid shape type: %s" % [house.id, house.shape_type])
		
		# Check capacity matches shape
		var expected = HOUSE_SHAPES[house.shape_type].size()
		var actual = house.cells.size()
		if expected != actual:
			warnings.append("House %d capacity mismatch: shape %s expects %d cells, has %d" % [house.id, house.shape_type, expected, actual])
		
		total_house_cells += house.cells.size()
	
	# Check road path cells don't overlap houses
	for cell in level.road_path:
		var key = "%d,%d" % [cell.x, cell.y]
		if occupied.has(key):
			errors.append("Road path overlaps house at: %s" % key)
	
	# Check groups
	var total_chars = 0
	for group in level.initial_groups:
		if group.color_index < 0 or group.color_index >= level.color_count:
			errors.append("Initial group has invalid color index: %d" % group.color_index)
		if group.count < 2 or group.count > level.max_group_size:
			errors.append("Initial group count out of range: %d" % group.count)
		total_chars += group.count
	
	for group in level.upcoming_groups:
		if group.color_index < 0 or group.color_index >= level.color_count:
			errors.append("Upcoming group has invalid color index: %d" % group.color_index)
		if group.count < 2 or group.count > level.max_group_size:
			errors.append("Upcoming group count out of range: %d" % group.count)
		total_chars += group.count
	
	# Rule 12: Total characters = total house cells
	if total_chars != total_house_cells:
		warnings.append("Total characters (%d) != total house cells (%d)" % [total_chars, total_house_cells])
	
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
		var solver_script = load("res://game/scripts/core/solver.gd")
		if solver_script:
			var solver = solver_script.new()
			# Configure solver
			solver.max_nodes = 5000
			var result = solver.solve(level)
			solvable = result.solvable
			solver_result = {
				"solvable": result.solvable,
				"solution": result.solution,
				"nodes_explored": result.nodes_explored,
				"time_ms": result.time_ms,
				"max_depth": result.max_depth,
			}
			
			if not solvable:
				warnings.append("Level may be unsolvable (solver could not find solution)")
		else:
			push_warning("Solver script not found, skipping solvability check")
	
	return {
		"valid": errors.is_empty(),
		"errors": errors,
		"warnings": warnings,
		"solvable": solvable,
		"solver_result": solver_result,
		"solver_nodes_explored": solver_result.nodes_explored if solver_result.has("nodes_explored") else 0,
		"solver_time_ms": solver_result.time_ms if solver_result.has("time_ms") else 0,
	}

static func validate_all_levels(levels_path: String) -> Array[Dictionary]:
	"""Validate all .tres files in a directory."""
	var results = []
	var dir = DirAccess.open(levels_path)
	if not dir:
		push_error("Could not open directory: %s" % levels_path)
		return []
	
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if file_name.ends_with(".tres") and file_name.begins_with("level_"):
			var path = "%s/%s" % [levels_path, file_name]
			var level = load(path)
			if level:
				var result = validate(level)
				result.level_file = file_name
				result.level_index = level.level_index
				results.append(result)
				print("Validated %s: valid=%s, solvable=%s, errors=%d, warnings=%d" % [
					file_name, result.valid, result.solvable, result.errors.size(), result.warnings.size()
				])
		file_name = dir.get_next()
	
	return results

static func print_validation_report(results: Array[Dictionary]) -> void:
	print("\n=== Level Validation Report ===")
	var total = results.size()
	var valid = 0
	var solvable = 0
	
	for r in results:
		if r.valid:
			valid += 1
		if r.solvable:
			solvable += 1
		
		var status = "✓" if r.valid else "✗"
		var solv = "✓" if r.solvable else "✗"
		print("%s %s: valid=%s solvable=%s | errors=%d warnings=%d | nodes=%d time=%dms" % [
			status, r.level_file, solv, solv, r.errors.size(), r.warnings.size(),
			r.solver_nodes_explored, r.solver_time_ms
		])
		
		for e in r.errors:
			print("  ERROR: %s" % e)
		for w in r.warnings:
			print("  WARN: %s" % w)
	
	print("\nTotal: %d, Valid: %d, Solvable: %d" % [total, valid, solvable])