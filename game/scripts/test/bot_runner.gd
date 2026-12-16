extends RefCounted

## Colorfolk - Bot Runner
## Tek bir bot için test koşar, metrikleri toplar

class_name BotRunner

@export_group("Bot Configuration")
@export var strategy_type: int = 3  # BotStrategies.StrategyType (0=Random, 1=Greedy, 2=Solver, 3=Heuristic)
@export var max_steps_per_game: int = 200  # Güvenlik sınırı: oyun başına max adım
@export var solver_lookahead_depth: int = 3  # SolverBot için lookahead derinliği

@export_group("Metrics Collection")
@export var collect_detailed_metrics: bool = true
@export var track_bank_usage_per_step: bool = true
@export var track_move_sequence: bool = true

## Sinyaller
signal game_started(level_index: int, run_index: int)
signal game_step_completed(step_data: Dictionary)
signal game_completed(result: Dictionary)
signal game_failed(reason: String)

## İç state
var _simulation
var _level_data
var _strategy_func
var _rng

## Çalışma zamanı metrikleri
var _current_run_metrics: Dictionary = {}
var _step_count: int = 0
var _max_bank_usage: int = 0
var _move_sequence: Array[Dictionary] = []
var _bank_usage_history: Array[int] = []
var _start_time: float = 0.0


func _init() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.randomize()


## Ana fonksiyon: Tek bir level'ı belirli sayıda kez oyna
func run_level(level: Resource, runs: int = 1, strategy_override: int = -1) -> Array[Dictionary]:
	var results = []
	
	for run_idx in range(runs):
		var result = _run_single_game(level, run_idx, strategy_override)
		results.append(result)
	
	return results


## Tek oyun koştur
func _run_single_game(level: Resource, run_index: int, strategy_override: int) -> Dictionary:
	_level_data = level
	var SimClass = load("res://scripts/core/simulation.gd")
	_simulation = SimClass.new()
	_simulation.initialize(_level_data)
	
	# Strateji seç
	var strat_type = strategy_override if strategy_override >= 0 else strategy_type
	var BotStrategiesClass = load("res://scripts/test/bot_strategies.gd")
	_strategy_func = BotStrategiesClass.get_strategy(BotStrategiesClass.StrategyType(strat_type))
	
	# Metrikleri sıfırla
	_step_count = 0
	_max_bank_usage = 0
	_move_sequence.clear()
	_bank_usage_history.clear()
	_start_time = Time.get_ticks_msec() / 1000.0
	
	game_started.emit(level.level_index, run_index)
	
	# Oyun döngüsü
	var game_result = _play_game_loop()
	
	var end_time = Time.get_ticks_msec() / 1000.0
	game_result.duration_seconds = end_time - _start_time
	game_result.run_index = run_index
	game_result.level_index = level.level_index
	game_result.strategy = BotStrategiesClass.get_strategy_name(BotStrategiesClass.StrategyType(strat_type))
	game_result.max_bank_usage = _max_bank_usage
	game_result.total_moves = _step_count
	game_result.move_sequence = _move_sequence.duplicate() if track_move_sequence else []
	game_result.bank_usage_history = _bank_usage_history.duplicate() if track_bank_usage_per_step else []
	
	game_completed.emit(game_result)
	return game_result


## Oyun döngüsü - bot hamleleri yapar
func _play_game_loop() -> Dictionary:
	while _step_count < max_steps_per_game:
		_step_count += 1
		
		# Mevcut durum
		var road_groups = _simulation.get_road_groups()
		var bank_groups = _simulation.get_bank_groups()
		var houses = _simulation.get_houses()
		
		# Bank kullanımını takip
		var current_bank_usage = bank_groups.size()
		_max_bank_usage = max(_max_bank_usage, current_bank_usage)
		_bank_usage_history.append(current_bank_usage)
		
		# Kazanma kontrolü
		var all_completed = true
		for house in houses:
			if not house.completed:
				all_completed = false
				break
		
		if all_completed:
			return _create_result(true, "win", "All houses completed")
		
		# Kaybetme kontrolü (simülasyon kendi içinde yapar ama biz de kontrol edelim)
		if road_groups.is_empty() and bank_groups.size() >= _level_data.bank_slots:
			var any_can_place = false
			for group in bank_groups:
				if _can_group_place_any(group, houses):
					any_can_place = true
					break
			if not any_can_place:
				return _create_result(false, "loss", "Bank full, no groups can place, road empty")
		
		# Stratejiden hamle al
		var decision
		
		# SolverBot özel parametre gerektirir
		if strategy_type == 2:
			decision = _strategy_func.call(_simulation, solver_lookahead_depth)
		else:
			decision = _strategy_func.call(_simulation)
		
		# Hamleyi uygula
		var success = false
		var move_data = {
			"step": _step_count,
			"action_type": decision.action_type,
			"index": decision.index,
			"score": decision.score,
			"reasoning": decision.reasoning,
			"road_groups_before": road_groups.size(),
			"bank_groups_before": bank_groups.size(),
		}
		
		if decision.action_type == "road":
			success = _simulation.send_group(decision.index)
		elif decision.action_type == "bank":
			success = _simulation.send_bank_group(decision.index)
		
		move_data["success"] = success
		
		# Hamle sonrası durum
		var road_after = _simulation.get_road_groups()
		var bank_after = _simulation.get_bank_groups()
		move_data["road_groups_after"] = road_after.size()
		move_data["bank_groups_after"] = bank_after.size()
		
		# Yerleştirilen karakterleri hesapla
		var placed_this_move = 0
		var houses_completed_this_move = 0
		for house in _simulation.get_houses():
			if house.completed and not _was_house_completed_before(house, houses):
				houses_completed_this_move += 1
		
		move_data["houses_completed_this_move"] = houses_completed_this_move
		_move_sequence.append(move_data)
		
		if not success:
			return _create_result(false, "loss", "Invalid move: %s %d" % [decision.action_type, decision.index])
		
		game_step_completed.emit(move_data)
		
		# Simülasyon sinyalleriyle kazanma/kaybetme kontrolü de yapılır
		# Ama biz de yukarıda kontrol ettik
	
	# Max step aşıldı
	return _create_result(false, "timeout", "Max steps (%d) reached" % max_steps_per_game)


func _was_house_completed_before(house: Dictionary, previous_houses: Array[Dictionary]) -> bool:
	for ph in previous_houses:
		if ph.id == house.id:
			return ph.completed
	return false


func _can_group_place_any(group: Dictionary, houses: Array[Dictionary]) -> bool:
	var color_index = group.color_index
	for house in houses:
		if house.color_index == color_index and not house.completed:
			var space_left = house.cells.size() - house.filled_cells
			if space_left > 0:
				return true
	return false


func _create_result(won: bool, end_reason: String, detail: String) -> Dictionary:
	var houses = _simulation.get_houses()
	var total_houses = houses.size()
	var completed_houses = 0
	var total_cells = 0
	var filled_cells = 0
	
	for house in houses:
		total_cells += house.cells.size()
		filled_cells += house.filled_cells
		if house.completed:
			completed_houses += 1
	
	var completion_ratio = filled_cells / total_cells if total_cells > 0 else 0.0
	
	# Yıldız hesapla (Kural 13: bank kullanımı)
	var stars = _calculate_stars(_max_bank_usage, _level_data.bank_slots)
	
	return {
		"won": won,
		"end_reason": end_reason,
		"detail": detail,
		"completed_houses": completed_houses,
		"total_houses": total_houses,
		"total_cells": total_cells,
		"filled_cells": filled_cells,
		"completion_ratio": completion_ratio,
		"stars": stars,
		"max_bank_usage": _max_bank_usage,
		"bank_slots": _level_data.bank_slots,
		"bank_usage_ratio": _max_bank_usage / _level_data.bank_slots if _level_data.bank_slots > 0 else 0.0,
	}


## Yıldız hesapla (Kural 13)
## 3 yıldız: Bank kullanımı <= 1
## 2 yıldız: Bank kullanımı <= bank_slots / 2
## 1 yıldız: Kazanıldı ama bank çok kullanıldı
func _calculate_stars(max_bank_used: int, bank_slots: int) -> int:
	if max_bank_used <= 1:
		return 3
	elif max_bank_used <= max(2, int(bank_slots / 2)):
		return 2
	else:
		return 1


## Çalıştırma sırasında strateji değiştir (A/B testi için)
func set_strategy(new_strategy_type: int) -> void:
	strategy_type = new_strategy_type
	var BotStrategiesClass = load("res://scripts/test/bot_strategies.gd")
	_strategy_func = BotStrategiesClass.get_strategy(BotStrategiesClass.BotStrategyType(new_strategy_type))


## Mevcut metrikleri al (canlı izleme için)
func get_current_metrics() -> Dictionary:
	return {
		"step_count": _step_count,
		"max_bank_usage": _max_bank_usage,
		"current_bank_usage": _simulation.get_bank_groups().size() if _simulation else 0,
		"road_groups": _simulation.get_road_groups().size() if _simulation else 0,
		"move_sequence_length": _move_sequence.size(),
	}