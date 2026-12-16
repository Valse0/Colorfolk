extends Node
class_name BotInfrastructureTest

## Colorfolk - Bot Infrastructure Test
## Tests the bot system with various strategies

@onready var solver = Solver.new()

func _ready() -> void:
	call_deferred("run_bot_tests")

func run_bot_tests() -> void:
	print("=== Colorfolk Bot Infrastructure Tests ===")
	
	test_random_bot()
	test_greedy_bot()
	test_solver_bot()
	test_heuristic_bot()
	test_batch_runner()
	
	print("\n=== All Bot Tests Completed ===")
	quit(0)

func test_random_bot() -> void:
	print("\n--- Test: RandomBot ---")
	
	var level = load("res://levels/level_01.tres")
	var bot = RandomBot.new()
	var result = bot.play(level, solver)
	
	print("RandomBot result: %s" % result)
	assert(result.has("won"))
	assert(result.has("moves"))
	assert(result.has("time_ms"))
	print("✓ RandomBot test passed")

func test_greedy_bot() -> void:
	print("\n--- Test: GreedyBot ---")
	
	var level = load("res://levels/level_01.tres")
	var bot = GreedyBot.new()
	var result = bot.play(level, solver)
	
	print("GreedyBot result: %s" % result)
	assert(result.has("won"))
	assert(result.has("moves"))
	print("✓ GreedyBot test passed")

func test_solver_bot() -> void:
	print("\n--- Test: SolverBot ---")
	
	var level = load("res://levels/level_01.tres")
	var bot = SolverBot.new()
	var result = bot.play(level, solver)
	
	print("SolverBot result: %s" % result)
	assert(result.has("won"))
	assert(result.has("moves"))
	print("✓ SolverBot test passed")

func test_heuristic_bot() -> void:
	print("\n--- Test: HeuristicBot ---")
	
	var level = load("res://levels/level_01.tres")
	var bot = HeuristicBot.new()
	var result = bot.play(level, solver)
	
	print("HeuristicBot result: %s" % result)
	assert(result.has("won"))
	assert(result.has("moves"))
	print("✓ HeuristicBot test passed")

func test_batch_runner() -> void:
	print("\n--- Test: BatchTestRunner ---")
	
	var levels = []
	for i in range(1, 11):
		var path = "res://levels/level_%02d.tres" % i
		var level = load(path)
		if level:
			levels.append(level)
	
	var strategies = [RandomBot.new(), GreedyBot.new(), SolverBot.new()]
	var runner = BatchTestRunner.new()
	var results = runner.run_batch(levels, strategies, 3)
	
	print("Batch results: %d total runs" % results.size())
	
	var report = BatchTestRunner.generate_report(results)
	print("%s" % report)
	
	assert(results.size() == 10 * 3 * 3)  # 10 levels * 3 strategies * 3 runs
	print("✓ BatchTestRunner test passed")