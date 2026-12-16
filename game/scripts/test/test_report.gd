extends RefCounted

## Colorfolk - Test Report Generator
## Batch test sonuçlarından analiz raporları, grafikler ve görselleştirmeler üretir

class_name TestReport

@export_group("Report Configuration")
@export var input_directory: String = "user://test_results/"
@export var output_directory: String = "user://test_reports/"

## Sinyaller
signal report_generated(report_path: String)
signal chart_data_ready(chart_type: String, data: Dictionary)


## Ana fonksiyon: En son batch test sonucunu analiz et ve rapor üret
func generate_latest_report() :
	var latest_file = _find_latest_json_report()
	if not latest_file:
		push_error("No JSON report found in %s" % input_directory)
		return {"error": "No report found"}
	
	return generate_report_from_file(latest_file)


## Belirli bir JSON dosyasından rapor üret
func generate_report_from_file(json_path: String) :
	var file = FileAccess.open(json_path, FileAccess.READ)
	if not file:
		push_error("Could not open report file: %s" % json_path)
		return {"error": "File not found"}
	
	var json_text = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json_text)
	# JSON.parse_string returns the parsed data directly in Godot 4
	# If parsing fails, it returns null and pushes an error
	if data == null:
		push_error("JSON parse error")
		return {"error": "Parse error"}
	
	return generate_report(data)


## Parse edilmiş JSON verisinden rapor üret
func generate_report(data: Dictionary) :
	var metadata = data.get("metadata", {})
	var results = data.get("results", {})
	
	if results.is_empty():
		return {"error": "No results in data"}
	
	# Çıktı dizinini oluştur
	DirAccess.make_dir_recursive_absolute(output_directory)
	
	var timestamp = Time.get_datetime_string_from_system(false).replace(":", "-").replace(" ", "_")
	var base_name = "analysis_report_%s" % timestamp
	
	# Çeşitli analizler yap
	var analysis = {
		"metadata": metadata,
		"strategy_comparison": _analyze_strategies(results),
		"level_difficulty": _analyze_level_difficulty(results),
		"difficulty_curve": _generate_difficulty_curve_data(results),
		"failure_patterns": _analyze_failure_patterns(results),
		"bank_usage_analysis": _analyze_bank_usage(results),
		"move_efficiency": _analyze_move_efficiency(results),
		"statistical_significance": _calculate_statistical_significance(results),
	}
	
	# Raporları kaydet
	_save_analysis_json(base_name, analysis)
	_save_analysis_markdown(base_name, analysis)
	_save_chart_data(base_name, analysis)
	
	var report_path = "%s%s.md" % [output_directory, base_name]
	report_generated.emit(report_path)
	
	return {
		"analysis": analysis,
		"report_path": report_path,
		"chart_data_path": "%s%s_charts.json" % [output_directory, base_name],
	}


## Strateji karşılaştırma analizi
func _analyze_strategies(results: Dictionary) :
	var strategy_stats = {}
	
	for level_key in results:
		for strat_key in results[level_key]:
			var summary = results[level_key][strat_key]["summary"]
			if not strategy_stats.has(strat_key):
				strategy_stats[strat_key] = {
					"levels_tested": 0,
					"total_runs": 0,
					"total_wins": 0,
					"win_rates": [],
					"avg_moves_list": [],
					"avg_bank_list": [],
					"avg_stars_list": [],
					"avg_completion_list": [],
				}
			
			var s = strategy_stats[strat_key]
			s.levels_tested += 1
			s.total_runs += summary.total_runs
			s.total_wins += summary.wins
			s.win_rates.append(summary.win_rate)
			s.avg_moves_list.append(summary.avg_moves)
			s.avg_bank_list.append(summary.avg_max_bank_usage)
			s.avg_stars_list.append(summary.avg_stars)
			s.avg_completion_list.append(summary.avg_completion_ratio)
	
	# Özet hesapla
	var comparison = {}
	for strat_key in strategy_stats:
		var s = strategy_stats[strat_key]
		comparison[strat_key] = {
			"levels_tested": s.levels_tested,
			"total_runs": s.total_runs,
			"overall_win_rate": s.total_wins / s.total_runs if s.total_runs > 0 else 0.0,
			"avg_win_rate_across_levels": _mean(s.win_rates),
			"win_rate_stddev": _stddev(s.win_rates),
			"avg_moves": _mean(s.avg_moves_list),
			"avg_max_bank_usage": _mean(s.avg_bank_list),
			"avg_stars": _mean(s.avg_stars_list),
			"avg_completion_ratio": _mean(s.avg_completion_list),
			"consistency_score": 1.0 - _stddev(s.win_rates),  # Düşük stddev = tutarlı
		}
	
	# Ranking
	var ranked = comparison.keys()
	ranked.sort_custom(func(a: String, b: String) -> int:
		var wr_a = comparison[a].overall_win_rate
		var wr_b = comparison[b].overall_win_rate
		if wr_a > wr_b: return -1
		elif wr_a < wr_b: return 1
		return 0
	)
	
	return {
		"by_strategy": comparison,
		"ranking": ranked,
		"best_overall": ranked[0] if ranked.size() > 0 else null,
		"worst_overall": ranked[-1] if ranked.size() > 0 else null,
	}


## Seviye zorluk analizi
func _analyze_level_difficulty(results: Dictionary) :
	var level_stats = {}
	
	for level_key in results:
		var level_data = results[level_key]
		var level_difficulty = {
			"level_index": level_key.to_int(),
			"strategies": {},
			"overall_difficulty": 0.0,
			"difficulty_tier": "",
			"solver_vs_heuristic_gap": 0.0,
			"random_baseline": 0.0,
		}
		
		var win_rates = []
		for strat_key in level_data:
			var summary = level_data[strat_key]["summary"]
			level_difficulty.strategies[strat_key] = {
				"win_rate": summary.win_rate,
				"avg_moves": summary.avg_moves,
				"avg_bank": summary.avg_max_bank_usage,
				"avg_stars": summary.avg_stars,
			}
			win_rates.append(summary.win_rate)
		
		# Zorluk hesaplama
		var random_wr = level_difficulty.strategies.get("RandomBot", {}).get("win_rate", 0.0)
		var greedy_wr = level_difficulty.strategies.get("GreedyBot", {}).get("win_rate", 0.0)
		var heuristic_wr = level_difficulty.strategies.get("HeuristicBot", {}).get("win_rate", 0.0)
		var solver_wr = level_difficulty.strategies.get("SolverBot", {}).get("win_rate", 0.0)
		
		level_difficulty.random_baseline = random_wr
		level_difficulty.solver_vs_heuristic_gap = solver_wr - heuristic_wr
		
		# Zorluk skoru (0-1 arası, 1 en zor)
		# RandomBot kötüyse zor, HeuristicBot da kötüyse çok zor
		var difficulty = (1.0 - random_wr) * 0.4 + (1.0 - greedy_wr) * 0.2 + (1.0 - heuristic_wr) * 0.3 + (1.0 - solver_wr) * 0.1
		level_difficulty.overall_difficulty = difficulty
		level_difficulty.difficulty_tier = _get_difficulty_tier(difficulty)
		
		level_stats[level_key] = level_difficulty
	
	# Sırala
	var sorted_levels = {}
	var level_keys = level_stats.keys()
	level_keys.sort_custom(func(a: String, b: String) -> int:
		var ai = a.to_int()
		var bi = b.to_int()
		if ai < bi: return -1
		elif ai > bi: return 1
		return 0
	)
	for k in level_keys:
		sorted_levels[k] = level_stats[k]
	
	var difficulties = []
	for v in level_stats.values():
		difficulties.append(v.overall_difficulty)
	
	return {
		"by_level": sorted_levels,
		"easiest_level": _find_extreme_level(level_stats, true),
		"hardest_level": _find_extreme_level(level_stats, false),
		"avg_difficulty": _mean(difficulties),
	}


func _get_difficulty_tier(score: float) :
	if score < 0.15: return "Tutorial"
	if score < 0.3: return "Easy"
	if score < 0.45: return "Medium"
	if score < 0.6: return "Hard"
	if score < 0.75: return "Expert"
	return "Master"


func _find_extreme_level(level_stats: Dictionary, easiest: bool) :
	var best_key = ""
	var best_score = 2.0 if easiest else -1.0
	
	for key in level_stats:
		var score = level_stats[key].overall_difficulty
		if easiest and score < best_score:
			best_score = score
			best_key = key
		elif not easiest and score > best_score:
			best_score = score
			best_key = key
	
	if best_key == "":
		return {}
	
	return {"level": best_key, "difficulty": best_score, "details": level_stats[best_key]}


## Zorluk eğrisi verisi (grafik için)
func _generate_difficulty_curve_data(results: Dictionary) :
	var curve = []
	
	for level_key in results:
		var level_data = results[level_key]
		var level_idx = level_key.to_int()
		
		var random_wr = level_data.get("RandomBot", {}).get("summary", {}).get("win_rate", 0.0)
		var greedy_wr = level_data.get("GreedyBot", {}).get("summary", {}).get("win_rate", 0.0)
		var heuristic_wr = level_data.get("HeuristicBot", {}).get("summary", {}).get("win_rate", 0.0)
		var solver_wr = level_data.get("SolverBot", {}).get("summary", {}).get("win_rate", 0.0)
		
		curve.append({
			"level_index": level_idx,
			"random_bot_wr": random_wr,
			"greedy_bot_wr": greedy_wr,
			"heuristic_bot_wr": heuristic_wr,
			"solver_bot_wr": solver_wr,
			"difficulty_score": (1.0 - random_wr) * 0.4 + (1.0 - heuristic_wr) * 0.4 + (1.0 - solver_wr) * 0.2,
		})
	
	# Level index'e göre sırala
	curve.sort_custom(func(a: Dictionary, b: Dictionary) -> int:
		if a.level_index < b.level_index: return -1
		elif a.level_index > b.level_index: return 1
		return 0
	)
	
	return curve


## Başarısızlık patern analizi
func _analyze_failure_patterns(results: Dictionary) :
	var failure_reasons = {}
	var failure_by_strategy = {}
	var failure_by_level = {}
	
	for level_key in results:
		for strat_key in results[level_key]:
			var runs = results[level_key][strat_key]["runs"]
			for run in runs:
				if not run.won:
					var reason = run.end_reason
					failure_reasons[reason] = failure_reasons.get(reason, 0) + 1
					
					if not failure_by_strategy.has(strat_key):
						failure_by_strategy[strat_key] = {}
					failure_by_strategy[strat_key][reason] = failure_by_strategy[strat_key].get(reason, 0) + 1
					
					if not failure_by_level.has(level_key):
						failure_by_level[level_key] = {}
					failure_by_level[level_key][reason] = failure_by_level[level_key].get(reason, 0) + 1
	
	# En yaygın başarısızlık nedenleri
	var sorted_reasons = []
	for reason in failure_reasons:
		sorted_reasons.append({"reason": reason, "count": failure_reasons[reason]})
	sorted_reasons.sort_custom(func(a: Dictionary, b: Dictionary) -> int:
		if a.count > b.count: return -1
		elif a.count < b.count: return 1
		return 0
	)
	
	# Sum values
	var total_failures = 0
	for v in failure_reasons.values():
		total_failures += v
	
	return {
		"total_failures": total_failures,
		"by_reason": failure_reasons,
		"top_reasons": sorted_reasons.slice(0, min(10, sorted_reasons.size())),
		"by_strategy": failure_by_strategy,
		"by_level": failure_by_level,
	}


## Bank kullanım analizi
func _analyze_bank_usage(results: Dictionary) :
	var bank_usage_by_strategy = {}
	var bank_usage_by_level = {}
	var overflow_events = 0
	var max_bank_seen = 0
	
	for level_key in results:
		for strat_key in results[level_key]:
			var runs = results[level_key][strat_key]["runs"]
			for run in runs:
				var bank_slots = run.bank_slots
				var max_used = run.max_bank_usage
				var ratio = run.bank_usage_ratio
				
				max_bank_seen = max(max_bank_seen, max_used)
				
				if max_used >= bank_slots:
					overflow_events += 1
				
				if not bank_usage_by_strategy.has(strat_key):
					bank_usage_by_strategy[strat_key] = {
						"values": [],
						"ratios": [],
						"overflows": 0,
					}
				bank_usage_by_strategy[strat_key].values.append(max_used)
				bank_usage_by_strategy[strat_key].ratios.append(ratio)
				if max_used >= bank_slots:
					bank_usage_by_strategy[strat_key].overflows += 1
				
				if not bank_usage_by_level.has(level_key):
					bank_usage_by_level[level_key] = {
						"values": [],
						"ratios": [],
					}
				bank_usage_by_level[level_key].values.append(max_used)
				bank_usage_by_level[level_key].ratios.append(ratio)
	
	# İstatistikler
	var strategy_stats = {}
	for strat_key in bank_usage_by_strategy:
		var data = bank_usage_by_strategy[strat_key]
		strategy_stats[strat_key] = {
			"avg_max_bank": _mean(data.values),
			"avg_bank_ratio": _mean(data.ratios),
			"max_bank_seen": _max_array(data.values) if data.values else 0,
			"overflow_count": data.overflows,
			"overflow_rate": data.overflows / data.values.size() if data.values.size() > 0 else 0.0,
		}
	
	return {
		"by_strategy": strategy_stats,
		"by_level": bank_usage_by_level,
		"total_overflow_events": overflow_events,
		"global_max_bank_seen": max_bank_seen,
	}


## Hamle verimliliği analizi
func _analyze_move_efficiency(results: Dictionary) :
	var efficiency_by_strategy = {}
	var moves_vs_win = []  # {moves, won, strategy}
	
	for level_key in results:
		for strat_key in results[level_key]:
			var runs = results[level_key][strat_key]["runs"]
			for run in runs:
				moves_vs_win.append({
					"moves": run.total_moves,
					"won": run.won,
					"strategy": strat_key,
					"level": level_key,
					"bank_usage": run.max_bank_usage,
					"stars": run.stars,
				})
				
				if not efficiency_by_strategy.has(strat_key):
					efficiency_by_strategy[strat_key] = {
						"winning_moves": [],
						"losing_moves": [],
						"all_moves": [],
					}
				
				if run.won:
					efficiency_by_strategy[strat_key].winning_moves.append(run.total_moves)
				else:
					efficiency_by_strategy[strat_key].losing_moves.append(run.total_moves)
				efficiency_by_strategy[strat_key].all_moves.append(run.total_moves)
	
	var strategy_stats = {}
	for strat_key in efficiency_by_strategy:
		var data = efficiency_by_strategy[strat_key]
		strategy_stats[strat_key] = {
			"avg_moves_overall": _mean(data.all_moves),
			"avg_moves_winning": _mean(data.winning_moves) if data.winning_moves else 0,
			"avg_moves_losing": _mean(data.losing_moves) if data.losing_moves else 0,
			"min_moves": _min_array(data.all_moves) if data.all_moves else 0,
			"max_moves": _max_array(data.all_moves) if data.all_moves else 0,
			"move_efficiency": _mean(data.winning_moves) / _max(_mean(data.all_moves), 1) if data.winning_moves else 0,
		}
	
	# Kazanma için optimal hamle sayısı tahmini (solver bot kazananları)
	var optimal_moves = {}
	for level_key in results:
		var solver_runs = results[level_key].get("SolverBot", {}).get("runs", [])
		var winning_solver = []
		for r in solver_runs:
			if r.won:
				winning_solver.append(r)
		if winning_solver.size() > 0:
			var moves = []
			for r in winning_solver:
				moves.append(r.total_moves)
			optimal_moves[level_key] = _mean(moves)
	
	return {
		"by_strategy": strategy_stats,
		"optimal_moves_per_level": optimal_moves,
		"moves_vs_win_correlation": _calculate_moves_win_correlation(moves_vs_win),
	}


func _calculate_moves_win_correlation(data):
	if data.size() < 2:
		return 0.0
	
	var moves = []
	var wins = []
	for d in data:
		moves.append(d["moves"])
		wins.append(1.0 if d["won"] else 0.0)
	
	return _correlation(moves, wins)


## İstatistiksel anlamlılık testleri
func _calculate_statistical_significance(results: Dictionary) :
	# Stratejiler arası win rate farkı için basit t-test benzeri karşılaştırma
	var strategies = []
	for level_key in results:
		for strat_key in results[level_key]:
			if strat_key not in strategies:
				strategies.append(strat_key)
	
	var pairwise = {}
	for i in range(strategies.size()):
		for j in range(i + 1, strategies.size()):
			var a = strategies[i]
			var b = strategies[j]
			
			var a_rates = []
			var b_rates = []
			
			for level_key in results:
				if results[level_key].has(a) and results[level_key].has(b):
					a_rates.append(results[level_key][a]["summary"].win_rate)
					b_rates.append(results[level_key][b]["summary"].win_rate)
			
			if a_rates.size() >= 2:
				var diff = _mean(a_rates) - _mean(b_rates)
				var pooled_se = _pooled_standard_error(a_rates, b_rates)
				var t_stat = abs(diff) / pooled_se if pooled_se > 0 else 0.0
				# Basit p-value yaklaşımı (t dağılımı için)
				var p_value = _approximate_p_value(t_stat, a_rates.size() + b_rates.size() - 2)
				
				pairwise["%s_vs_%s" % [a, b]] = {
					"strategy_a": a,
					"strategy_b": b,
					"mean_diff": diff,
					"t_statistic": t_stat,
					"p_value": p_value,
					"significant_at_05": p_value < 0.05,
					"significant_at_01": p_value < 0.01,
					"levels_compared": a_rates.size(),
				}
	
	var significant = []
	for k in pairwise:
		if pairwise[k].significant_at_05:
			significant.append(k)
	
	return {
		"pairwise_comparisons": pairwise,
		"significant_differences": significant,
	}


func _pooled_standard_error(a: Array[float], b: Array[float]) :
	var var_a = _variance(a)
	var var_b = _variance(b)
	var n_a = a.size()
	var n_b = b.size()
	
	if n_a <= 1 or n_b <= 1:
		return 0.0
	
	return sqrt((var_a / n_a) + (var_b / n_b))


func _approximate_p_value(t: float, df: int) :
	# Basit normal dağılım yaklaşımı (büyük df için)
	# Daha doğru için t-dağılımı gerekir ama bu yeterli
	if t > 3.0: return 0.001
	if t > 2.5: return 0.01
	if t > 2.0: return 0.05
	if t > 1.5: return 0.15
	if t > 1.0: return 0.3
	return 0.5


## İstatistik yardımcı fonksiyonları
func _mean(arr: Array) :
	if arr.is_empty():
		return 0.0
	var sum = 0.0
	for v in arr:
		sum += v
	return sum / arr.size()


func _variance(arr: Array) :
	if arr.size() <= 1:
		return 0.0
	var m = _mean(arr)
	var sum_sq = 0.0
	for v in arr:
		sum_sq += (v - m) * (v - m)
	return sum_sq / (arr.size() - 1)


func _stddev(arr: Array) :
	return sqrt(_variance(arr))


func _correlation(x: Array[float], y: Array[float]) :
	if x.size() != y.size() or x.size() < 2:
		return 0.0
	
	var mean_x = _mean(x)
	var mean_y = _mean(y)
	
	var num = 0.0
	var den_x = 0.0
	var den_y = 0.0
	
	for i in range(x.size()):
		var dx = x[i] - mean_x
		var dy = y[i] - mean_y
		num += dx * dy
		den_x += dx * dx
		den_y += dy * dy
	
	if den_x == 0 or den_y == 0:
		return 0.0
	
	return num / sqrt(den_x * den_y)


## JSON analizi kaydet
func _save_analysis_json(base_name: String, analysis: Dictionary) :
	var file_path = "%s%s_analysis.json" % [output_directory, base_name]
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	
	if file:
		file.store_string(JSON.stringify(analysis, "\t"))
		file.close()
		print("Analysis JSON saved: %s" % file_path)


## Markdown raporu kaydet
func _save_analysis_markdown(base_name: String, analysis: Dictionary) :
	var file_path = "%s%s.md" % [output_directory, base_name]
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	
	if not file:
		push_error("Could not open markdown file: %s" % file_path)
		return
	
	var lines = []
	lines.append("# Colorfolk Bot Test Analysis Report")
	lines.append("")
	lines.append("**Generated:** %s" % Time.get_datetime_string_from_system())
	lines.append("")
	
	# Metadata
	var meta = analysis.metadata
	lines.append("## Test Metadata")
	lines.append("- **Total Levels:** %d" % meta.get("total_levels_tested", 0))
	lines.append("- **Strategies Tested:** %d" % meta.get("strategies_tested", 0))
	lines.append("- **Runs per Combo:** %d" % meta.get("runs_per_combo", 0))
	lines.append("- **Total Tests:** %d" % meta.get("total_tests", 0))
	lines.append("- **Duration:** %.2fs" % meta.get("duration_seconds", 0.0))
	lines.append("")
	
	# Strategy Comparison
	var strat_comp = analysis.strategy_comparison
	lines.append("## Strategy Comparison")
	lines.append("")
	lines.append("| Strategy | Levels | Total Runs | Win Rate | Avg Moves | Avg Bank | Avg Stars | Consistency |")
	lines.append("|----------|--------|------------|----------|-----------|----------|-----------|-------------|")
	
	for strat in strat_comp.ranking:
		var s = strat_comp.by_strategy[strat]
		lines.append("| %s | %d | %d | %.1f%% | %.1f | %.2f | %.2f | %.3f |" % [
			strat,
			s.levels_tested,
			s.total_runs,
			s.overall_win_rate * 100,
			s.avg_moves,
			s.avg_max_bank_usage,
			s.avg_stars,
			s.consistency_score,
		])
	
	lines.append("")
	lines.append("**Best Overall:** %s" % strat_comp.best_overall)
	lines.append("**Worst Overall:** %s" % strat_comp.worst_overall)
	lines.append("")
	
	# Level Difficulty
	var level_diff = analysis.level_difficulty
	lines.append("## Level Difficulty Analysis")
	lines.append("")
	lines.append("| Level | Difficulty | Tier | Random | Greedy | Heuristic | Solver |")
	lines.append("|-------|------------|------|--------|--------|-----------|--------|")
	
	for level_key in level_diff.by_level:
		var ld = level_diff.by_level[level_key]
		lines.append("| %d | %.3f | %s | %.1f%% | %.1f%% | %.1f%% | %.1f%% |" % [
			ld.level_index,
			ld.overall_difficulty,
			ld.difficulty_tier,
			ld.strategies.get("RandomBot", {}).get("win_rate", 0) * 100,
			ld.strategies.get("GreedyBot", {}).get("win_rate", 0) * 100,
			ld.strategies.get("HeuristicBot", {}).get("win_rate", 0) * 100,
			ld.strategies.get("SolverBot", {}).get("win_rate", 0) * 100,
		])
	
	lines.append("")
	lines.append("**Easiest:** Level %s (%.3f)" % [level_diff.easiest_level.level, level_diff.easiest_level.difficulty])
	lines.append("**Hardest:** Level %s (%.3f)" % [level_diff.hardest_level.level, level_diff.hardest_level.difficulty])
	lines.append("**Average Difficulty:** %.3f" % level_diff.avg_difficulty)
	lines.append("")
	
	# Failure Patterns
	var failures = analysis.failure_patterns
	lines.append("## Failure Pattern Analysis")
	lines.append("")
	lines.append("**Total Failures:** %d" % failures.total_failures)
	lines.append("")
	lines.append("### Top Failure Reasons")
	lines.append("| Reason | Count |")
	lines.append("|--------|-------|")
	for r in failures.top_reasons:
		lines.append("| %s | %d |" % [r.reason, r.count])
	lines.append("")
	
	# Bank Usage
	var bank = analysis["bank_usage_analysis"]
	lines.append("## Bank Usage Analysis")
	lines.append("")
	lines.append("| Strategy | Avg Max Bank | Avg Ratio | Max Seen | Overflows | Overflow Rate |")
	lines.append("|----------|--------------|-----------|----------|-----------|---------------|")
	for strat in bank["by_strategy"]:
		var bs = bank["by_strategy"][strat]
		lines.append("| %s | %.2f | %.2f | %d | %d | %.1f%% |" % [
			strat,
			bs["avg_max_bank"],
			bs["avg_bank_ratio"],
			bs["max_bank_seen"],
			bs["overflow_count"],
			bs["overflow_rate"] * 100,
		])
	lines.append("")
	lines.append("**Total Overflow Events:** %d" % bank.total_overflow_events)
	lines.append("")
	
	# Move Efficiency
	var efficiency = analysis["move_efficiency"]
	lines.append("## Move Efficiency")
	lines.append("")
	lines.append("| Strategy | Avg Moves (All) | Avg Moves (Win) | Avg Moves (Loss) | Efficiency |")
	lines.append("|----------|-----------------|-----------------|------------------|------------|")
	if efficiency and efficiency.has("by_strategy"):
		for strat in efficiency["by_strategy"]:
			var es = efficiency["by_strategy"][strat]
			lines.append("| %s | %.1f | %.1f | %.1f | %.3f |" % [
				strat,
				es["avg_moves_overall"],
				es["avg_moves_winning"],
				es["avg_moves_losing"],
				es["move_efficiency"],
			])
	lines.append("")
	
	# Statistical Significance
	var stats = analysis["statistical_significance"]
	lines.append("## Statistical Significance (Pairwise)")
	lines.append("")
	lines.append("| Comparison | Mean Diff | t-stat | p-value | Significant (p<0.05) |")
	lines.append("|------------|-----------|--------|---------|---------------------|")
	for comp in stats["pairwise_comparisons"]:
		var c = stats["pairwise_comparisons"][comp]
		lines.append("| %s vs %s | %+.3f | %.2f | %.4f | %s |" % [
			c["strategy_a"], c["strategy_b"], c["mean_diff"], c["t_statistic"], c["p_value"],
			"✓" if c["significant_at_05"] else "✗"
		])
	lines.append("")
	
	# Difficulty Curve
	var curve = analysis["difficulty_curve"]
	lines.append("## Difficulty Curve Data")
	lines.append("")
	lines.append("| Level | Difficulty | Random | Greedy | Heuristic | Solver |")
	lines.append("|-------|------------|--------|--------|-----------|--------|")
	for c in curve:
		lines.append("| %d | %.3f | %.1f%% | %.1f%% | %.1f%% | %.1f%% |" % [
			c["level_index"],
			c["difficulty_score"],
			c["random_bot_wr"] * 100,
			c["greedy_bot_wr"] * 100,
			c["heuristic_bot_wr"] * 100,
			c["solver_bot_wr"] * 100,
		])
	lines.append("")
	
	file.store_string("\n".join(lines))
	file.close()
	print("Markdown report saved: %s" % file_path)


## Grafik verilerini kaydet (frontend/grafik kütüphanesi için)
func _save_chart_data(base_name: String, analysis: Dictionary) :
	var file_path = "%s%s_charts.json" % [output_directory, base_name]
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	
	if not file:
		return
	
	# Build difficulty curve series data
	var dc_series = []
	for c in analysis["difficulty_curve"]:
		dc_series.append({"name": "RandomBot Win Rate", "data": _build_curve_data(analysis["difficulty_curve"], "random_bot_wr")})
		dc_series.append({"name": "GreedyBot Win Rate", "data": _build_curve_data(analysis["difficulty_curve"], "greedy_bot_wr")})
		dc_series.append({"name": "HeuristicBot Win Rate", "data": _build_curve_data(analysis["difficulty_curve"], "heuristic_bot_wr")})
		dc_series.append({"name": "SolverBot Win Rate", "data": _build_curve_data(analysis["difficulty_curve"], "solver_bot_wr")})
		dc_series.append({"name": "Difficulty Score", "data": _build_curve_data(analysis["difficulty_curve"], "difficulty_score")})
		break  # Only need to build once
	
	# Build strategy win rates data
	var swr_data = []
	for strat in analysis["strategy_comparison"]["ranking"]:
		swr_data.append({"x": strat, "y": analysis["strategy_comparison"]["by_strategy"][strat]["overall_win_rate"] * 100})
	
	var chart_data = {
		"difficulty_curve": {
			"type": "line",
			"title": "Difficulty Curve by Level",
			"x_label": "Level Index",
			"y_label": "Difficulty Score",
			"series": dc_series
		},
		"strategy_win_rates": {
			"type": "bar",
			"title": "Strategy Win Rates (Overall)",
			"x_label": "Strategy",
			"y_label": "Win Rate (%)",
			"data": swr_data
		},
		"bank_usage": {
			"type": "bar",
			"title": "Average Bank Usage by Strategy",
			"x_label": "Strategy",
			"y_label": "Avg Max Bank Slots Used",
			"data": _build_chart_data_strategies(analysis["bank_usage_analysis"]["by_strategy"], "avg_max_bank"),
		},
		"move_efficiency": {
			"type": "bar",
			"title": "Move Efficiency by Strategy",
			"x_label": "Strategy",
			"y_label": "Avg Moves to Win",
			"data": _build_chart_data_strategies_filtered(analysis["move_efficiency"]["by_strategy"], "avg_moves_winning", 0.0),
		},
		"failure_reasons": {
			"type": "pie",
			"title": "Failure Reasons Distribution",
			"data": _build_chart_data_failure_reasons(analysis["failure_patterns"]["top_reasons"]),
		},
	}
	
	file.store_string(JSON.stringify(chart_data, "\t"))
	file.close()
	
	chart_data_ready.emit("all", chart_data)
	print("Chart data saved: %s" % file_path)


## Birden fazla raporu karşılaştır (A/B testi, versiyon karşılaştırması)
func compare_reports(report_paths: Array[String]) :
	var comparisons = {}
	
	for path in report_paths:
		var file = FileAccess.open(path, FileAccess.READ)
		if file:
			var json_text = file.get_as_text()
			file.close()
			var parse_result = JSON.parse_string(json_text)
			if parse_result.error == OK:
				comparisons[path.get_file().get_basename()] = parse_result
	
	if comparisons.size() < 2:
		return {"error": "Need at least 2 valid reports"}
	
	# Strateji win rate karşılaştırması
	var strategy_comparison = {}
	var all_strategies = []
	for name in comparisons:
		var data = comparisons[name]
		var results = data.get("results", {})
		for level_key in results:
			for strat_key in results[level_key]:
				if strat_key not in all_strategies:
					all_strategies.append(strat_key)
	
	for strat in all_strategies:
		strategy_comparison[strat] = {}
		for name in comparisons:
			var data = comparisons[name]
			var results = data.get("results", {})
			var total_wins = 0
			var total_runs = 0
			for level_key in results:
				if results[level_key].has(strat):
					var summary = results[level_key][strat]["summary"]
					total_wins += summary.wins
					total_runs += summary.total_runs
			strategy_comparison[strat][name] = {
				"win_rate": total_wins / total_runs if total_runs > 0 else 0.0,
				"wins": total_wins,
				"runs": total_runs,
			}
	
	return {
		"compared_reports": report_paths,
		"strategy_comparison": strategy_comparison,
		"summary": "Compare %d reports across %d strategies" % [comparisons.size(), all_strategies.size()],
	}


## Helper functions for chart data
static func _build_chart_data_strategies(source: Dictionary, value_key: String) :
	var result = []
	for strat in source:
		result.append({"x": strat, "y": source[strat][value_key]})
	return result


static func _build_chart_data_strategies_filtered(source: Dictionary, value_key: String, min_value: float) :
	var result = []
	for strat in source:
		var val = source[strat][value_key]
		if val > min_value:
			result.append({"x": strat, "y": val})
	return result


static func _build_chart_data_failure_reasons(top_reasons: Array[Dictionary]) :
	var result = []
	for r in top_reasons:
		result.append({"label": r.reason, "value": r.count})
	return result


static func _build_curve_data(curve, key):
	var result = []
	for c in curve:
		result.append({"x": c["level_index"], "y": c[key] * 100})
	return result


## Find latest JSON report in input directory
func _find_latest_json_report() :
	var dir = DirAccess.open(input_directory)
	if not dir:
		return ""
	
	var files = []
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if file_name.ends_with(".json") and file_name.begins_with("batch_test_"):
			files.append(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	
	if files.is_empty():
		return ""
	
	# Sort by name descending (timestamp format)
	files.sort_custom(func(a: String, b: String) -> int:
		if a > b: return -1
		if a < b: return 1
		return 0
	)
	
	return "%s%s" % [input_directory, files[0]]


## Helper functions for array operations
static func _max_array(arr: Array):
	if arr.is_empty():
		return 0
	var max_val = arr[0]
	for val in arr:
		if val > max_val:
			max_val = val
	return max_val


static func _min_array(arr: Array):
	if arr.is_empty():
		return 0
	var min_val = arr[0]
	for val in arr:
		if val < min_val:
			min_val = val
	return min_val


static func _max(a: float, b: float) -> float:
	return a if a > b else b