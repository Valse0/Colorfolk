extends Node
class_name DoorHouse

## Colorfolk - Door House Mechanic (M2)
## Implements houses with doors that only allow entry from the door direction

## Door directions (matching road directions)
const DOOR_UP = Vector2i(0, -1)
const DOOR_DOWN = Vector2i(0, 1)
const DOOR_LEFT = Vector2i(-1, 0)
const DOOR_RIGHT = Vector2i(1, 0)

class DoorHouseData:
	var base_house: Dictionary
	var door_direction: Vector2i
	var door_cell: Vector2i  # Cell where door is located
	
	func _init(base: Dictionary, direction: Vector2i, door_cell: Vector2i):
		base_house = base
		door_direction = direction
		door_cell = door_cell

func _ready() -> void:
	pass

## Check if a character can enter this house from a given road position
## Returns true if the character can enter through the door
static func can_enter_from_road(house_data: Dictionary, road_pos: Vector2i, level: LevelData) -> bool:
	if not house_data.has("door_direction"):
		# No door = regular house, can enter from any direction
		return true
	
	var door_dir = house_data.door_direction
	var door_cell = house_data.door_cell
	
	# Check if the road position is adjacent to the door cell
	# and the direction from road to door matches the door direction
	var diff = door_cell - road_pos
	
	# Must be adjacent (manhattan distance = 1)
	if abs(diff.x) + abs(diff.y) != 1:
		return false
	
	# Direction from road to door must match door direction
	# diff = door - road, so if diff matches door_dir, character is coming from correct side
	return diff == door_dir

## Get the door cell for a house
static func get_door_cell(house_data: Dictionary) -> Vector2i:
	if house_data.has("door_cell"):
		return house_data.door_cell
	return Vector2i(0, 0)

## Get the door direction for a house
static func get_door_direction(house_data: Dictionary) -> Vector2i:
	if house_data.has("door_direction"):
		return house_data.door_direction
	return Vector2i(0, 0)

## Create a door house data structure
static func create_door_house(base_house: Dictionary, door_direction: Vector2i, door_cell: Vector2i) -> Dictionary:
	var result = base_house.duplicate(true)
	result.door_direction = door_direction
	result.door_cell = door_cell
	return result

## Generate door house for a given level
static func generate_door_house(level: LevelData, house_id: int, door_direction: Vector2i) -> Dictionary:
	var house = level.houses[house_id]
	
	# Find a valid door cell on the house perimeter
	var door_cell = _find_door_cell(house, door_direction, level)
	if door_cell == Vector2i(0, 0):
		push_error("Could not find valid door cell for house %d" % house_id)
		return null
	
	return create_door_house(house, door_direction, door_cell)

static func _find_door_cell(house: Dictionary, direction: Vector2i, level: LevelData) -> Vector2i:
	# Check each cell of the house
	for cell in house.cells:
		# Check adjacent cell in the door direction
		var adjacent = cell + direction
		
		# Must be a road cell
		if adjacent in level.road_path:
			# Check that it's not overlapping another house
			var valid = true
			for other_house in level.houses:
				if other_house.id != house.id:
					if adjacent in other_house.cells:
						valid = false
						break
			
			if valid:
				return cell
	
	return Vector2i(0, 0)

## Check if two door houses block each other
static func check_door_conflicts(level: LevelData) -> Array[String]:
	var errors = []
	
	var door_houses = []
	for house in level.houses:
		if house.has("door_direction"):
			door_houses.append(house)
	
	for i in range(door_houses.size()):
		for j in range(i + 1, door_houses.size()):
			var h1 = door_houses[i]
			var h2 = door_houses[j]
			
			# Check if doors face each other and block
			if h1.door_cell == h2.door_cell:
				errors.append("Door houses %d and %d share the same door cell" % [h1.id, h2.id])
			
			# Check if door of h1 leads into h2
			if h2.cells.has(h1.door_cell + h1.door_direction):
				errors.append("Door of house %d leads into house %d" % [h1.id, h2.id])
	
	return errors