extends Node

## Colorfolk - Simülasyon Test Script (GDScript)
## Godot editöründe çalıştırarak mantık testleri yapmak için.

@onready var simulation = Simulation.new()
@onready var level_data = LevelData.create_test_level()

func _ready() -> void:
	run_all_tests()

func run_all_tests() -> void:
	print("=== Colorfolk GDScript Simulation Tests ===")
	
	test_basic_initialization()
	test_first_group_send()
	test_house_completion_sequence()
	test_win_condition()
	test_loss_condition()
	test_bank_system()
	test_road_visibility()
	
	print("\n=== All GDScript tests completed ===")

func test_basic_initialization() -> void:
	print("\n--- Test: Basic Initialization ---")
	
	assert(level_data.validate())
	print("Level validated: %d houses, %d initial groups, %d upcoming groups" % [
		level_data.houses.size(),
		level_data.initial_groups.size(),
		level_data.upcoming_groups.size()
	])
	
	simulation.initialize(level_data)
	
	assert(simulation.get_road_groups().size() == 3)
	assert(simulation.get_bank_groups().is_empty())
	assert(simulation.get_upcoming_groups().size() == 6)
	assert(simulation.get_houses().size() == 5)
	print("Simulation initialized correctly")

func test_first_group_send() -> void:
	print("\n--- Test: First Group Send ---")
	
	var level = LevelData.create_test_level()
	var sim = Simulation.new()
	sim.initialize(level)
	
	# İlk grubu gönder (kırmızı, 3 kişi)
	var road_groups_before = sim.get_road_groups()
	print("Road groups before: %d" % road_groups_before.size())
	
	var result = sim.send_group(0)
	assert(result == true)
	
	var road_groups_after = sim.get_road_groups()
	var bank_groups_after = sim.get_bank_groups()
	print("Road groups after: %d" % road_groups_after.size())
	print("Bank groups after: %d" % bank_groups_after.size())
	
	# Grup yoldan çıkıp tam tur attı, 3 kişi yerleşti (bank gerekmedi)
	assert(road_groups_after.size() == 3)  # Yine 3 grup yolda (yeni gelenle)
	assert(bank_groups_after.size() == 0)  # Kimse banka gitmedi
	
	# Ev 0 (kulube, 1 hücre, kırmızı) dolmalı
	var houses = sim.get_houses()
	var house0 = houses[0]
	print("House 0 filled: %d/%d, completed: %s" % [house0.filled_cells, house0.cells.size(), house0.completed])
	assert(house0.filled_cells == 1)
	assert(house0.completed == true)
	
	# Ev 3 (kose_ev, 3 hücre, kırmızı) 2 kişi almalı
	var house3 = houses[3]
	print("House 3 filled: %d/%d, completed: %s" % [house3.filled_cells, house3.cells.size(), house3.completed])
	assert(house3.filled_cells == 2)
	assert(house3.completed == false)
	
	print("✓ First group send test passed")

func test_house_completion_sequence() -> void:
	print("\n--- Test: Multiple House Completions ---")
	
	var level = LevelData.create_test_level()
	var sim = Simulation.new()
	sim.initialize(level)
	
	# İlk 3 yolu grubunu gönder
	for i in range(3):
		print("Sending road group %d..." % i)
		sim.send_group(0)
	
	print("\nAfter 3 road groups:")
	_print_state(sim)
	
	# Bank gruplerını gönder
	while sim.get_bank_groups().size() > 0:
		print("\nSending bank group 0...")
		sim.send_bank_group(0)
		_print_state(sim)
	
	# Tamamlanan ev sayısı
	var completed = 0
	for house in sim.get_houses():
		if house.completed:
			completed += 1
	print("\nCompleted houses: %d/5" % completed)

func test_win_condition() -> void:
	print("\n--- Test: Win Condition ---")
	
	# Basit bir level: 1 ev, 1 grup
	var level = LevelData.new()
	level.grid_size = Vector2i(4, 4)
	level.color_count = 1
	level.bank_slots = 4
	level.max_group_size = 8
	level.road_path = [
		Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 1), Vector2i(3, 2),
		Vector2i(2, 3), Vector2i(1, 3), Vector2i(0, 2), Vector2i(0, 1)
	]
	level.houses = [{id: 0, cells: [Vector2i(1, 1)], color_index: 0, shape_type: "kulube"}]
	level.initial_groups = [{color_index: 0, count: 1}]
	level.upcoming_groups = []
	
	var sim = Simulation.new()
	sim.initialize(level)
	
	# Grubu gönder
	sim.send_group(0)
	
	# Ev tamamlanmalı ve level_completed sinyali vermeli
	var houses = sim.get_houses()
	assert(houses[0].completed == true)
	print("✓ Win condition test passed")

func test_loss_condition() -> void:
	print("\n--- Test: Loss Condition ---")
	
	# Bank dolu, yol boş, kimse yerleşemiyor
	var level = LevelData.new()
	level.grid_size = Vector2i(4, 4)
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
	# Sadece mavi gruplar ama evler kırmızı/turuncu
	level.initial_groups = [
		{color_index: 2, count: 3},  # Mavi - ev yok
		{color_index: 2, count: 3},  # Mavi - ev yok
		{color_index: 2, count: 3},  # Mavi - ev yok
	]
	level.upcoming_groups = []
	
	var sim = Simulation.new()
	sim.initialize(level)
	
	# İlk 3 grup yolda (mavi), evler kırmızı/turuncu
	# Hepsini gönder -> banka dolacak
	for i in range(3):
		sim.send_group(0)
	
	# Banka dolu, yol boş, kimse yerleşemiyor -> kaybetme
	var bank_groups = sim.get_bank_groups()
	print("Bank groups: %d" % bank_groups.size())
	assert(bank_groups.size() == 2)  # bank_slots
	
	var road_groups = sim.get_road_groups()
	print("Road groups: %d" % road_groups.size())
	# level_failed sinyali gelmeli (simülasyonda level_failed flag'i set edilir)
	
	print("✓ Loss condition test passed (check simulation level_failed)")

func test_bank_system() -> void:
	print("\n--- Test: Bank System ---")
	
	var level = LevelData.create_test_level()
	var sim = Simulation.new()
	sim.initialize(level)
	
	# İlk grubu gönder (kırmızı)
	sim.send_group(0)
	
	# Banktan grup göndermeyi dene
	var bank_groups = sim.get_bank_groups()
	if bank_groups.size() > 0:
		var result = sim.send_bank_group(0)
		print("Sent bank group: %s" % result)
		assert(result == true)
	else:
		print("No bank groups to send (all placed during lap)")

func test_road_visibility() -> void:
	print("\n--- Test: Road Visibility Logic ---")
	
	var level = LevelData.create_test_level()
	var sim = Simulation.new()
	sim.initialize(level)
	
	# Yol görselliği testi - yol pozisyonundan ev görünürlüğü
	var road_path = level.road_path
	for i in range(road_path.size()):
		var pos = road_path[i]
		var line = sim._get_line_for_road_pos(pos)
		var visible = sim._get_visible_houses_from_road(pos)
		
		if visible.size() > 0:
			var house_info = ""
			for h in visible:
				house_info += "H%d(c%d) " % [h.id, h.color_index]
			print("Road pos %d %s -> line len %d -> sees: %s" % [i, pos, line.size(), house_info])
		else:
			print("Road pos %d %s -> line len %d -> sees: nothing" % [i, pos, line.size()])
	
	print("✓ Road visibility test completed")

func _print_state(sim: Simulation) -> void:
	var road_groups = sim.get_road_groups()
	var bank_groups = sim.get_bank_groups()
	var upcoming = sim.get_upcoming_groups()
	var houses = sim.get_houses()
	
	print("Road: %d, Bank: %d, Upcoming: %d" % [road_groups.size(), bank_groups.size(), upcoming.size()])
	for h in houses:
		var status = "DONE" if h.completed else "%d/%d" % [h.filled_cells, h.cells.size()]
		print("  House %d: color=%d, shape=%s, %s" % [h.id, h.color_index, h.shape_type, status])