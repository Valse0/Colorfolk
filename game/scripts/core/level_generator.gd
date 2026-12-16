extends RefCounted
class_name LevelGenerator

## Colorfolk - Bölüm Üreticisi
## Procedural level generation for creating solvable puzzles.

const HOUSE_SHAPES = {
	"kulube": [Vector2i(0, 0)],
	"ikiz_ev": [Vector2i(0, 0), Vector2i(1, 0)],
	"sira_ev": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
	"kose_ev": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)],
	"konak": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
}

const SHAPE_CAPACITIES = {
	"kulube": 1,
	"ikiz_ev": 2,
	"sira_ev": 3,
	"kose_ev": 3,
	"konak": 4,
}

const SHAPE_WEIGHTS = {
	"kulube": 30,
	"ikiz_ev": 25,
	"sira_ev": 20,
	"kose_ev": 15,
	"konak": 10,
}

func generate_level(level_index: int, grid_size: Vector2i, color_count: int, bank_slots: int, max_group_size: int):
	var LevelDataClass = load("res://scripts/core/level_data.gd")
	var level = LevelDataClass.new()
	level.level_index = level_index
	level.grid_size = grid_size
	level.color_count = color_count
	level.bank_slots = bank_slots
	level.max_group_size = max_group_size
	
	# Yol oluştur (döngü)
	level.road_path = _generate_road_loop(grid_size)
	
	# Evleri yerleştir
	level.houses = _place_houses(grid_size, color_count, level.road_path)
	
	# Karakter gruplarını oluştur (toplam karakter = toplam ev hücresi)
	var groups = _generate_groups(level.houses, color_count, max_group_size, bank_slots)
	level.initial_groups = groups[0]
	level.upcoming_groups = groups[1]
	
	# Zorluk hedefi
	level.target_win_rate_first_try = _calculate_target_win_rate(level_index)
	
	# Doğrula ve çözülebilirlik testi
	if not level.validate():
		push_error("Generated level failed validation")
	
	return level

func _generate_road_loop(grid_size: Vector2i) -> Array[Vector2i]:
	# Basit çevre yolu (içeride evler için alan bırak)
	var path = []
	var w = grid_size.x
	var h = grid_size.y
	
	# Üst kenar (sol->sağ)
	for x in range(1, w - 1):
		path.append(Vector2i(x, 0))
	# Sağ kenar (üst->alt)
	for y in range(1, h - 1):
		path.append(Vector2i(w - 1, y))
	# Alt kenar (sağ->sol)
	for x in range(w - 2, 0, -1):
		path.append(Vector2i(x, h - 1))
	# Sol kenar (alt->üst)
	for y in range(h - 2, 0, -1):
		path.append(Vector2i(0, y))
	
	return path

func _place_houses(grid_size: Vector2i, color_count: int, road_path: Array[Vector2i]) -> Array[Dictionary]:
	var houses = []
	var occupied = {}  # Set of occupied cells as "x,y" strings
	var house_id = 0
	
	# Yol hücrelerini işaretle
	for cell in road_path:
		occupied["%d,%d" % [cell.x, cell.y]] = true
	
	# Yolun bir hücre içeriğini de işaretle (evlerin yola bitişik olmaması için)
	var road_inner = []
	for cell in road_path:
		# İçeri doğru bir hücre
		var idx = road_path.find(cell)
		var next_idx = (idx + 1) % road_path.size()
		var next_cell = road_path[next_idx]
		var dir = Vector2i(next_cell.x - cell.x, next_cell.y - cell.y)
		# İçeri dik vektör (sağ el kuralı)
		var inward = Vector2i(-dir.y, dir.x)
		var inner_cell = cell + inward
		if inner_cell.x >= 0 and inner_cell.x < grid_size.x and inner_cell.y >= 0 and inner_cell.y < grid_size.y:
			road_inner.append(inner_cell)
	
	for cell in road_inner:
		occupied["%d,%d" % [cell.x, cell.y]] = true
	
	# Rastgele ev yerleştirme denemeleri
	var attempts = 0
	var max_attempts = 1000
	var rng = RandomNumberGenerator.new()
	rng.seed = (int(grid_size.x) << 32) | int(grid_size.y)
	
	while attempts < max_attempts:
		attempts += 1
		
		# Boş bir hücre bul
		var empty_cells = []
		for x in range(grid_size.x):
			for y in range(grid_size.y):
				if not occupied.has("%d,%d" % [x, y]):
					empty_cells.append(Vector2i(x, y))
		
		if empty_cells.is_empty():
			break
		
		var start_cell = rng.choose_array(empty_cells)
		
		# Rastgele şekil seç (ağırlıklı)
		var shape_name = _choose_weighted_shape(rng)
		var shape_cells = HOUSE_SHAPES[shape_name]
		var capacity = SHAPE_CAPACITIES[shape_name]
		
		# Tüm rotasyonları dene
		var rotations = [0, 1, 2, 3]
		rng.shuffle(rotations)
		
		var placed = false
		for rot in rotations:
			var rotated_cells = _rotate_shape(shape_cells, rot, start_cell)
			
			# Geçerli mi kontrol et
			var valid = true
			for cell in rotated_cells:
				if cell.x < 0 or cell.x >= grid_size.x or cell.y < 0 or cell.y >= grid_size.y:
					valid = false
					break
				if occupied.has("%d,%d" % [cell.x, cell.y]):
					valid = false
					break
			
			if valid:
				# Yerleştir
				var color_index = rng.randi_range(0, color_count - 1)
				var house = {
					"id": house_id,
					"cells": rotated_cells,
					"color_index": color_index,
					"shape_type": shape_name,
				}
				houses.append(house)
				house_id += 1
				
				for cell in rotated_cells:
					occupied["%d,%d" % [cell.x, cell.y]] = true
				
				placed = true
				break
		
		if not placed:
			# Bu hücreye hiçbir ev sığmıyor, işaretle
			occupied["%d,%d" % [start_cell.x, start_cell.y]] = true
	
	# En az 3-5 ev olmalı
	if houses.size() < 3:
		# Fallback: basit yerleştirme
		return _fallback_house_placement(grid_size, color_count, road_path)
	
	return houses

func _rotate_shape(cells: Array[Vector2i], rotation: int, origin: Vector2i) -> Array[Vector2i]:
	var result = []
	for cell in cells:
		var rel = cell
		# 90 derece rotasyon: (x, y) -> (-y, x)
		for _i in range(rotation):
			rel = Vector2i(-rel.y, rel.x)
		result.append(origin + rel)
	return result

func _choose_weighted_shape(rng: RandomNumberGenerator) -> String:
	var total = 0
	for weight in SHAPE_WEIGHTS.values():
		total += weight
	
	var pick = rng.randi_range(1, total)
	var cumulative = 0
	for shape in SHAPE_WEIGHTS:
		var weight = SHAPE_WEIGHTS[shape]
		cumulative += weight
		if pick <= cumulative:
			return shape
	return "kulube"

func _generate_groups(houses: Array[Dictionary], color_count: int, max_group_size: int, bank_slots: int) -> Array[Dictionary]:
	# Renk başına toplam karakter sayısını hesapla
	var color_totals = {}
	for i in range(color_count):
		color_totals[i] = 0
	
	for house in houses:
		color_totals[house.color_index] += house.cells.size()
	
	# Gruplar oluştur (her grup 2-max_group_size arası)
	var all_groups = []
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	
	for color_idx in range(color_count):
		var remaining = color_totals[color_idx]
		while remaining > 0:
			var group_size = min(rng.randi_range(2, max_group_size), remaining)
			all_groups.append({"color_index": color_idx, "count": group_size})
			remaining -= group_size
	
	# Grupları karıştır
	rng.shuffle(all_groups)
	
	# İlk 3 grup yolda, kalanlar upcoming
	var initial = all_groups.slice(0, min(3, all_groups.size()))
	var upcoming = all_groups.slice(min(3, all_groups.size()))
	
	return [initial, upcoming]

func _calculate_target_win_rate(level_index: int) -> float:
	if level_index < 3:
		return 0.9
	elif level_index < 10:
		return 0.6
	else:
		return 0.35

func _fallback_house_placement(grid_size: Vector2i, color_count: int, road_path: Array[Vector2i]) -> Array[Dictionary]:
	# Basit garantili yerleştirme
	var houses = []
	var occupied = {}
	
	for cell in road_path:
		occupied["%d,%d" % [cell.x, cell.y]] = true
	
	# İç alana basit evler yerleştir
	var inner_positions = [
		Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 3),
		Vector2i(4, 2), Vector2i(4, 3), Vector2i(2, 4), Vector2i(3, 4),
	]
	
	var shapes = ["kulube", "ikiz_ev", "sira_ev", "kose_ev", "konak"]
	var shape_idx = 0
	var house_id = 0
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	
	for pos in inner_positions:
		if shape_idx >= shapes.size():
			break
		
		var shape = shapes[shape_idx]
		var cells = HOUSE_SHAPES[shape]
		var world_cells = []
		var valid = true
		
		for cell in cells:
			var wc = pos + cell
			if wc.x >= grid_size.x or wc.y >= grid_size.y or occupied.has("%d,%d" % [wc.x, wc.y]):
				valid = false
				break
			world_cells.append(wc)
		
		if valid:
			for wc in world_cells:
				occupied["%d,%d" % [wc.x, wc.y]] = true
			
			houses.append({
				"id": house_id,
				"cells": world_cells,
				"color_index": rng.randi_range(0, color_count - 1),
				"shape_type": shape,
			})
			house_id += 1
			shape_idx += 1
	
	return houses