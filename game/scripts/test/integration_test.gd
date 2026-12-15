extends Node
class_name IntegrationTest

## Colorfolk - Full Integration Test
## Tests the complete pipeline: Level loading -> Simulation -> Visual -> Game Manager

func _ready() -> void:
	call_deferred("run_integration_tests")

func run_integration_tests() -> void:
	print("=== Colorfolk Integration Tests ===")
	
	test_minimal_scene()
	test_full_scene()
	test_game_manager()
	test_all_levels()
	
	print("\n=== All Integration Tests Passed ===")
	quit(0)

func test_minimal_scene() -> void:
	print("\n--- Test: Minimal Scene ---")
	
	var scene = load("res://scenes/test/minimal_test.tscn")
	if not scene:
		push_error("Could not load minimal_test.tscn")
		quit(1)
	
	var instance = scene.instantiate()
	add_child(instance)
	
	# Wait for initialization
	await get_tree().process_frame
	await get_tree().process_frame
	
	# Check core nodes exist
	assert(instance.get_node("Simulation") != null)
	assert(instance.get_node("LevelData") != null)
	assert(instance.get_node("RoadManager") != null)
	assert(instance.get_node("HouseManager") != null)
	assert(instance.get_node("CharacterMultiMesh") != null)
	assert(instance.get_node("Simulation") != null)
	assert(instance.get_node("LevelData") != null)
	
	print("✓ Minimal scene loads correctly")
	
	instance.queue_free()
	await get_tree().process_frame

func test_full_scene() -> void:
	print("\n--- Test: Full Test Scene ---")
	
	var scene = load("res://scenes/test/test_scene.tscn")
	if not scene:
		push_error("Could not load test_scene.tscn")
		quit(1)
	
	var instance = scene.instantiate()
	add_child(instance)
	
	await get_tree().process_frame
	await get_tree().process_frame
	
	# Check all core nodes
	assert(instance.get_node("RoadManager") != null)
	assert(instance.get_node("HouseManager") != null)
	assert(instance.get_node("CharacterMultiMesh") != null)
	assert(instance.get_node("Simulation") != null)
	assert(instance.get_node("LevelData") != null)
	assert(instance.get_node("GameTest") != null)
	
	print("✓ Full scene loads correctly")
	
	instance.queue_free()
	await get_tree().process_frame

func test_game_manager() -> void:
	print("\n--- Test: Game Manager ---")
	
	var gm = GameManager.new()
	add_child(gm)
	
	# Test level loading
	gm.start_level(1)
	await get_tree().process_frame
	
	assert(gm.get_current_level() != null)
	assert(gm.get_current_level().level_index == 1)
	assert(gm.get_simulation() != null)
	
	print("✓ Game Manager loads level 1 correctly")
	
	gm.queue_free()
	await get_tree().process_frame

func test_all_levels() -> void:
	print("\n--- Test: All 10 Levels ---")
	
	for i in range(1, 11):
		var path = "res://levels/level_%02d.tres" % i
		var level = load(path)
		
		if not level:
			push_error("Could not load level %d" % i)
			quit(1)
		
		# Validate
		var validation = LevelValidator.validate(level)
		if not validation.valid:
			push_error("Level %d validation failed: %s" % [i, validation.errors])
			quit(1)
		
		if not validation.solvable:
			push_error("Level %d is not solvable" % i)
			quit(1)
		
		print("✓ Level %d: valid=%s, solvable=%s, errors=%d, warnings=%d" % [
			i, validation.valid, validation.solvable, 
			validation.errors.size(), validation.warnings.size()
		])
	
	print("\n✓ All 10 levels loaded and validated successfully")