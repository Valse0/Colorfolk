extends MainLoop

var simulation
var level_data

func _initialize() -> void:
	print("=== Colorfolk MainLoop Test ===")
	
	var sim_script = load("res://scripts/core/simulation.gd")
	simulation = sim_script.new()
	
	# Initialize level data using the static function
	var level_class = load("res://scripts/core/level_data.gd")
	level_data = level_class.create_test_level()
	
	# Initialize simulation
	simulation.initialize(level_data)
	
	print("Initial state:")
	_print_state(simulation)
	
	# Send first road group
	print("\n--- Sending road group 0 (Red, 3) ---")
	simulation.send_group(0)
	
	print("\nAfter first send:")
	_print_state(simulation)
	
	# Send second road group
	print("\n--- Sending road group 0 (Orange, 4) ---")
	simulation.send_group(0)
	
	print("\nAfter second send:")
	_print_state(simulation)
	
	# Send third road group
	print("\n--- Sending road group 0 (Yellow, 2) ---")
	simulation.send_group(0)
	
	print("\nAfter third send:")
	_print_state(simulation)
	
	# Send bank groups
	while simulation.get_bank_groups().size() > 0:
		print("\n--- Sending bank group 0 ---")
		simulation.send_bank_group(0)
		_print_state(simulation)
	
	print("\n=== Test Complete ===")
	OS.exit(0)

func _finalize() -> void:
	pass

func _idle(delta: float) -> bool:
	return true  # MainLoop._idle returns true to request application shutdown

func _print_state(sim) -> void:
	var road_groups = sim.get_road_groups()
	var bank_groups = sim.get_bank_groups()
	var upcoming = sim.get_upcoming_groups()
	var houses = sim.get_houses()
	
	print("Road: %d, Bank: %d, Upcoming: %d" % [road_groups.size(), bank_groups.size(), upcoming.size()])
	for h in houses:
		var status = "DONE" if h.completed else "%d/%d" % [h.filled_cells, h.cells.size()]
		print("  House %d: color=%d, shape=%s, %s" % [h.id, h.color_index, h.shape_type, status])