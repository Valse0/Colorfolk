extends Node3D

## Colorfolk - M0 Görünüm Denemesi Ana Script
## Bu script test sahnesini başlatır ve sistemleri birbirine bağlar.

@onready var road_manager = %RoadManager
@onready var house_manager = %HouseManager
@onready var character_mesh = %CharacterMultiMesh
@onready var simulation = %Simulation
@onready var level_data = %LevelData
@onready var camera = %Camera3D

## Test durumu
var _test_running: bool = false
var _current_group_index: int = 0
var _character_id_counter: int = 0

func _ready() -> void:
	_setup_resources()
	_setup_signals()
	_start_test()

func _setup_resources() -> void:
	# Shader materyallerini oluştur
	var char_shader = load("res://shaders/character_shader.gdshader")
	var char_material = ShaderMaterial.new()
	char_material.shader = char_shader
	character_mesh.character_material = char_material
	
	var house_shader = load("res://shaders/house_shader.gdshader")
	var faded_mat = ShaderMaterial.new()
	faded_mat.shader = house_shader
	var vibrant_mat = ShaderMaterial.new()
	vibrant_mat.shader = house_shader.duplicate()
	
	house_manager.faded_material = faded_mat
	house_manager.vibrant_material = vibrant_mat
	
	# Placeholder mesh'ler oluştur (gerçek modeller Blender'dan gelecek)
	_create_placeholder_meshes()

func _create_placeholder_meshes() -> void:
	# Load actual Blender-generated character model (base)
	var char_base = load("res://assets/models/characters/character_base.glb")
	if char_base:
		var char_scene = char_base.instantiate()
		# Find the mesh in the scene
		for child in char_scene.get_children():
			if child is MeshInstance3D:
				character_mesh.character_mesh = child.mesh
				break
		char_scene.queue_free()
	else:
		print("Warning: Could not load character_base.glb, using placeholder")
		# Fallback placeholder - use BoxMesh directly
		var box = BoxMesh.new()
		box.size = Vector3(0.3, 0.5, 0.3)
		character_mesh.character_mesh = box
	
	character_mesh.max_characters = 32
	
	# House models loaded by house_manager.setup_level()
	pass

func _create_house_placeholder_scenes() -> void:
	var shapes = {
		"kulube": Vector2i(1, 1),
		"ikiz_ev": Vector2i(2, 1),
		"sira_ev": Vector2i(3, 1),
		"kose_ev": Vector2i(2, 2),  # L şekli için 2x2 alan
		"konak": Vector2i(2, 2),
	}
	
	for shape_name in shapes:
		var size = shapes[shape_name]
		var root = Node3D.new()
		root.name = shape_name
		
		# Temel ev yapısı - use BoxMesh directly
		var box = BoxMesh.new()
		box.size = Vector3(size.x, 0.8, size.y)
		
		var mesh_instance = MeshInstance3D.new()
		mesh_instance.mesh = box
		root.add_child(mesh_instance)
		
		# Pencereler (köşelerde küçük küpler) - use BoxMesh directly
		var window_positions = _get_window_positions(shape_name, size)
		for i in range(window_positions.size()):
			var wp = window_positions[i]
			var win_box = BoxMesh.new()
			win_box.size = Vector3(0.15, 0.3, 0.15)
			
			var win_instance = MeshInstance3D.new()
			win_instance.mesh = win_box
			win_instance.position = Vector3(wp.x, 0.4, wp.y)
			root.add_child(win_instance)
		
		# Store the root Node3D directly (not a PackedScene)
		house_manager.house_scenes[shape_name] = root

func _get_window_positions(shape_name: String, size: Vector2i) -> Array[Vector2]:
	var positions = []
	match shape_name:
		"kulube":
			positions.append(Vector2(0, 0))
		"ikiz_ev":
			positions.append(Vector2(-0.3, 0))
			positions.append(Vector2(0.3, 0))
		"sira_ev":
			positions.append(Vector2(-0.5, 0))
			positions.append(Vector2(0, 0))
			positions.append(Vector2(0.5, 0))
		"kose_ev":
			positions.append(Vector2(-0.3, -0.3))
			positions.append(Vector2(0.3, -0.3))
			positions.append(Vector2(0.3, 0.3))
		"konak":
			positions.append(Vector2(-0.3, -0.3))
			positions.append(Vector2(0.3, -0.3))
			positions.append(Vector2(-0.3, 0.3))
			positions.append(Vector2(0.3, 0.3))
	return positions

func _setup_signals() -> void:
	simulation.house_completed.connect(_on_house_completed)
	simulation.level_completed.connect(_on_level_completed)
	simulation.level_failed.connect(_on_level_failed)
	simulation.group_returned_to_bank.connect(_on_group_returned_to_bank)
	house_manager.house_completed_visual.connect(_on_house_completed_visual)

func _start_test() -> void:
	print("=== Colorfolk M0 Görünüm Denemesi Başlıyor ===")
	
	# Simülasyonu başlat
	simulation.initialize(level_data)
	
	# Yolu oluştur
	road_manager.create_road(level_data.road_path, level_data.grid_size)
	
	# Evleri oluştur
	house_manager.setup_level(level_data)
	
	# Kamerayı ayarla
	_adjust_camera()
	
	# İlk grupları yola yerleştir (görsel)
	_place_initial_groups_visual()
	
	_test_running = true
	print("Test hazır. Grupları göndermek için 1, 2, 3 tuşlarına basın.")
	print("Banktan göndermek için Shift+1, Shift+2, Shift+3 tuşlarına basın.")

func _adjust_camera() -> void:
	# Kamerayı ızgarayı kapsayacak şekilde ayarla
	var grid_size = level_data.grid_size
	var max_dim = max(grid_size.x, grid_size.y)
	camera.size = max_dim * 0.6
	camera.position = Vector3(0, max_dim * 1.2, max_dim * 0.7)
	camera.rotation = Vector3(-1.047, 0, 0)  # ~60 derece

func _place_initial_groups_visual() -> void:
	# Simülasyondaki yoldaki grupları görselleştir
	var road_groups = simulation.get_road_groups()
	for i in range(road_groups.size()):
		var group = road_groups[i]
		_visualize_group_on_road(group, i)

func _visualize_group_on_road(group: Dictionary, road_index: int) -> void:
	var palette = load("res://scripts/core/color_palette.gd").new()
	var color = palette.get_character_color(group.color_index)
	var count = group.count
	
	# Grubu yolda arka arkaya yerleştir
	var start_progress = group.position_on_road
	var spacing = 0.02
	
	for j in range(count):
		var char_id = _character_id_counter
		_character_id_counter += 1
		
		var progress = start_progress + j * spacing
		var world_pos = road_manager.get_world_position(progress)
		var direction = road_manager.get_road_direction(progress)
		
		# Karakteri yola dik duracak şekilde döndür
		var angle = atan2(direction.x, direction.z)
		
		character_mesh.add_character(char_id, color, world_pos, world_pos)
		
		# Instance transform'ını ayarla (pozisyon + rotasyon)
		var transform = Transform3D.IDENTITY.translated(world_pos).rotated(Vector3(0, 1, 0), angle)
		character_mesh.multimesh.set_instance_transform(char_id, transform)

func _process(delta: float) -> void:
	if not _test_running:
		return
	
	# Input test
	if Input.is_action_just_pressed("ui_select"):  # Enter/Space
		_send_next_road_group()
	
	# Tuşlarla grup gönder (test için)
	for i in range(3):
		if Input.is_key_pressed(KEY_1 + i):
			_send_road_group(i)
		if Input.is_key_pressed(KEY_1 + i) and Input.is_key_pressed(KEY_SHIFT):
			_send_bank_group(i)

func _send_road_group(index: int) -> void:
	var road_groups = simulation.get_road_groups()
	if index < road_groups.size():
		print("Yoldan grup gönderiliyor: index=%d, color=%d, count=%d" % [index, road_groups[index].color_index, road_groups[index].count])
		simulation.send_group(index)
		_visualize_group_movement(index)

func _send_bank_group(index: int) -> void:
	var bank_groups = simulation.get_bank_groups()
	if index < bank_groups.size():
		print("Banktan grup gönderiliyor: index=%d, color=%d, count=%d" % [index, bank_groups[index].color_index, bank_groups[index].count])
		simulation.send_bank_group(index)

func _send_next_road_group() -> void:
	var road_groups = simulation.get_road_groups()
	if not road_groups.is_empty():
		_send_road_group(0)

func _visualize_group_movement(road_index: int) -> void:
	# Grubu yolda ilerlet ve eve girmesini animasyonla göster
	var road_groups = simulation.get_road_groups()
	if road_index >= road_groups.size():
		return
	
	var group = road_groups[road_index]
	# Bu basit testte anında simülasyon sonucunu reflektiyoruz
	# Gerçek implementasyonda tween ile animasyon yapılacak
	call_deferred("_update_visual_after_simulation")

func _update_visual_after_simulation() -> void:
	# Simülasyon sonrası görsel güncelleme
	# Ev doluluklarını güncelle
	for house in simulation.get_houses():
		house_manager.update_house_fill(house.id, house.filled_cells, house.cells.size())
	
	# Bank gruplerını görselleştir
	_visualize_bank_groups()

func _visualize_bank_groups() -> void:
	# Bank alanını göster (ekran altı veya yan)
	var bank_groups = simulation.get_bank_groups()
	print("Bank grupları: %d" % bank_groups.size())
	for i in range(bank_groups.size()):
		var group = bank_groups[i]
		print("  Bank[%d]: color=%d, count=%d" % [i, group.color_index, group.count])

func _on_house_completed(house_id: int) -> void:
	print("Ev tamamlandı (mantık): %d" % house_id)

func _on_house_completed_visual(house_id: int) -> void:
	print("Ev tamamlandı (görsel): %d" % house_id)

func _on_level_completed() -> void:
	print("=== BÖLÜM TAMAMLANDI! ===")
	_test_running = false

func _on_level_failed() -> void:
	print("=== BÖLÜM BAŞARISIZ! ===")
	_test_running = false

func _on_group_returned_to_bank(group_id: int, remaining: int) -> void:
	print("Grup banka döndü: id=%d, kalan=%d" % [group_id, remaining])