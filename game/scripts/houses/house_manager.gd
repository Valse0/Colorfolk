extends Node3D
class_name HouseManager

## Colorfolk - Ev Yöneticisi (Görsel)
## Evleri yerleştirir, renk geçişlerini ve tamamlama animasyonlarını yönetir.

signal house_completed_visual(house_id: int)

@export var faded_material: ShaderMaterial
@export var vibrant_material: ShaderMaterial

var _houses: Dictionary = {}  # house_id -> {node, data, state}
var _level_data: LevelData
var _house_model_cache: Dictionary = {}  # "shape_color" -> PackedScene

func _ready() -> void:
	pass

func setup_level(level_data: LevelData) -> void:
	_level_data = level_data
	clear_all()
	
	# Pre-load house models
	_load_house_models()
	
	for house_data in level_data.houses:
		create_house(house_data)

func _load_house_models() -> void:
	# Load all house models from assets folder
	# Format: house_{shape}_color{color_index}.glb
	var shapes = ["kulube", "ikiz_ev", "sira_ev", "kose_ev", "konak"]
	var colors = 8  # 0-7
	
	for shape in shapes:
		for color_idx in range(colors):
			var path = "res://assets/models/houses/house_%s_color%d.glb" % [shape, color_idx]
			var scene = load(path)
			if scene:
				_house_model_cache["%s_%d" % [shape, color_idx]] = scene
			else:
				# Try faded version as fallback
				var faded_path = "res://assets/models/houses/house_%s_faded.glb" % [shape]
				var faded_scene = load(faded_path)
				if faded_scene:
					_house_model_cache["%s_%d" % [shape, color_idx]] = faded_scene
				else:
					push_warning("Could not load house model: %s or %s" % [path, faded_path])
	
	print("Loaded %d house models" % _house_model_cache.size())

func create_house(house_data: Dictionary) -> void:
	var shape_type = house_data.shape_type
	var color_index = house_data.color_index
	var cache_key = "%s_%d" % [shape_type, color_index]
	var scene = _house_model_cache.get(cache_key)
	
	if not scene:
		push_error("House model not found for shape: %s, color: %d" % [shape_type, color_index])
		return
	
	var house_node = scene.instantiate()
	house_node.name = "House_%d" % house_data.id
	
	# Pozisyon hesapla (ev hücrelerinin ortalaması)
	var center = Vector3(0, 0, 0)
	for cell in house_data.cells:
		center += Vector3(cell.x, 0, cell.y)
	center /= house_data.cells.size()
	
	# Grid merkezini ortala
	var grid_center = Vector3(_level_data.grid_size.x * 0.5 - 0.5, 0, _level_data.grid_size.y * 0.5 - 0.5)
	center -= grid_center
	
	house_node.position = center
	add_child(house_node)
	
	# Materyalleri ayarla (soluk başlangıç - shader progress ile kontrol)
	_setup_house_materials(house_node, color_index)
	
	_houses[house_data.id] = {
		"node": house_node,
		"data": house_data,
		"state": "faded",  # faded, filling, completed
		"filled_cells": 0,
		"target_filled": 0,
		"fill_progress": 0.0,
	}

func _setup_house_materials(house_node: Node3D, color_index: int) -> void:
	# ColorPalette'ten renkleri al
	var palette = get_parent().get("color_palette")
	if not palette:
		return
	
	var roof_color = palette.get_roof_color(color_index)
	var window_color = palette.get_window_lit_color(color_index)
	var faded_color = palette.get_faded_color(color_index)
	
	# Tüm MeshInstance3D'leri bul ve materyal ayarla
	for child in house_node.get_children():
		if child is MeshInstance3D:
			var mat = faded_material.duplicate()
			mat.set_shader_parameter("roof_color", roof_color)
			mat.set_shader_parameter("window_color", faded_color)  # Başlangıçta soluk
			mat.set_shader_parameter("progress", 0.0)
			child.material_override = mat
		elif child is Node3D:
			# Alt node'larda da ara
			_setup_materials_recursive(child, roof_color, faded_color, 0.0)

func _setup_materials_recursive(node: Node3D, roof_color: Color, window_color: Color, progress: float) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mat = faded_material.duplicate()
			mat.set_shader_parameter("roof_color", roof_color)
			mat.set_shader_parameter("window_color", window_color)
			mat.set_shader_parameter("progress", progress)
			child.material_override = mat
		elif child is Node3D:
			_setup_materials_recursive(child, roof_color, window_color, progress)

## Ev doluluk güncelle
func update_house_fill(house_id: int, filled_count: int, total_capacity: int) -> void:
	if not _houses.has(house_id):
		return
	
	var house = _houses[house_id]
	house.filled_cells = filled_count
	house.target_filled = filled_count
	
	if filled_count >= total_capacity and house.state != "completed":
		house.state = "completed"
		_start_completion_animation(house_id)
	elif filled_count > 0 and house.state == "faded":
		house.state = "filling"
		_update_fill_progress(house_id, filled_count / total_capacity)

## Doluluk ilerlemesini görselleştir
func _update_fill_progress(house_id: int, progress: float) -> void:
	var house = _houses[house_id]
	house.fill_progress = progress
	
	# Pencereleri progressive olarak yak
	for child in house.node.get_children():
		if child is MeshInstance3D and child.material_override:
			var mat = child.material_override
			if mat is ShaderMaterial:
				mat.set_shader_parameter("progress", progress)

## Tamamlama animasyonu başlat (Kural: ev bir kez zıplar, kemer açılır)
func _start_completion_animation(house_id: int) -> void:
	var house = _houses[house_id]
	var node = house.node
	
	# Zıplama animasyonu (Tween ile)
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Zıplama: yukarı sonra aşağı (colorfolk-hareket: TRANS_SPRING/EASE_OUT)
	tween.tween_property(node, "position:y", node.position.y + 0.3, 0.3).set_trans(Tween.TRANS_SPRING).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "position:y", node.position.y, 0.4).set_trans(Tween.TRANS_SPRING).set_ease(Tween.EASE_OUT)
	
	# Kemer açılma / canlanma: materyal geçişi
	for child in node.get_children():
		if child is MeshInstance3D and child.material_override:
			var mat = child.material_override
			if mat is ShaderMaterial:
				tween.tween_property(mat, "shader_parameter/progress", 1.0, 0.5).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
				# Pencere ışıklarını yak
				var palette = get_tree().current_scene.get_node_or_null("ColorPalette")
				if palette:
					var window_lit = palette.get_window_lit_color(house.data.color_index)
					tween.tween_property(mat, "shader_parameter/window_color", window_lit, 0.5).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	
	# Tamamlandığında sinyal ver
	tween.finished.connect(_on_completion_animation_finished.bind(house_id))

func _on_completion_animation_finished(house_id: int) -> void:
	house_completed_visual.emit(house_id)

## Ev temizle
func clear_all() -> void:
	for house in _houses.values():
		if house.node and house.node.is_inside_tree():
			house.node.queue_free()
	_houses.clear()

## Ev node'unu al
func get_house_node(house_id: int) -> Node3D:
	if _houses.has(house_id):
		return _houses[house_id].node
	return null