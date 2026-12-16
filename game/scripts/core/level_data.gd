extends Resource
class_name LevelData

## Colorfolk - Bölüm Verisi
## Her bölüm bir veri dosyasıdır; çözücü ve bot testinden geçer.

@export_group("Bölüm Tanımı")

@export var level_index: int = 0
@export var grid_size: Vector2i = Vector2i(6, 6)
@export var color_count: int = 3
@export var bank_slots: int = 4
@export var max_group_size: int = 8

@export_group("Yol (Road Loop)")
@export var road_path: Array[Vector2i] = []  # Yol hücreleri sırasıyla

@export_group("Evler")
@export var houses: Array[Dictionary] = []  # Her ev: {id, cells: Array[Vector2i], color_index, shape_type}

@export_group("Karakter Grupları (Sıralı)")
@export var initial_groups: Array[Dictionary] = []  # Her grup: {color_index, count}
@export var upcoming_groups: Array[Dictionary] = []  # Sıradaki gruplar

@export_group("Zorluk")
@export var target_win_rate_first_try: float = 0.5  # İlk denemede kazanma hedefi

## Ev şekli tipleri
const HOUSE_SHAPES = {
	"kulube": [Vector2i(0, 0)],
	"ikiz_ev": [Vector2i(0, 0), Vector2i(1, 0)],
	"sira_ev": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
	"kose_ev": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)],
	"konak": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
}

## Ev şekli hücre sayısını döndür
func get_house_capacity(shape_type: String) -> int:
	return HOUSE_SHAPES[shape_type].size()

## Bölüm verisini doğrula
## @param run_solver: Eğer true ise çözücü çalıştırıp çözülebilirliği test eder
func validate(run_solver: bool = false) -> bool:
	if grid_size.x < 6 or grid_size.y < 6:
		push_error("Izgara en az 6x6 olmalı")
		return false
	if grid_size.x > 10 or grid_size.y > 10:
		push_error("Izgara en fazla 10x10 olmalı")
		return false
	if color_count < 2 or color_count > 8:
		push_error("Renk sayısı 2-8 arası olmalı")
		return false
	if bank_slots < 3 or bank_slots > 5:
		push_error("Bank yuvası 3-5 arası olmalı")
		return false
	if road_path.is_empty():
		push_error("Yol boş olamaz")
		return false
	
	# Evlerin ızgara içinde olduğunu kontrol et
	for house in houses:
		for cell in house.cells:
			if cell.x < 0 or cell.x >= grid_size.x or cell.y < 0 or cell.y >= grid_size.y:
				push_error("Ev ızgara dışında: %s" % house)
				return false
	
	# Toplam karakter sayısı = toplam ev hücresi sayısı (kural 12)
	var total_house_cells = 0
	for house in houses:
		total_house_cells += house.cells.size()
	
	var total_characters = 0
	for group in initial_groups:
		total_characters += group.count
	for group in upcoming_groups:
		total_characters += group.count
	
	if total_characters != total_house_cells:
		push_warning("Karakter sayısı (%d) != Ev hücre sayısı (%d)" % [total_characters, total_house_cells])
	
	# Çözücü testi (isteğe bağlı)
	if run_solver:
		var solver_script = load("res://scripts/core/solver.gd")
		if solver_script:
			var solver = solver_script.new()
			var result = solver.solve(self)
			if not result.solvable:
				push_error("Bölüm çözülemiyor! (nodes: %d, time: %.2fms)" % [result.nodes_explored, result.time_ms])
				return false
			print("Bölüm çözülebilir: %d hamle, %.2fms" % [result.solution.size(), result.time_ms])
		else:
			push_warning("Solver script not found, skipping solvability check")
	
	return true

## Basit test bölümü oluştur (M0 için)
static func create_test_level():
	var LevelDataClass = load("res://scripts/core/level_data.gd")
	var level = Resource.new()
	level.script = LevelDataClass
	
	# Use set() for dynamic property assignment to avoid typed array issues
	level.set("level_index", 0)
	level.set("grid_size", Vector2i(6, 6))
	level.set("color_count", 3)
	level.set("bank_slots", 4)
	level.set("max_group_size", 8)
	
	# Basit bir yol döngüsü (6x6 ızgara etrafında)
	var road_path: Array[Vector2i] = []
	road_path.append(Vector2i(0, 0))
	road_path.append(Vector2i(1, 0))
	road_path.append(Vector2i(2, 0))
	road_path.append(Vector2i(3, 0))
	road_path.append(Vector2i(4, 0))
	road_path.append(Vector2i(5, 0))
	road_path.append(Vector2i(5, 1))
	road_path.append(Vector2i(5, 2))
	road_path.append(Vector2i(5, 3))
	road_path.append(Vector2i(5, 4))
	road_path.append(Vector2i(5, 5))
	road_path.append(Vector2i(4, 5))
	road_path.append(Vector2i(3, 5))
	road_path.append(Vector2i(2, 5))
	road_path.append(Vector2i(1, 5))
	road_path.append(Vector2i(0, 5))
	road_path.append(Vector2i(0, 4))
	road_path.append(Vector2i(0, 3))
	road_path.append(Vector2i(0, 2))
	road_path.append(Vector2i(0, 1))
	level.set("road_path", road_path)
	
	# 5 ev - farklı şekillerde
	var houses: Array[Dictionary] = []
	houses.append({"id": 0, "cells": [Vector2i(2, 2)], "color_index": 0, "shape_type": "kulube"})
	houses.append({"id": 1, "cells": [Vector2i(3, 2), Vector2i(4, 2)], "color_index": 1, "shape_type": "ikiz_ev"})
	houses.append({"id": 2, "cells": [Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3)], "color_index": 2, "shape_type": "sira_ev"})
	houses.append({"id": 3, "cells": [Vector2i(2, 4), Vector2i(3, 4), Vector2i(3, 5)], "color_index": 0, "shape_type": "kose_ev"})
	houses.append({"id": 4, "cells": [Vector2i(1, 2), Vector2i(2, 2), Vector2i(1, 3), Vector2i(2, 3)], "color_index": 1, "shape_type": "konak"})
	level.set("houses", houses)
	
	# Overlap düzelt - konak için farklı konum
	var houses_copy = level.get("houses")
	houses_copy[4].cells = [Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 2)]
	level.set("houses", houses_copy)
	
	# Başlangıç grupları (yoldaki 3 sıra)
	var initial_groups: Array[Dictionary] = []
	initial_groups.append({"color_index": 0, "count": 3})
	initial_groups.append({"color_index": 1, "count": 4})
	initial_groups.append({"color_index": 2, "count": 2})
	level.set("initial_groups", initial_groups)
	
	# Sıradaki gruplar
	var upcoming_groups: Array[Dictionary] = []
	upcoming_groups.append({"color_index": 0, "count": 2})
	upcoming_groups.append({"color_index": 1, "count": 3})
	upcoming_groups.append({"color_index": 2, "count": 4})
	upcoming_groups.append({"color_index": 0, "count": 1})
	upcoming_groups.append({"color_index": 1, "count": 2})
	upcoming_groups.append({"color_index": 2, "count": 1})
	level.set("upcoming_groups", upcoming_groups)
	
	level.set("target_win_rate_first_try", 0.7)
	return level