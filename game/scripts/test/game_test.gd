extends Node
class_name GameTest

## Colorfolk - Full Game Test
## Integration test for the complete game system.

@onready var game_manager = GameManager.new()

func _ready() -> void:
	game_manager.level_started.connect(_on_level_started)
	game_manager.level_completed.connect(_on_level_completed)
	game_manager.level_failed.connect(_on_level_failed)
	game_manager.house_completed.connect(_on_house_completed)
	
	# Add as child to run
	add_child(game_manager)
	
	# Start test
	call_deferred("_run_tests")

func _run_tests() -> void:
	print("=== Colorfolk Full Game Test ===")
	
	# Test level 1
	game_manager.start_level(1)
	
	# Wait a frame for initialization
	await get_tree().process_frame
	
	# Run simulation steps
	_simulate_level(1)

func _simulate_level(level_index: int) -> void:
	var sim = game_manager.get_simulation()
	var level = game_manager.get_current_level()
	
	if not sim or not level:
		print("ERROR: Simulation or level not initialized")
		return
	
	print("\n=== Simulating Level %d ===" % level_index)
	_print_state(sim, level)
	
	# Send all road groups
	while sim.get_road_groups().size() > 0:
		var road_groups = sim.get_road_groups()
		if road_groups.size() == 0:
			break
		
		# Send first road group
		sim.send_group(0)
		_print_state(sim, level)
		
		# Small delay
		await get_tree().process_frame
	
	# Send bank groups
	while sim.get_bank_groups().size() > 0:
		var bank_groups = sim.get_bank_groups()
		if bank_groups.size() == 0:
			break
		
		sim.send_bank_group(0)
		_print_state(sim, level)
		await get_tree().process_frame
	
	# Check result
	var all_completed = true
	for house in level.houses:
		if not house.completed:
			all_completed = false
			break
	
	if all_completed:
		print("\n✓ Level %d completed successfully!" % level_index)
	else:
		print("\n✗ Level %d not completed" % level_index)
	
	# Test next level if available
	if level.level_index < 10:
		game_manager.start_level(level.level_index + 1)
		await get_tree().process_frame
		_simulate_level(level.level_index + 1)
	else:
		print("\n=== All Levels Tested ===")

func _print_state(sim: Simulation, level: LevelData) -> void:
	var road_groups = sim.get_road_groups()
	var bank_groups = sim.get_bank_groups()
	var upcoming = sim.get_upcoming_groups()
	var houses = sim.get_houses()
	
	print("Road: %d, Bank: %d, Upcoming: %d" % [road_groups.size(), bank_groups.size(), upcoming.size()])
	for h in houses:
		var status = "DONE" if h.completed else "%d/%d" % [h.filled_cells, h.cells.size()]
		print("  House %d: color=%d, shape=%s, %s" % [h.id, h.color_index, h.shape_type, status])

func _on_level_started(level_index: int) -> void:
	print("\n>>> Level %d started" % level_index)

func _on_level_completed(level_index: int, stars: int) -> void:
	print("<<< Level %d completed with %d stars!" % [level_index, stars])

func _on_level_failed(level_index: int) -> void:
	print("<<< Level %d failed!" % level_index)

func _on_house_completed(house_id: int, color_index: int) -> void:
	print("  House %d (color %d) completed!" % [house_id, color_index])