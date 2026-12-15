extends RefCounted

## Colorfolk - Simülasyon Test Script
## Godot olmadan mantık testleri çalıştırmak için.

static func run_all_tests() -> void:
	print("=== Colorfolk Simulation Tests ===")
	
	test_basic_level_creation()
	test_group_sending()
	test_house_completion()
	test_win_condition()
	test_loss_condition()
	test_bank_system()
	test_road_visibility()
	
	print("\n=== All tests completed ===")

static func test_basic_level_creation() -> void:
	print("\n--- Test: Basic Level Creation ---")
	
	var level = LevelData.create_test_level()
	assert(level.validate())
	print("Level created and validated: %d houses, %d initial groups, %d upcoming groups" % [
		level.houses.size(),
		level.initial_groups.size(),
		level.upcoming_groups.size()
	])
	
	var sim = Simulation.new()
	sim.initialize(level)
	
	assert(sim.get_road_groups().size() == 3)
	assert(sim.get_bank_groups().is_empty())
	assert(sim.get_upcoming_groups().size() == 6)
	assert(sim.get_houses().size() == 5)
	print("Simulation initialized correctly")

static func test_group_sending() -> void:
	print("\n--- Test: Group Sending ---")
	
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
	
	# Grup yoldan çıkıp banka gitmiş olmalı (eğer yerleşmediyse)
	# Veya upcoming'ten yeni grup gelmiş olmalı
	assert(road_groups_after.size() == 3)  # Yine 3 grup yolda (yeni gelenle)

static func test_house_completion() -> void:
	print("\n--- Test: House Completion ---")
	
	var level = LevelData.create_test_level()
	var sim = Simulation.new()
	sim.initialize(level)
	
	# Ev 0: kulube, 1 hücre, kırmızı
	# İlk grup: kırmızı, 3 kişi
	# Grubu gönderince 1 kişi ev 0'a girmeli, 2 kişi banka dönmeli
	sim.send_group(0)
	
	var houses = sim.get_houses()
	var house0 = houses[0]
	print("House 0 filled: %d/%d" % [house0.filled_cells, house0.cells.size()])
	
	assert(house0.filled_cells == 1)
	assert(house0.completed == true)
	
	var bank_groups = sim.get_bank_groups()
	print("Bank groups: %d" % bank_groups.size())
	# Kalan 2 kişi banka dönmüş olmalı
	assert(bank_groups.size() == 1)
	assert(bank_groups[0].remaining == 2)

static func test_win_condition() -> void:
	print("\n--- Test: Win Condition ---")
	
	# Basit bir level: 1 ev, 1 grup
	var level = LevelData.new()
	level.grid_size = Vector2i(4, 4)
	level.color_count = 1
	level.bank_slots = 4
	level.max_group_size = 8
	level.road_path = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 1), Vector2i(3, 2), Vector2i(2, 3), Vector2i(1, 3), Vector2i(0, 2), Vector2i(0, 1)]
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
	print("Win condition test passed")

static func test_loss_condition() -> void:
	print("\n--- Test: Loss Condition ---")
	
	# Bank dolu, yol boş, kimse yerleşemiyor
	var level = LevelData.new()
	level.grid_size = Vector2i(4, 4)
	level.color_count = 2
	level.bank_slots = 2
	level.max_group_size = 8
	level.road_path = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 1), Vector2i(3, 2), Vector2i(2, 3), Vector2i(1, 3), Vector2i(0, 2), Vector2i(0, 1)]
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
	assert(bank_groups.size() == 2)  // bank_slots
	
	var road_groups = sim.get_road_groups()
	print("Road groups: %d" % road_groups.size())
	// level_failed sinyali gelmeli

static func test_bank_system() -> void:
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

static func test_road_visibility() -> void:
	print("\n--- Test: Road Visibility Logic ---")
	
	var level = LevelData.create_test_level()
	var sim = Simulation.new()
	sim.initialize(level)
	
	# Yol görselliği testi - yol pozisyonundan ev görünürlüğü
	var road_path = level.road_path
	for i, pos in enumerate(road_path):
		var look_dir = sim._get_road_look_direction(pos)
		var check_pos = pos + look_dir
		
		// Sadece içerdeki evleri kontrol et
		if check_pos.x >= 0 and check_pos.x < level.grid_size.x and check_pos.y >= 0 and check_pos.y < level.grid_size.y:
			var visible = sim._get_visible_houses_from_road(pos)
			if visible.size() > 0:
				print("Road pos %d (%d,%d) -> look_dir (%d,%d) -> sees %d house(s)" % [i, pos.x, pos.y, look_dir.x, look_dir.y, visible.size()])
	
	print("Road visibility test completed")

func _ready() -> void:
	run_all_tests()