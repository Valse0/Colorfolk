extends Node

## Colorfolk - Bot Infrastructure Test
## Tests the bot runner, strategies, batch runner, and report generator

func _ready() -> void:
	call_deferred("run_all_tests")


func run_all_tests() -> void:
	print("=== Colorfolk Bot Infrastructure Tests ===")
	
	test_bot_strategies()
	test_bot_runner()
	test_batch_runner_small()
	test_report_generation()
	
	print("\n=== All Bot Infrastructure Tests Completed ===")
	get_tree().quit()


func test_bot_strategies() -> void:
	print("\n--- Test: Bot Strategies ---")
	
	var SimClass = load("res://scripts/core/simulation.gd")
	var sim = SimClass.new()
	sim.initialize(load("res://levels/level_01.tres"))
	
	# Test RandomBot
	var BotStrategiesClass = load("res://scripts/test/bot_strategies.gd")
	var decision = BotStrategiesClass.random_bot_choose(sim)
	assert(decision.action_type in ["road", "bank"])
	assert(decision.index >= 0)
	print("RandomBot: %s %d (score: %.2f) - %s" % [decision.action_type, decision.index, decision.score, decision.reasoning])
	
	# Test GreedyBot
	decision = BotStrategiesClass.greedy_bot_choose(sim)
	assert(decision.action_type in ["road", "bank"])
	assert(decision.index >= 0)
	print("GreedyBot: %s %d (score: %.2f) - %s" % [decision.action_type, decision.index, decision.score, decision.reasoning])
	
	# Test HeuristicBot
	decision = BotStrategiesClass.heuristic_bot_choose(sim)
	assert(decision.action_type in ["road", "bank"])
	assert(decision.index >= 0)
	print("HeuristicBot: %s %d (score: %.2f) - %s" % [decision.action_type, decision.index, decision.score, decision.reasoning])
	
	# Test SolverBot (with low lookahead for speed)
	decision = BotStrategiesClass.solver_bot_choose(sim, 2)
	assert(decision.action_type in ["road", "bank"])
	assert(decision.index >= 0)
	print("SolverBot: %s %d (score: %.2f) - %s" % [decision.action_type, decision.index, decision.score, decision.reasoning])
	
	# Test strategy factory
	for i in range(4):
		var strat = BotStrategiesClass.get_strategy(BotStrategiesClass.StrategyType(i))
		assert(strat != null)
		var name = BotStrategiesClass.get_strategy_name(BotStrategiesClass.StrategyType(i))
		print("Strategy %d: %s" % [i, name])
	
	print("✓ Bot Strategies test passed")


func test_bot_runner() -> void:
	print("\n--- Test: Bot Runner ---")
	
	var BotRunnerClass = load("res://scripts/test/bot_runner.gd")
	var BotStrategiesClass = load("res://scripts/test/bot_strategies.gd")
	var LevelDataClass = load("res://scripts/core/level_data.gd")
	var runner = BotRunnerClass.new()
	runner.max_steps_per_game = 100
	runner.collect_detailed_metrics = true
	runner.track_move_sequence = true
	runner.track_bank_usage_per_step = true
	
	# Test each strategy with 2 runs
	var strat_types = [0, 1, 3]  # Random, Greedy, Heuristic (skip Solver for speed)
	for strat_type in strat_types:
		runner.set_strategy(strat_type)
		var results = runner.run_level(LevelDataClass.create_test_level(), 2, strat_type)
		
		assert(results.size() == 2)
		for i in range(results.size()):
			var result = results[i]
			assert(result.has("won"))
			assert(result.has("total_moves"))
			assert(result.has("max_bank_usage"))
			assert(result.has("stars"))
			assert(result.strategy == BotStrategiesClass.get_strategy_name(BotStrategiesClass.StrategyType(strat_type)))
			print("  %s Run %d: won=%s, moves=%d, bank=%d, stars=%d, reason=%s" % [
				result.strategy, i, result.won, result.total_moves, result.max_bank_usage, result.stars, result.end_reason
			])
	
	# Test strategy override
	var results_override = runner.run_level(LevelDataClass.create_test_level(), 1, 1)  # Force Greedy
	assert(results_override.size() == 1)
	assert(results_override[0].strategy == "GreedyBot")
	print("  Strategy override works: %s" % results_override[0].strategy)
	
	print("✓ Bot Runner test passed")


func test_batch_runner_small() -> void:
	print("\n--- Test: Batch Test Runner (Small) ---")
	
	var BatchTestRunnerClass = load("res://scripts/test/batch_test_runner.gd")
	var batch_runner = BatchTestRunnerClass.new()
	var LevelDataClass = load("res://scripts/core/level_data.gd")
	batch_runner.levels_to_test = [LevelDataClass.create_test_level()]
	batch_runner.strategies_to_test = [0, 1, 3]  # Random, Greedy, Heuristic
	batch_runner.runs_per_level_per_strategy = 2
	batch_runner.max_steps_per_game = 100
	batch_runner.print_progress = true
	batch_runner.output_directory = "user://test_results/"
	
	var report = batch_runner.run_all_tests()
	
	assert(report.completed == true)
	assert(report.total_tests_run > 0)
	assert(report.results.has("0"))  # level_index 0
	
	# Check all strategies tested
	for strat in ["RandomBot", "GreedyBot", "HeuristicBot"]:
		assert(report.results["0"].has(strat))
		var summary = report.results["0"][strat]["summary"]
		assert(summary.total_runs == 2)
		print("  %s: win_rate=%.1f%%, avg_moves=%.1f, avg_bank=%.1f, avg_stars=%.2f" % [
			strat, summary.win_rate * 100, summary.avg_moves, summary.avg_max_bank_usage, summary.avg_stars
		])
	
	# Test difficulty analysis
	var difficulty = batch_runner.analyze_level_difficulty(LevelDataClass.create_test_level())
	assert(difficulty.has("difficulty_score"))
	assert(difficulty.has("strategy_performance"))
	print("  Difficulty: %.3f (%s)" % [difficulty.difficulty_score, difficulty.estimated_difficulty_tier])
	
	print("✓ Batch Test Runner test passed")


func test_report_generation() -> void:
	print("\n--- Test: Report Generation ---")
	
	# Find the latest report
	var dir = DirAccess.open("user://test_results/")
	if not dir:
		print("  No test results directory, skipping report test")
		return
	
	var files = []
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if file_name.ends_with(".json") and file_name.begins_with("batch_test_"):
			files.append(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	
	if files.is_empty():
		print("  No batch test JSON found, skipping report test")
		return
	
	files.sort_custom(func(a: String, b: String) -> int:
		if a > b: return -1
		if a < b: return 1
		return 0
	)
	var latest = "user://test_results/%s" % files[0]
	print("  Using latest report: %s" % latest)
	
	var TestReportClass = load("res://scripts/test/test_report.gd")
	var report_gen = TestReportClass.new()
	report_gen.input_directory = "user://test_results/"
	report_gen.output_directory = "user://test_reports/"
	
	var analysis = report_gen.generate_report_from_file(latest)
	
	assert(analysis.has("analysis"))
	assert(analysis.analysis.has("strategy_comparison"))
	assert(analysis.analysis.has("level_difficulty"))
	assert(analysis.analysis.has("difficulty_curve"))
	assert(analysis.analysis.has("failure_patterns"))
	assert(analysis.analysis.has("bank_usage_analysis"))
	assert(analysis.analysis.has("move_efficiency"))
	assert(analysis.analysis.has("statistical_significance"))
	
	print("  Analysis keys: %s" % analysis.analysis.keys())
	print("  Strategy ranking: %s" % analysis.analysis.strategy_comparison.ranking)
	print("  Report saved to: %s" % analysis.report_path)
	
	print("✓ Report Generation test passed")