extends Node
class_name Jokers

## Colorfolk - Joker System
## Implements jokers: Ek Bank, Çağır, Parti, Gözcü

enum JokerType {
	EK_BANK = 0,      # Ek Bank: +1 bank slot for this level
	CAGIR = 1,        # Çağır: Send a visible group from queue
	PARTI = 2,        # Parti: Bank group enters from inside out
	GOZCU = 3         # Gözcü: Show where a group will go
}

class JokerData:
	var type: int
	var used: bool = false
	var level_index: int = -1
	
	func _init(t: int):
		type = t

## Joker definitions
static const JOKER_DEFINITIONS = {
	JokerType.EK_BANK: {
		name: "Ek Bank",
		description: "Bu bölümde +1 bank yuvası kazandırır",
		icon: "bank_plus",
		max_per_game: 1
	},
	JokerType.CAGIR: {
		name: "Çağır",
		description: "Sıradaki görünen gruplardan birini hemen gönder",
		icon: "call",
		max_per_game: 3
	},
	JokerType.PARTI: {
		name: "Parti",
		description: "Banktaki bir grup, kendi rengindeki evlere içerden başlayarak girer",
		icon: "party",
		max_per_game: 2
	},
	JokerType.GOZCU: {
		name: "Gözcü",
		description: "Bir grubu basılı tutunca hangi evlere gireceğini gösterir (ilk 3 bölümde bedava)",
		icon: "eye",
		max_per_game: 3
	}
}

## Joker inventory per game session
class JokerInventory:
	var owned: Dictionary = {}  # JokerType -> count
	var used_this_level: Dictionary = {}  # JokerType -> bool
	
	func _init():
		for type in JokerType:
			owned[type] = 0
			used_this_level[type] = false
	
	func add_joker(type: int, count: int = 1) -> void:
		owned[type] = owned.get(type, 0) + count
	
	func use_joker(type: int, level_index: int) -> bool:
		if owned.get(type, 0) <= 0:
			return false
		if used_this_level.get(type, false):
			return false
		
		owned[type] -= 1
		used_this_level[type] = true
		return true
	
	func reset_level_usage() -> void:
		for type in JokerType:
			used_this_level[type] = false
	
	func can_use(type: int) -> bool:
		return owned.get(type, 0) > 0 and not used_this_level.get(type, false)
	
	func get_count(type: int) -> int:
		return owned.get(type, 0)

## Joker effects implementation
class JokerEffects:
	## Ek Bank: +1 bank slot for this level
	static func apply_ek_bank(level_data: LevelData) -> void:
		level_data.bank_slots += 1
		print("Ek Bank joker used: Bank slots increased to %d" % level_data.bank_slots)

	## Çağır: Send a visible group from queue
	static func apply_cagir(simulation: Simulation, queue_index: int) -> bool:
		var upcoming = simulation.get_upcoming_groups()
		if upcoming.size() == 0:
			return false
		
		if queue_index < 0 or queue_index >= upcoming.size():
			return false
		
		var group = upcoming[queue_index]
		upcoming.remove_at(queue_index)
		
		# Add to road (end)
		group.position_on_road = 0.0
		simulation.road_groups.append(group)
		
		print("Çağır joker used: Sent group %d from queue" % queue_index)
		return true

	## Parti: Bank group enters from inside out
	static func apply_parti(simulation: Simulation, bank_index: int, level: LevelData) -> bool:
		var bank_groups = simulation.get_bank_groups()
		if bank_index < 0 or bank_index >= bank_groups.size():
			return false
		
		var group = bank_groups[bank_index]
		bank_groups.remove_at(bank_index)
		
		# Process with PARTI logic: enters from inside out (last matching house first)
		var result = _process_parti_lap(level, group)
		
		if result.remaining > 0:
			# Remaining go back to bank
			if simulation.bank_groups.size() < level.bank_slots:
				var bank_group = group.duplicate()
				bank_group.remaining = result.remaining
				simulation.bank_groups.append(bank_group)
		
		print("Parti joker used: Bank group %d sent with inside-out logic" % bank_index)
		return true
	
	static func _process_parti_lap(level: LevelData, group: Dictionary) -> Dictionary:
		var color_index = group.color_index
		var count = group.count
		var remaining = count
		var placed = []
		
		# Traverse road backwards (inside out)
		for i in range(level.road_path.size() - 1, -1, -1):
			if remaining <= 0:
				break
			
			var road_pos = level.road_path[i]
			var visible = Simulation._get_visible_houses_from_road_static(level, level.houses, road_pos)
			
			# Reverse visible houses (inside out)
			for house in visible:
				if remaining <= 0:
					break
				
				if house.color_index == color_index and not house.completed:
					var space_left = house.cells.size() - house.filled_cells
					var entering = min(1, remaining, space_left)
					
					house.filled_cells += entering
					remaining -= entering
					placed.append({"house_id": house.id, "count": entering})
					
					if house.filled_cells >= house.cells.size():
						house.completed = true
					
					break
		
		return {"remaining": remaining, "placed": placed, "group_id": group.id}

	## Gözcü: Show where a group will go
	static func apply_gozcu(simulation: Simulation, road_index: int, level: LevelData) -> Dictionary:
		var road_groups = simulation.get_road_groups()
		if road_index < 0 or road_index >= road_groups.size():
			return {"valid": false, "message": "Invalid group index"}
		
		var group = road_groups[road_index]
		var preview = {"group": group, "placements": []}
		
		# Simulate where this group would place characters
		var temp_houses = level.houses.duplicate(true)
		var remaining = group.count
		
		for road_pos in level.road_path:
			if remaining <= 0:
				break
			
			var visible = Simulation._get_visible_houses_from_road_static(level, temp_houses, road_pos)
			
			for house in temp_houses:
				if remaining <= 0:
					break
				if house.color_index == group.color_index and not house.completed:
					var space_left = house.cells.size() - house.filled_cells
					var entering = min(1, remaining, space_left)
					
					preview.placements.append({
						"house_id": house.id,
						"house_pos": house.cells[0],
						"entering": entering
					})
					
					remaining -= entering
					break
		
		preview["remaining"] = remaining
		preview["valid"] = true
		return preview