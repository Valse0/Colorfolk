extends Node
class_name BatchTestRunner

## Colorfolk - Batch Test Runner
## Runs automated tests on multiple levels with different bot strategies.

class BotResult:
	var level_name: String
	var strategy_name: String
	var won: bool
	var moves: int
	var max_bank_used: int
	var time_ms: int
	var completed_houses: int
	var total_houses: int

func _ready() -> void:
	pass

static func run_batch(levels: Array[Resource], strategies: Array[Object], runs_per_level: int = 10) -> Array[BotResult]:
	var results = []
	var solver = Solver.new()
	
	for level in levels:
		for strategy in strategies:
			for run in range(runs_per_level):
				var result = _run_single_test(level, strategy, solver)
				result.level_name = level.level_index.to_string()
				result.strategy_name = _get_strategy_name(strategy)
				results.append(result)
	
	return results

static func _run_single_test(level: Resource, strategy: Object, solver: Solver) -> BotResult:
	var result = BotResult.new()
	result.level_name = ""
	result.strategy_name = ""
	result.won = false
	result.moves = 0
	result.max_bank_used = 0
	result.time_ms = 0
	result.completed_houses = 0
	result.total_houses = 0
	
	# For now, use solver to test solvability
	var solve_result = solver.solve(level, 5000)
	
	result.won = solve_result.success
	result.moves = solve_result.actions.size()
	result.completed_houses = solve_result.completed_houses if hasattr(solve_result, "completed_houses") else 0
	result.total_houses = solve_result.total_houses if hasattr(solve_result, "total_houses") else 0
	
	if solve_result.has("partial") and solve_result.partial:
		result.completed_houses = solve_result.completed_houses
		result.total_houses = solve_result.total_houses
	
	return result

static func _get_strategy_name(strategy: Object) -> String:
	if strategy is String:
		return strategy
	return strategy.get_class()

static func generate_report(results: Array[BotResult]) -> String:
	var report = "=== Batch Test Report ===\n\n"
	
	var by_strategy = {}
	for r in results:
		if not by_strategy.has(r.strategy_name):
			by_strategy[r.strategy_name] = []
		by_strategy[r.strategy_name].append(r)
	
	for strategy_name, strategy_results in by_strategy:
		var total = strategy_results.size()
		var won = 0
		var total_moves = 0
		for r in strategy_results:
			if r.won:
				won += 1
			total_moves += r.moves
		
		var win_rate = float(won) / float(total) * 100.0
		var avg_moves = float(total_moves) / float(total)
		
		report += "%s:\n" % strategy_name
		report += "  Runs: %d, Won: %d, Win Rate: %.1f%%\n" % [total, won, win_rate]
		report += "  Avg Moves: %.1f\n\n" % avg_moves
	
	return report

static func save_report_csv(results: Array[BotResult], path: String) -> void:
	var file = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		push_error("Could not open file: %s" % path)
		return
	
	file.store_line("Level,Strategy,Won,Moves,Completed,Total,TimeMs")
	for r in results:
		file.store_line("%s,%s,%s,%d,%d,%d,%d" % [
			r.level_name, r.strategy_name, 
			"True" if r.won else "False",
			r.moves, r.completed_houses, r.total_houses, r.time_ms
		])
	file.close()