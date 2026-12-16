extends RefCounted
class_name M2LevelData

## Colorfolk - M2 Level Data Extension
## Extends LevelData with M2-specific fields

class M2LevelData:
	var base_level: LevelData
	var door_houses: Array[Dictionary] = []
	var hand_holding_groups: Array[Dictionary] = []
	var hooded_groups: Array[Dictionary] = []
	var joker_counts: Dictionary = {}  # JokerType -> count
	var powerup_rewards: Array[Dictionary] = []
	var m2_metadata: Dictionary = {}

func _init(base: LevelData = null):
	if base:
		base_level = base
	else:
		base_level = LevelData.new()

func to_base_level() -> LevelData:
	return base_level

func from_base_level(level: LevelData) -> M2LevelData:
	var m2 = M2LevelData.new()
	m2.base_level = level
	return m2