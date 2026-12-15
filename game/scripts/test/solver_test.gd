extends Node
class_name SolverTest

## Colorfolk - Solver Test Script
## Tests the solver with various levels.

@onready var solver = Solver.new()

func _ready() -> void:
	run_all_tests()

func run_all_tests() -> void:
	print("=== Colorfolk Solver Tests ===")
	
	test_basic_level()
	test_complex_level()
	test_unsolvable_level()
	test_bank_management()
	
	print("\n=== All Solver Tests Completed ===")

func test_basic_level() -> void:
	print("\n--- Test: Basic Level (from test_level.tres) ---")
	
	var level = load("res://scripts/core/test_level.tres")
	var result = solver.solve(level, 5000)
	
	print("Result: %s" % result)
	assert(result.success == true)
	assert(result.actions.size() > 0)
	print("✓ Basic level solved in %d actions, %d nodes explored" % [result.actions.size(), result.nodes_explored])

func test_complex_level() -> void:
	print("\n--- Test: Complex Generated Level ---")
	
	var generator = LevelGenerator.new()
	var level = generator.generate_level(5, Vector2i(8, 8), 4, 4, 8)
	
	var result = solver.solve(level, 10000)
	
	print("Result: %s" % result)
	if result.success:
		print("✓ Complex level solved in %d actions, %d nodes explored" % [result.actions.size(), result.nodes_explored])
	else:
		print("Note: Level may be unsolvable or too complex for time limit")

func test_unsolvable_level() -> void:
	print("\n--- Test: Unsovable Level (Wrong colors) ---")
	
	var level = LevelData.new()
	level.grid_size = Vector2i(6, 6)
	level.color_count = 2
	level.bank_slots = 2
	level.max_group_size = 8
	level.road_path = [
		Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 1), Vector2i(3, 2),
		Vector2i(2, 3), Vector2i(1, 3), Vector2i(0, 2), Vector2i(0, 1)
	]
	level.houses = [
		{id: 0, cells: [Vector2i(1, 1)], color_index: 0, shape_type: "kulube"},
		{id: 1, cells: [Vector2i(2, 1)], color_index: 1, shape_type: "kulube"},
	]
	# Only color 2 groups, but houses are color 0 and 1
	level.initial_groups = [
		{color_index: 2, count: 3},
		{color_index: 2, count: 3},
		{color_index: 2, count: 3},
	]
	level.upcoming_groups = []
	
	var result = solver.solve(level, 5000)
	
	print("Result: %s" % result)
	assert(result.success == false)
	print("✓ Unsovable level correctly detected")

func test_bank_management() -> void:
	print("\n--- Test: Bank Management ---")
	
	var level = LevelData.new()
	level.grid_size = Vector2i(6, 6)
	level.color_count = 2
	level.bank_slots = 2
	level.max_group_size = 8
	level.road_path = [
		Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 1), Vector2i(3, 2),
		Vector2i(2, 3), Vector2i(1, 3), Vector2i(0, 2), Vector2i(0, 1)
	]
	level.houses = [
		{id: 0, cells: [Vector2i(1, 1)], color_index: 0, shape_type: "kulube"},
		{id: 1, cells: [Vector2i(2, 1)], color_index: 1, shape_type: "kulube"},
	]
	# Color 0 first, then color 1, but bank has 2 slots
	level.initial_groups = [
		{color_index: 0, count: 1},
		{color_index: 1, count: 1},
		{color_index: 0, count: 1},
	]
	level.upcoming_groups = []
	
	var result = solver.solve(level, 5000)
	
	print("Result: %s" % result)
	assert(result.success == true)
	print("✓ Bank management test passed")
	print("  Actions: %s" % result.actions)