extends Node

## Colorfolk - Bot Infrastructure Test
## Tests the bot runner, strategies, batch runner, and report generator

## Load class_name scripts explicitly (use preload for compile-time class registration)
@onready var Simulation = preload("res://scripts/core/simulation.gd")
@onready var LevelData = preload("res://scripts/core/level_data.gd")
@onready var BotStrategies = preload("res://scripts/test/bot_strategies.gd")
@onready var BotRunner = preload("res://scripts/test/bot_runner.gd")
@onready var BatchTestRunner = preload("res://scripts/test/batch_test_runner.gd")
@onready var TestReport = preload("res://scripts/test/test_report.gd")

func _ready() -> void:
	run_all_tests()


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
	
	var sim = Simulation.new()
	sim.initialize(LevelData.create_test_level())
	
	# Test RandomBot
	var decision = BotStrategies.random_bot_choose(sim)
	assert(decision.action_type in ["road", "bank"])
	assert(decision.index >= 0)
	print("RandomBot: %s %d (score: %.2f) - %s" % [decision.action_type, decision.index, decision.score, decision.reasoning])
	
	# Test GreedyBot
	decision = BotStrategies.greedy_bot_choose(sim)
	assert(decision.action_type in ["road", "bank"])
	assert(decision.index >= 0)
	print("GreedyBot: %s %d (score: %.2f) - %s" % [decision.action_type, decision.index, decision.score, decision.reasoning])
	
	# Test HeuristicBot
	decision = BotStrategies.heuristic_bot_choose(sim)
	assert(decision.action_type in ["road", "bank"])
	assert(decision.index >= 0)
	print("HeuristicBot: %s %d (score: %.2f) - %s" % [decision.action_type, decision.index, decision.score, decision.reasoning])
	
	# Test SolverBot (with low lookahead for speed)
	decision = BotStrategies.solver_bot_choose(sim, 2)
	assert(decision.action_type in ["road", "bank"])
	assert(decision.index >= 0)
	print("SolverBot: %s %d (score: %.2f) - %s" % [decision.action_type, decision.index, decision.score, decision.reasoning])
	
	# Test strategy factory
	for i in range(4):
		var strat = BotStrategies.get_strategy(BotStrategies.StrategyType(i))
		assert(strat != null)
		var name = BotStrategies.get_strategy_name(BotStrategies.StrategyType(i))
		print("Strategy %d: %s" % [i, name])
	
	print("✓ Bot Strategies test passed")


func test_bot_runner() -> void:
	print("\n--- Test: Bot Runner ---")
	
	var runner = BotRunner.new()
	runner.max_steps_per_game = 100
	runner.collect_detailed_metrics = true
	runner.track_move_sequence = true
	runner.track_bank_usage_per_step = true
	
	# Test each strategy with 2 runs
	var strat_types = [0, 1, 3]  # Random, Greedy, Heuristic (skip Solver for speed)
	for strat_type in strat_types:
		runner.set_strategy(strat_type)
		var results = runner.run_level(LevelData.create_test_level(), 2, strat_type)
		
		assert(results.size() == 2)
		for i in range(results.size()):
			var result = results[i]
			assert(result.has("won"))
			assert(result.has("total_moves"))
			assert(result.has("max_bank_usage"))
			assert(result.has("stars"))
			assert(result.strategy == BotStrategies.get_strategy_name(BotStrategies.StrategyType(strat_type)))
			print("  %s Run %d: won=%s, moves=%d, bank=%d, stars=%d, reason=%s" % [
				result.strategy, i, result.won, result.total_moves, result.max_bank_usage, result.stars, result.end_reason
			])
	
	# Test strategy override
	var results_override = runner.run_level(LevelData.create_test_level(), 1, 1)  # Force Greedy
	assert(results_override.size() == 1)
	assert(results_override[0].strategy == "GreedyBot")
	print("  Strategy override works: %s" % results_override[0].strategy)
	
	print("✓ Bot Runner test passed")


func test_batch_runner_small() -> void:
	print("\n--- Test: Batch Test Runner (Small) ---")
	
	var batch_runner = BatchTestRunner.new()
	batch_runner.levels_to_test = [LevelData.create_test_level()]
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
	var difficulty = batch_runner.analyze_level_difficulty(LevelData.create_test_level())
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
	
	files.sort_custom(Callable(self, "_sort_files_desc"))
	var latest = "user://test_results/%s" % files[0]
	print("  Using latest report: %s" % latest)
	
	var report_gen = TestReport.new()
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


func _sort_files_desc(a: String, b: String) -> int:
	# Timestamp format: batch_test_YYYY-MM-DD_HH-MM-SS.json
	if a > b: return -1
	if a < b: return 1
	return 0