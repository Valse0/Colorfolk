extends Node
class_name LevelValidatorTest

## Colorfolk - Level Validator Test
## Validates all 10 levels.

@onready var validator = LevelValidator

func _ready() -> void:
	run_all_tests()

func run_all_tests() -> void:
	print("=== Colorfolk Level Validation Tests ===")
	
	var results = LevelValidator.validate_all_levels("res://levels/")
	LevelValidator.print_validation_report(results)
	
	# Check all levels are valid and solvable
	var all_valid = true
	var all_solvable = true
	
	for r in results:
		if not r.valid:
			print("ERROR: %s is not valid" % r.level_file)
			all_valid = false
		if not r.solvable:
			print("ERROR: %s is not solvable" % r.level_file)
			all_solvable = false
	
	assert(all_valid == true)
	assert(all_solvable == true)
	
	print("\n✓ All 10 levels are valid and solvable!")