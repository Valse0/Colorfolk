extends Node

## Colorfolk - Solver Test Script
## Tests the solver with various levels and validates correctness.

@onready var solver = Solver.new()

func _ready() -> void:
	run_all_tests()

func run_all_tests() -> void:
	print("=== Colorfolk Solver Tests ===\n")
	
	test_basic_solvable_level()
	test_unsolvable_level()
	test_test_level()
	test_generated_levels()
	test_edge_cases()
	test_performance()
	
	print("\n=== All Solver Tests Completed ===")

## Test a simple hand-crafted solvable level
func test_basic_solvable_level() -> void:
	print("--- Test: Basic Solvable Level ---")
	
	var level = LevelData.new()
	level.grid_size = Vector2i(4, 4)
	level.color_count = 2
	level.bank_slots = 4
	level.max_group_size = 8
	
	# Simple perimeter road
	level.road_path = [
		Vector2i(1, 0), Vector2i(2, 0),
		Vector2i(3, 1), Vector2i(3, 2),
		Vector2i(2, 3), Vector2i(1, 3),
		Vector2i(0, 2), Vector2i(0, 1)
	]
	
	# Two houses, one red (0), one yellow (1)
	level.houses = [
		{id: 0, cells: [Vector2i(1, 1)], color_index: 0, shape_type: "kulube"},
		{id: 1, cells: [Vector2i(2, 1)], color_index: 1, shape_type: "kulube"},
	]
	
	# Groups: red(1), yellow(1), red(1) - first 2 on road, 1 upcoming
	level.initial_groups = [
		{color_index: 0, count: 1},
		{color_index: 1, count: 1},
	]
	level.upcoming_groups = [
		{color_index: 0, count: 1},
	]
	
	assert(level.validate())
	
	var result = solver.solve(level)
	print("Result: %s" % result.to_string())
	print("Solution: %s" % solver.solution_to_string(result.solution, level))
	
	assert(result.solvable == true)
	assert(result.solution.size() == 3)  # Send road[0], road[0], road[0]
	
	# Verify solution by simulating
	_verify_solution(level, result.solution)
	print("✓ Basic solvable level test passed\n")

## Test an unsolvable level (color mismatch)
func test_unsolvable_level() -> void:
	print("--- Test: Unsolvable Level (Color Mismatch) ---")
	
	var level = LevelData.new()
	level.grid_size = Vector2i(4, 4)
	level.color_count = 2
	level.bank_slots = 2
	level.max_group_size = 8
	
	level.road_path = [
		Vector2i(1, 0), Vector2i(2, 0),
		Vector2i(3, 1), Vector2i(3, 2),
		Vector2i(2, 3), Vector2i(1, 3),
		Vector2i(0, 2), Vector2i(0, 1)
	]
	
	# Houses are red(0) and yellow(1)
	level.houses = [
		{id: 0, cells: [Vector2i(1, 1)], color_index: 0, shape_type: "kulube"},
		{id: 1, cells: [Vector2i(2, 1)], color_index: 1, shape_type: "kulube"},
	]
	
	# But all groups are blue(2) - no matching houses!
	level.initial_groups = [
		{color_index: 2, count: 2},
		{color_index: 2, count: 2},
		{color_index: 2, count: 2},
	]
	level.upcoming_groups = []
	
	assert(level.validate())
	
	var result = solver.solve(level)
	print("Result: %s" % result.to_string())
	
	assert(result.solvable == false)
	print("✓ Unsolvable level correctly detected\n")

## Test the standard test level
func test_test_level() -> void:
	print("--- Test: Standard Test Level ---")
	
	var level = LevelData.create_test_level()
	assert(level.validate())
	
	var result = solver.solve(level)
	print("Result: %s" % result.to_string())
	print("Solution: %s" % solver.solution_to_string(result.solution, level))
	
	assert(result.solvable == true)
	_verify_solution(level, result.solution)
	
	# Check difficulty metrics
	var metrics = solver.analyze_difficulty(level)
	print("Metrics: %s" % metrics)
	
	print("✓ Standard test level passed\n")

## Test multiple generated levels
func test_generated_levels() -> void:
	print("--- Test: Generated Levels ---")
	
	var generator = LevelGenerator.new()
	var passed = 0
	var failed = 0
	
	for i in range(10):
		var level = generator.generate_level(
			i,
			Vector2i(6, 6),
			3,
			4,
			6
		)
		
		if not level.validate():
			print("Level %d: Invalid level generated" % i)
			failed += 1
			continue
		
		var result = solver.solve(level)
		
		if result.solvable:
			_verify_solution(level, result.solution)
			passed += 1
			print("Level %d: SOLVED in %d moves (%.2fms)" % [i, result.solution.size(), result.time_ms])
		else:
			failed += 1
			print("Level %d: UNSOLVABLE (%.2fms)" % [i, result.time_ms])
	
	print("Generated levels: %d passed, %d failed" % [passed, failed])
	assert(passed > 0, "At least some generated levels should be solvable")
	print("✓ Generated levels test completed\n")

## Test edge cases
func test_edge_cases() -> void:
	print("--- Test: Edge Cases ---")
	
	# Single house, single group
	var level = LevelData.new()
	level.grid_size = Vector2i(4, 4)
	level.color_count = 1
	level.bank_slots = 4
	level.max_group_size = 8
	level.road_path = [
		Vector2i(1, 0), Vector2i(2, 0),
		Vector2i(3, 1), Vector2i(3, 2),
		Vector2i(2, 3), Vector2i(1, 3),
		Vector2i(0, 2), Vector2i(0, 1)
	]
	level.houses = [{id: 0, cells: [Vector2i(1, 1)], color_index: 0, shape_type: "kulube"}]
	level.initial_groups = [{color_index: 0, count: 1}]
	level.upcoming_groups = []
	
	var result = solver.solve(level)
	assert(result.solvable == true)
	assert(result.solution.size() == 1)
	_verify_solution(level, result.solution)
	print("  Single house: ✓")
	
	# Level where bank is needed
	level = LevelData.new()
	level.grid_size = Vector2i(4, 4)
	level.color_count = 1
	level.bank_slots = 4
	level.max_group_size = 8
	level.road_path = [
		Vector2i(1, 0), Vector2i(2, 0),
		Vector2i(3, 1), Vector2i(3, 2),
		Vector2i(2, 3), Vector2i(1, 3),
		Vector2i(0, 2), Vector2i(0, 1)
	]
	level.houses = [
		{id: 0, cells: [Vector2i(1, 1), Vector2i(2, 1)], color_index: 0, shape_type: "ikiz_ev"},  # Needs 2
	]
	# First group of 1 on road, second group of 1 upcoming
	level.initial_groups = [{color_index: 0, count: 1}]
	level.upcoming_groups = [{color_index: 0, count: 1}]
	
	result = solver.solve(level)
	assert(result.solvable == true)
	_verify_solution(level, result.solution)
	print("  Bank usage: ✓ (solution: %s)" % result.solution)
	
	# Large house (konak = 4 cells)
	level = LevelData.new()
	level.grid_size = Vector2i(6, 6)
	level.color_count = 1
	level.bank_slots = 4
	level.max_group_size = 8
	level.road_path = []
	# Perimeter road
	for x in range(1, 5):
		level.road_path.append(Vector2i(x, 0))
	for y in range(1, 5):
		level.road_path.append(Vector2i(5, y))
	for x in range(4, 0, -1):
		level.road_path.append(Vector2i(x, 5))
	for y in range(4, 0, -1):
		level.road_path.append(Vector2i(0, y))
	
	level.houses = [
		{id: 0, cells: [Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 3)], color_index: 0, shape_type: "konak"}
	]
	level.initial_groups = [
		{color_index: 0, count: 2},
		{color_index: 0, count: 2},
	]
	level.upcoming_groups = []
	
	result = solver.solve(level)
	assert(result.solvable == true)
	_verify_solution(level, result.solution)
	print("  Large house (konak): ✓")
	
	print("✓ Edge cases passed\n")

## Test solver performance
func test_performance() -> void:
	print("--- Test: Performance ---")
	
	var generator = LevelGenerator.new()
	var total_time = 0.0
	var total_nodes = 0
	var count = 20
	
	for i in range(count):
		var level = generator.generate_level(
			i + 100,
			Vector2i(8, 8),
			4,
			4,
			8
		)
		
		if not level.validate():
			continue
		
		var result = solver.solve(level)
		total_time += result.time_ms
		total_nodes += result.nodes_explored
	
	var avg_time = total_time / count
	var avg_nodes = total_nodes / count
	
	print("Average solve time: %.2fms over %d levels" % [avg_time, count])
	print("Average nodes explored: %d" % avg_nodes)
	
	# Should be well under 100ms for typical levels
	assert(avg_time < 100.0, "Solver too slow: %.2fms average" % avg_time)
	
	print("✓ Performance test passed\n")

## Verify a solution by running it through simulation
func _verify_solution(level: LevelData, solution: Array[int]) -> void:
	var sim = Simulation.new()
	sim.initialize(level)
	
	for action in solution:
		if action >= 0:
			# Road action
			assert(action < sim.get_road_groups().size(), "Invalid road index %d" % action)
			var success = sim.send_group(action)
			assert(success, "Failed to send road group %d" % action)
		else:
			# Bank action
			var bank_idx = -action - 1
			assert(bank_idx < sim.get_bank_groups().size(), "Invalid bank index %d" % bank_idx)
			var success = sim.send_bank_group(bank_idx)
			assert(success, "Failed to send bank group %d" % bank_idx)
	
	# Check all houses completed
	var houses = sim.get_houses()
	for house in houses:
		assert(house.completed, "House %d not completed: %d/%d" % [house.id, house.filled_cells, house.cells.size()])
	
	# Check win condition was triggered
	# (In simulation, level_completed signal would fire)
	var all_done = true
	for house in houses:
		if not house.completed:
			all_done = false
			break
	assert(all_done, "Not all houses completed after solution")
	
	print("  Solution verified: %d steps" % solution.size())

## Quick solvability check test
func test_quick_check() -> void:
	print("--- Test: Quick Solvability Check ---")
	
	var level = LevelData.create_test_level()
	var solvable = solver.is_solvable(level)
	assert(solvable == true)
	
	# Unsolvable
	level = LevelData.new()
	level.grid_size = Vector2i(4, 4)
	level.color_count = 1
	level.bank_slots = 4
	level.max_group_size = 8
	level.road_path = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 1), Vector2i(3, 2), Vector2i(2, 3), Vector2i(1, 3), Vector2i(0, 2), Vector2i(0, 1)]
	level.houses = [{id: 0, cells: [Vector2i(1, 1)], color_index: 0, shape_type: "kulube"}]
	level.initial_groups = [{color_index: 1, count: 1}]  # Wrong color!
	level.upcoming_groups = []
	
	solvable = solver.is_solvable(level)
	assert(solvable == false)
	
	print("✓ Quick check test passed\n")