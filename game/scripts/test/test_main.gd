extends Node3D
class_name TestMain

## Colorfolk - M0/M1 Görünüm ve Entegrasyon Testi
## Test sahnesini başlatır ve sistemleri birbirine bağlar.

@onready var road_manager: RoadManager = get_node("RoadManager") as RoadManager
@onready var house_manager: HouseManager = get_node("HouseManager") as HouseManager
@onready var character_mesh: CharacterMultiMesh = get_node("CharacterMultiMesh") as CharacterMultiMesh
var simulation
var level_data
var color_palette
@onready var camera = get_node("Camera3D")

## Test durumu
var _test_running: bool = false
var _current_group_index: int = 0
var _character_id_counter: int = 0

func _ready() -> void:
	_setup_resources()
	_setup_signals()
	_start_test()

func _setup_resources() -> void:
	# Test verisini ve mantık simülasyonunu sahne düğümlerinden bağımsız oluştur.
	simulation = load("res://scripts/core/simulation.gd").new()
	color_palette = load("res://scripts/core/color_palette.gd").new()
	level_data = load("res://scripts/core/level_data.gd").create_test_level()
	
	# Shader materyallerini oluştur
	var char_shader: Shader = load("res://shaders/character_shader.gdshader")
	var char_material = ShaderMaterial.new()
	char_material.shader = char_shader
	character_mesh.character_material = char_material
	
	var house_shader: Shader = load("res://shaders/house_shader.gdshader")
	var faded_mat = ShaderMaterial.new()
	faded_mat.shader = house_shader
	var vibrant_mat = ShaderMaterial.new()
	vibrant_mat.shader = house_shader.duplicate()
	
	house_manager.faded_material = faded_mat
	house_manager.vibrant_material = vibrant_mat
	
	# Placeholder mesh'ler oluştur (gerçek modeller Blender'dan gelecek)
	_create_placeholder_meshes()

func _create_placeholder_meshes() -> void:
	# Karakter placeholder (basit küp + küre)
	var char_mesh = ArrayMesh.new()
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	
	# Basit karakter geometrisi (gövde + baş)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box = BoxMesh.new()
	box.size = Vector3(0.3, 0.5, 0.3)
	var sphere = SphereMesh.new()
	sphere.radius = 0.2
	sphere.height = 0.25
	
	st.append_from(box, 0, Transform3D.IDENTITY)
	st.append_from(sphere, 0, Transform3D.IDENTITY.translated(Vector3(0, 0.35, 0)))
	st.commit(char_mesh)
	
	character_mesh.character_mesh = char_mesh
	character_mesh.max_characters = 32
	character_mesh._setup_multi_mesh()
	
	# Test sahnesi için hafif yol döşemesi.
	road_manager.road_tile_scene = _create_road_placeholder_scene()
	
	# Ev placeholder scene'leri oluştur
	_create_house_placeholder_scenes()

func _create_road_placeholder_scene() -> PackedScene:
	var root = Node3D.new()
	var tile_mesh = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(1.0, 0.12, 1.0)
	tile_mesh.mesh = box
	root.add_child(tile_mesh)
	tile_mesh.owner = root
	var packed = PackedScene.new()
	var error = packed.pack(root)
	root.free()
	if error != OK:
		push_error("Placeholder road scene could not be packed")
	return packed

func _create_house_placeholder_scenes() -> void:
	var shapes = {
		"kulube": Vector2i(1, 1),
		"ikiz_ev": Vector2i(2, 1),
		"sira_ev": Vector2i(3, 1),
		"kose_ev": Vector2i(2, 2),  # L şekli için 2x2 alan
		"konak": Vector2i(2, 2),
	}
	
	for shape_name in shapes:
		var size: Vector2i = shapes[shape_name]
		var root = Node3D.new()
		root.name = shape_name
		
		# Temel ev yapısı
		var mesh = ArrayMesh.new()
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var box = BoxMesh.new()
		box.size = Vector3(size.x, 0.8, size.y)
		st.append_from(box, 0, Transform3D.IDENTITY)
		st.commit(mesh)
		
		var mesh_instance = MeshInstance3D.new()
		mesh_instance.mesh = mesh
		root.add_child(mesh_instance)
		
		# Pencereler (köşelerde küçük küpler)
		var window_positions = _get_window_positions(shape_name, size)
		for i in range(window_positions.size()):
			var wp = window_positions[i]
			var win_mesh = ArrayMesh.new()
			var win_st = SurfaceTool.new()
			win_st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var win_box = BoxMesh.new()
			win_box.size = Vector3(0.15, 0.3, 0.15)
			win_st.append_from(win_box, 0, Transform3D.IDENTITY)
			win_st.commit(win_mesh)
			
			var win_instance = MeshInstance3D.new()
			win_instance.mesh = win_mesh
			win_instance.position = Vector3(wp.x, 0.4, wp.y)
			root.add_child(win_instance)
		
		var packed_scene = PackedScene.new()
		for child in root.get_children():
			child.owner = root
		var pack_error = packed_scene.pack(root)
		if pack_error == OK:
			for color_index in range(8):
				house_manager._house_model_cache["%s_%d" % [shape_name, color_index]] = packed_scene
		else:
			push_error("Placeholder house scene could not be packed: %s" % shape_name)
		root.free()

func _get_window_positions(shape_name: String, size: Vector2i) -> Array[Vector2]:
	var positions: Array[Vector2] = []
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
	print("=== Colorfolk M0/M1 Görünüm ve Entegrasyon Testi ===")
	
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
	print("Test hazır. Otomatik simülasyon başlayacak.")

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
		_visualize_group_on_road(road_groups[i], i)

func _visualize_group_on_road(group: Dictionary, road_index: int) -> void:
	var color = color_palette.get_character_color(group.color_index)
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
		call_deferred("_update_visual_after_simulation")

func _send_bank_group(index: int) -> void:
	var bank_groups = simulation.get_bank_groups()
	if index < bank_groups.size():
		print("Banktan grup gönderiliyor: index=%d, color=%d, count=%d" % [index, bank_groups[index].color_index, bank_groups[index].count])
		simulation.send_bank_group(index)
		call_deferred("_update_visual_after_simulation")

func _send_next_road_group() -> void:
	var road_groups = simulation.get_road_groups()
	if not road_groups.is_empty():
		_send_road_group(0)

func _update_visual_after_simulation() -> void:
	# Simülasyon sonrası görsel güncelleme
	for house in simulation.get_houses():
		house_manager.update_house_fill(house.id, house.filled_cells, house.cells.size())
	
	# Bank gruplerını görselleştir
	_visualize_bank_groups()

func _visualize_bank_groups() -> void:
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