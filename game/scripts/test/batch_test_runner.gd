extends RefCounted

## Colorfolk - Batch Test Runner
## Birden fazla level ve strateji üzerinde toplu test koşturur
## JSON/CSV rapor üretir

class_name BatchTestRunner

@export_group("Test Configuration")
@export var levels_to_test: Array[Resource] = []  # Test edilecek leveller
@export var strategies_to_test: Array[int] = [0, 1, 2, 3]  # BotStrategies.StrategyType
@export var runs_per_level_per_strategy: int = 10  # Her level+strateji kombinasyonu için koşma sayısı
@export var max_steps_per_game: int = 200
@export var solver_lookahead_depth: int = 3

@export_group("Level Generation (if no levels provided)")
@export var generate_levels: bool = false
@export var num_generated_levels: int = 20
@export var gen_grid_size: Vector2i = Vector2i(6, 6)
@export var gen_color_count: int = 3
@export var gen_bank_slots: int = 4
@export var gen_max_group_size: int = 8

@export_group("Output")
@export var output_directory: String = "user://test_results/"
@export var save_json_report: bool = true
@export var save_csv_report: bool = true
@export var save_summary_report: bool = true

@export_group("Progress")
@export var print_progress: bool = true
@export var progress_interval: int = 1  # Her N testte bir yazdır

## Sinyaller
signal test_started(total_tests: int)
signal test_progress(completed: int, total: int, current_test: String)
signal test_completed(results: Dictionary)
signal level_tested(level_index: int, strategy: String, result: Dictionary)
signal all_tests_completed(final_report: Dictionary)

## İç state
var _bot_runner
var _level_generator
var _results: Dictionary = {}
var _test_count: int = 0
var _completed_tests: int = 0
var _start_time: float = 0.0


func _init() -> void:
	var BotRunnerClass = load("res://scripts/test/bot_runner.gd")
	_bot_runner = BotRunnerClass.new()
	_bot_runner.max_steps_per_game = max_steps_per_game
	_bot_runner.solver_lookahead_depth = solver_lookahead_depth
	
	var LevelGeneratorClass = load("res://scripts/core/level_generator.gd")
	_level_generator = LevelGeneratorClass.new()
	
	# Çıktı dizinini oluştur
	var dir = DirAccess.open(output_directory)
	if not dir:
		DirAccess.make_dir_recursive_absolute(output_directory)


## Ana fonksiyon: Tüm testleri koştur
func run_all_tests(levels_override: Array = [], strategies_override: Array = []) -> Dictionary:
	_start_time = Time.get_ticks_msec() / 1000.0
	_results = {}
	_completed_tests = 0
	
	# Levellerı hazırla
	var levels = levels_override if levels_override.size() > 0 else _prepare_levels()
	if levels.is_empty():
		push_error("No levels to test!")
		return _create_final_report()
	
	# Stratejileri belirle
	var strategies = strategies_override if strategies_override.size() > 0 else strategies_to_test
	
	# Toplam test sayısını hesapla
	_test_count = levels.size() * strategies.size() * runs_per_level_per_strategy
	test_started.emit(_test_count)
	
	if print_progress:
		print("=== Batch Test Started ===")
		print("Levels: %d, Strategies: %d, Runs per combo: %d" % [
			levels.size(), strategies.size(), runs_per_level_per_strategy
		])
		print("Total tests: %d" % _test_count)
		print("")
	
	# Her level için
	for level in levels:
		_results[str(level.level_index)] = {}
		
		# Her strateji için
		for strategy_type in strategies:
			var BotStrategiesClass = load("res://scripts/test/bot_strategies.gd")
			var strat_name = BotStrategiesClass.get_strategy_name(strategy_type)
			_results[str(level.level_index)][strat_name] = {
				"runs": [],
				"summary": {}
			}
			
			# Her koşma için
			for run_idx in range(runs_per_level_per_strategy):
				_completed_tests += 1
				
				if print_progress and _completed_tests % progress_interval == 0:
					var pct = (_completed_tests / _test_count) * 100.0
					print("Progress: %d/%d (%.1f%%) - Level %d, %s, Run %d" % [
						_completed_tests, _test_count, pct, level.level_index, strat_name, run_idx
					])
				
				test_progress.emit(_completed_tests, _test_count, "Level %d, %s, Run %d" % [level.level_index, strat_name, run_idx])
				
				# Bot runner'ı yapılandır ve koştur
				_bot_runner.max_steps_per_game = max_steps_per_game
				_bot_runner.solver_lookahead_depth = solver_lookahead_depth
				
				var run_results = _bot_runner.run_level(level, 1, strategy_type)
				var run_result = run_results[0] if run_results.size() > 0 else {}
				
				run_result.run_index = run_idx
				run_result.strategy = strat_name
				run_result.level_index = level.level_index
				
				_results[str(level.level_index)][strat_name]["runs"].append(run_result)
				level_tested.emit(level.level_index, strat_name, run_result)
	
	# Özet hesapla
	_calculate_summaries()
	
	# Raporları kaydet
	_save_reports()
	
	var final_report = _create_final_report()
	all_tests_completed.emit(final_report)
	test_completed.emit(final_report)
	
	if print_progress:
		var elapsed = Time.get_ticks_msec() / 1000.0 - _start_time
		print("")
		print("=== Batch Test Completed in %.2fs ===" % elapsed)
		print(_format_summary(final_report))
	
	return final_report


## Levellerı hazırla (mevcut veya üret)
func _prepare_levels() -> Array[Resource]:
	var levels = []
	
	# Mevcut levelleri kullan
	for level in levels_to_test:
		if level:
			levels.append(level)
	
	# Eğer level yoksa veya üretim istenirse
	if generate_levels or levels.is_empty():
		if print_progress:
			print("Generating %d levels..." % num_generated_levels)
		
		for i in range(num_generated_levels):
			var level = _level_generator.generate_level(
				i,
				gen_grid_size,
				gen_color_count,
				gen_bank_slots,
				gen_max_group_size
			)
			levels.append(level)
		
		if print_progress:
			print("Generated %d levels" % levels.size())
	
	return levels


## Her level+strateji için özet istatistik hesapla
func _calculate_summaries() -> void:
	for level_key in _results:
		for strat_key in _results[level_key]:
			var runs = _results[level_key][strat_key]["runs"]
			if runs.is_empty():
				continue
			
			var total_runs = runs.size()
			var wins = 0
			var total_moves = 0
			var total_duration = 0.0
			var total_max_bank = 0
			var total_stars = 0
			var total_completion_ratio = 0.0
			var end_reasons = {}
			
			for run in runs:
				if run["won"]:
					wins += 1
				total_moves += run["total_moves"]
				total_duration += run["duration_seconds"]
				total_max_bank += run["max_bank_usage"]
				total_stars += run["stars"]
				total_completion_ratio += run["completion_ratio"]
				
				var reason = run["end_reason"]
				end_reasons[reason] = end_reasons.get(reason, 0) + 1
			
			_results[level_key][strat_key]["summary"] = {
				"total_runs": total_runs,
				"wins": wins,
				"losses": total_runs - wins,
				"win_rate": wins / total_runs if total_runs > 0 else 0.0,
				"avg_moves": total_moves / total_runs if total_runs > 0 else 0.0,
				"avg_duration": total_duration / total_runs if total_runs > 0 else 0.0,
				"avg_max_bank_usage": total_max_bank / total_runs if total_runs > 0 else 0.0,
				"avg_stars": total_stars / total_runs if total_runs > 0 else 0.0,
				"avg_completion_ratio": total_completion_ratio / total_runs if total_runs > 0 else 0.0,
				"end_reasons": end_reasons,
			}


## Raporları kaydet
func _save_reports() -> void:
	var timestamp = Time.get_datetime_string_from_system(false).replace(":", "-").replace(" ", "_")
	var base_name = "batch_test_%s" % timestamp
	
	if save_json_report:
		_save_json_report(base_name)
	
	if save_csv_report:
		_save_csv_report(base_name)
	
	if save_summary_report:
		_save_summary_report(base_name)


## JSON raporu kaydet
func _save_json_report(base_name: String) -> void:
	var file_path = "%s%s.json" % [output_directory, base_name]
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	
	if not file:
		push_error("Could not open JSON file for writing: %s" % file_path)
		return
	
	var json_data = {
		"metadata": {
			"timestamp": Time.get_datetime_string_from_system(),
			"total_levels_tested": _results.size(),
			"strategies_tested": strategies_to_test.size(),
			"runs_per_combo": runs_per_level_per_strategy,
			"total_tests": _test_count,
			"duration_seconds": Time.get_ticks_msec() / 1000.0 - _start_time,
		},
		"results": _results,
	}
	
	file.store_string(JSON.stringify(json_data, "\t"))
	file.close()
	
	if print_progress:
		print("JSON report saved: %s" % file_path)


## CSV raporu kaydet (analiz için)
func _save_csv_report(base_name: String) -> void:
	var file_path = "%s%s.csv" % [output_directory, base_name]
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	
	if not file:
		push_error("Could not open CSV file for writing: %s" % file_path)
		return
	
	# Header
	var header = "level_index,strategy,run_index,won,end_reason,total_moves,duration_seconds,max_bank_usage,bank_slots,bank_usage_ratio,stars,completed_houses,total_houses,completion_ratio,detail"
	file.store_line(header)
	
	# Data rows
	for level_key in _results:
		for strat_key in _results[level_key]:
			var runs = _results[level_key][strat_key]["runs"]
			for run in runs:
				var row = "%d,%s,%d,%s,%s,%d,%.3f,%d,%d,%.3f,%d,%d,%d,%.3f,%s" % [
					run["level_index"],
					run["strategy"],
					run["run_index"],
					"true" if run["won"] else "false",
					run["end_reason"],
					run["total_moves"],
					run["duration_seconds"],
					run["max_bank_usage"],
					run["bank_slots"],
					run["bank_usage_ratio"],
					run["stars"],
					run["completed_houses"],
					run["total_houses"],
					run["completion_ratio"],
					run["detail"].replace(",", ";").replace("\n", " ")
				]
				file.store_line(row)
	
	file.close()
	
	if print_progress:
		print("CSV report saved: %s" % file_path)


## Özet rapor kaydet (insan okunabilir)
func _save_summary_report(base_name: String) -> void:
	var file_path = "%s%s_summary.txt" % [output_directory, base_name]
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	
	if not file:
		push_error("Could not open summary file for writing: %s" % file_path)
		return
	
	file.store_line("=== Colorfolk Batch Test Summary ===")
	file.store_line("Generated: %s" % Time.get_datetime_string_from_system())
	file.store_line("Duration: %.2fs" % (Time.get_ticks_msec() / 1000.0 - _start_time))
	file.store_line("Total Tests: %d" % _test_count)
	file.store_line("")
	
	# Genel özet: Strateji başına
	file.store_line("--- OVERALL STRATEGY COMPARISON ---")
	var overall_stats = {}
	
	for level_key in _results:
		for strat_key in _results[level_key]:
			var summary = _results[level_key][strat_key]["summary"]
			if not overall_stats.has(strat_key):
				overall_stats[strat_key] = {
					"total_runs": 0,
					"total_wins": 0,
					"total_moves": 0,
					"total_duration": 0.0,
					"total_max_bank": 0,
					"total_stars": 0,
					"levels_tested": 0,
				}
			
			var stats = overall_stats[strat_key]
			stats.total_runs += summary.total_runs
			stats.total_wins += summary.wins
			stats.total_moves += summary.avg_moves * summary.total_runs
			stats.total_duration += summary.avg_duration * summary.total_runs
			stats.total_max_bank += summary.avg_max_bank_usage * summary.total_runs
			stats.total_stars += summary.avg_stars * summary.total_runs
			stats.levels_tested += 1
	
	# Stratejileri win rate'e göre sırala
	var sorted_strats = overall_stats.keys()
	sorted_strats.sort_custom(func(a: String, b: String) -> int:
		var wr_a = overall_stats[a].total_wins / overall_stats[a].total_runs if overall_stats[a].total_runs > 0 else 0.0
		var wr_b = overall_stats[b].total_wins / overall_stats[b].total_runs if overall_stats[b].total_runs > 0 else 0.0
		if wr_a > wr_b: return -1
		elif wr_a < wr_b: return 1
		return 0
	)
	
	for strat in sorted_strats:
		var s = overall_stats[strat]
		var wr = s.total_wins / s.total_runs if s.total_runs > 0 else 0.0
		var am = s.total_moves / s.total_runs if s.total_runs > 0 else 0.0
		var ad = s.total_duration / s.total_runs if s.total_runs > 0 else 0.0
		var ab = s.total_max_bank / s.total_runs if s.total_runs > 0 else 0.0
		var ast = s.total_stars / s.total_runs if s.total_runs > 0 else 0.0
		
		file.store_line("%s: WinRate=%.1f%%, AvgMoves=%.1f, AvgTime=%.2fs, AvgBank=%.1f, AvgStars=%.2f" % [
			strat, wr * 100, am, ad, ab, ast
		])
	
	file.store_line("")
	file.store_line("--- PER LEVEL DETAIL ---")
	
	for level_key in _results:
		file.store_line("\nLevel %s:" % level_key)
		for strat_key in _results[level_key]:
			var summary = _results[level_key][strat_key]["summary"]
			file.store_line("  %s: WR=%.1f%% (%d/%d), Moves=%.1f, Bank=%.1f, Stars=%.2f, Reasons=%s" % [
				strat_key,
				summary.win_rate * 100,
				summary.wins,
				summary.total_runs,
				summary.avg_moves,
				summary.avg_max_bank_usage,
				summary.avg_stars,
				str(summary.end_reasons)
			])
	
	file.store_line("")
	file.store_line("=== End of Report ===")
	file.close()
	
	if print_progress:
		print("Summary report saved: %s" % file_path)


func _sort_by_win_rate_desc(a: String, b: String) -> int:
	# Note: overall_stats is not accessible here, using simple string comparison as fallback
	# The actual sorting is done inline in _save_summary_report
	return 0


## Final rapor oluştur
func _create_final_report() -> Dictionary:
	var elapsed = Time.get_ticks_msec() / 1000.0 - _start_time
	
	return {
		"completed": true,
		"elapsed_seconds": elapsed,
		"total_tests_run": _completed_tests,
		"total_tests_planned": _test_count,
		"results": _results,
		"summary": _generate_overall_summary(),
	}


## Genel özet üret
func _generate_overall_summary() -> Dictionary:
	var overall = {}
	
	for level_key in _results:
		for strat_key in _results[level_key]:
			var summary = _results[level_key][strat_key]["summary"]
			if not overall.has(strat_key):
				overall[strat_key] = {
					"levels_tested": 0,
					"total_runs": 0,
					"total_wins": 0,
					"avg_win_rate": 0.0,
					"avg_moves": 0.0,
					"avg_duration": 0.0,
					"avg_max_bank": 0.0,
					"avg_stars": 0.0,
				}
			
			var s = overall[strat_key]
			s.levels_tested += 1
			s.total_runs += summary.total_runs
			s.total_wins += summary.wins
	
	# Ortalamaları hesapla
	for strat_key in overall:
		var s = overall[strat_key]
		s.avg_win_rate = s.total_wins / s.total_runs if s.total_runs > 0 else 0.0
		# Diğer ortalamalar _calculate_summaries'te hesaplanmıştı, burada sadece win_rate
	
	return overall


## İnsan okunabilir özet formatla
func _format_summary(report: Dictionary) -> String:
	var lines = []
	lines.append("=== BATCH TEST SUMMARY ===")
	lines.append("Elapsed: %.2fs" % report.elapsed_seconds)
	lines.append("Tests: %d/%d" % [report.total_tests_run, report.total_tests_planned])
	lines.append("")
	lines.append("Strategy Comparison:")
	
	var summary = report.summary
	var sorted_strats = summary.keys()
	sorted_strats.sort_custom(func(a: String, b: String) -> int:
		var s_a = summary[a]
		var s_b = summary[b]
		var wr_a = s_a.avg_win_rate if s_a else 0.0
		var wr_b = s_b.avg_win_rate if s_b else 0.0
		if wr_a > wr_b: return -1
		elif wr_a < wr_b: return 1
		return 0
	)
	
	for strat in sorted_strats:
		var s = summary[strat]
		lines.append("  %s: WinRate=%.1f%% (%d/%d runs), Levels=%d" % [
			strat, s.avg_win_rate * 100, s.total_wins, s.total_runs, s.levels_tested
		])
	
	return "\n".join(lines)


## Belirli bir level için zorluk analizi (zorluk eğrisi için)
func analyze_level_difficulty(level: Resource) -> Dictionary:
	# Her stratejiyi birkaç kez koştur, win rate'e bak
	var difficulty_data = {}
	
	for strategy_type in strategies_to_test:
		var BotStrategiesClass = load("res://scripts/test/bot_strategies.gd")
		var strat_name = BotStrategiesClass.get_strategy_name(strategy_type)
		var runs = _bot_runner.run_level(level, 5, strategy_type)  # 5 koşma yeterli
		
		var wins = 0
		var total_moves = 0
		var total_bank = 0
		
		for run in runs:
			if run["won"]:
				wins += 1
			total_moves += run["total_moves"]
			total_bank += run["max_bank_usage"]
		
		difficulty_data[strat_name] = {
			"win_rate": wins / runs.size() if runs.size() > 0 else 0.0,
			"avg_moves": total_moves / runs.size() if runs.size() > 0 else 0.0,
			"avg_bank_usage": total_bank / runs.size() if runs.size() > 0 else 0.0,
		}
	
	# Genel zorluk skoru (RandomBot win rate'inin tersi + HeuristicBot zorluğu)
	var random_wr = difficulty_data.get("RandomBot", {}).get("win_rate", 0.0)
	var heuristic_wr = difficulty_data.get("HeuristicBot", {}).get("win_rate", 0.0)
	var solver_wr = difficulty_data.get("SolverBot", {}).get("win_rate", 0.0)
	
	# Zorluk: RandomBot ne kadar kötüyse o kadar zor (ama HeuristicBot çözebiliyorsa orta)
	var difficulty_score = (1.0 - random_wr) * 0.5 + (1.0 - heuristic_wr) * 0.3 + (1.0 - solver_wr) * 0.2
	
	return {
		"level_index": level.level_index,
		"difficulty_score": difficulty_score,
		"strategy_performance": difficulty_data,
		"estimated_difficulty_tier": _get_difficulty_tier(difficulty_score),
	}


func _get_difficulty_tier(score: float) -> String:
	if score < 0.2: return "Very Easy"
	if score < 0.35: return "Easy"
	if score < 0.5: return "Medium"
	if score < 0.65: return "Hard"
	if score < 0.8: return "Very Hard"
	return "Extreme"


## Zorluk eğrisi oluştur (tüm leveller için)
func generate_difficulty_curve() -> Array[Dictionary]:
	var curve = []
	var levels = _prepare_levels()
	
	for level in levels:
		var analysis = analyze_level_difficulty(level)
		curve.append(analysis)
	
	# Level index'e göre sırala
	curve.sort_custom(func(a: Dictionary, b: Dictionary) -> int:
		var idx_a = a.level_index
		var idx_b = b.level_index
		if idx_a < idx_b: return -1
		if idx_a > idx_b: return 1
		return 0
	)
	
	return curve