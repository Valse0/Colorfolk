extends Node
class_name SkinSystem

## Colorfolk - Skin System
## Manages character skins, unlocking, and customization

const SKIN_FILE = "user://skins.dat"

## Skin data
class SkinData:
	var id: int = 0
	var name: String = ""
	var description: String = ""
	var base_color: int = 0  # Base color index (0-7)
	var headpiece: String = ""  # Headpiece variant
	var texture_path: String = ""  # Path to skin texture
	var unlocked: bool = false
	var price: int = 0  # Price in coins
	var rarity: int = 1  # 1=Common, 2=Rare, 3=Epic, 4=Legendary

## Skin definitions
static const SKIN_DEFINITIONS = [
	# Base skins (one per color, unlocked by default)
	{id: 1, name: "Classic Red", description: "Classic red character", base_color: 0, headpiece: "ponpon", texture_path: "res://assets/models/characters/character_ponpon.glb", unlocked: true, price: 0, rarity: 1},
	{id: 2, name: "Classic Orange", description: "Classic orange character", base_color: 1, headpiece: "kep", texture_path: "res://assets/models/characters/character_kep.glb", unlocked: true, price: 0, rarity: 1},
	{id: 3, name: "Classic Yellow", description: "Classic yellow character", base_color: 2, headpiece: "yaprak", texture_path: "res://assets/models/characters/character_yaprak.glb", unlocked: true, price: 0, rarity: 1},
	{id: 4, name: "Classic Green", description: "Classic green character", base_color: 3, headpiece: "bere", texture_path: "res://assets/models/characters/character_bere.glb", unlocked: true, price: 0, rarity: 1},
	{id: 5, name: "Classic Blue", description: "Classic blue character", base_color: 4, headpiece: "anten", texture_path: "res://assets/models/characters/character_anten.glb", unlocked: true, price: 0, rarity: 1},
	{id: 6, name: "Classic Purple", description: "Classic purple character", base_color: 5, headpiece: "kristal", texture_path: "res://assets/models/characters/character_kristal.glb", unlocked: true, price: 0, rarity: 1},
	{id: 7, name: "Classic Pink", description: "Classic pink character", base_color: 6, headpiece: "kalp", texture_path: "res://assets/models/characters/character_kalp.glb", unlocked: true, price: 0, rarity: 1},
	{id: 8, name: "Classic Cyan", description: "Classic cyan character", base_color: 7, headpiece: "damla", texture_path: "res://assets/models/characters/character_damla.glb", unlocked: true, price: 0, rarity: 1},
	
	# Special skins (unlockable)
	{id: 9, name: "Golden", description: "Shiny golden character", base_color: 1, headpiece: "kalp", texture_path: "res://assets/models/characters/skin_golden.glb", unlocked: false, price: 5000, rarity: 4},
	{id: 10, name: "Rainbow", description: "Shifts colors while walking", base_color: 0, headpiece: "ponpon", texture_path: "res://assets/models/characters/skin_rainbow.glb", unlocked: false, price: 10000, rarity: 4},
	{id: 11, name: "Shadow", description: "Dark and mysterious", base_color: 5, headpiece: "bere", texture_path: "res://assets/models/characters/skin_shadow.glb", unlocked: false, price: 3000, rarity: 3},
	{id: 12, name: "Neon", description: "Glowing neon colors", base_color: 4, headpiece: "anten", texture_path: "res://assets/models/characters/skin_neon.glb", unlocked: false, price: 3000, rarity: 3},
	{id: 13, name: "Pastel", description: "Soft pastel colors", base_color: 6, headpiece: "yaprak", texture_path: "res://assets/models/characters/skin_pastel.glb", unlocked: false, price: 2000, rarity: 2},
	{id: 14, name: "Retro", description: "8-bit pixel style", base_color: 2, headpiece: "kep", texture_path: "res://assets/models/characters/skin_retro.glb", unlocked: false, price: 1500, rarity: 2},
	{id: 15, name: "Cyber", description: "Futuristic cyberpunk", base_color: 7, headpiece: "anten", texture_path: "res://assets/models/characters/skin_cyber.glb", unlocked: false, price: 4000, rarity: 3},
	{id: 16, name: "Royal", description: "Regal purple and gold", base_color: 5, headpiece: "kristal", texture_path: "res://assets/models/characters/skin_royal.glb", unlocked: false, price: 5000, rarity: 4},
]

## Skin state
class SkinState:
	var owned: Array[int] = []  # Owned skin IDs
	var equipped: int = 1  # Currently equipped skin ID
	var total_spent: int = 0

func _ready() -> void:
	pass

## Get all skins
static func get_all_skins() -> Array[Dictionary]:
	return SKIN_DEFINITIONS

## Get owned skins
static func get_owned_skins() -> Array[int]:
	var state = _load_state()
	return state.owned

## Get equipped skin
static func get_equipped_skin() -> int:
	var state = _load_state()
	return state.equipped

## Check if skin is owned
static func is_owned(skin_id: int) -> bool:
	var state = _load_state()
	return skin_id in state.owned

## Check if skin is unlocked
static func is_unlocked(skin_id: int) -> bool:
	for skin in SKIN_DEFINITIONS:
		if skin.id == skin_id:
			return skin.unlocked
	return false

## Get skin price
static func get_skin_price(skin_id: int) -> int:
	for skin in SKIN_DEFINITIONS:
		if skin.id == skin_id:
			return skin.price
	return 0

## Get skin rarity
static func get_skin_rarity(skin_id: int) -> int:
	for skin in SKIN_DEFINITIONS:
		if skin.id == skin_id:
			return skin.rarity
	return 1

## Buy skin
static func buy_skin(skin_id: int) -> Dictionary:
	var save = SaveSystem.load_game()
	var state = _load_state()
	
	if skin_id in state.owned:
		return {"success": false, "error": "Already owned"}
	
	var price = get_skin_price(skin_id)
	var coins = save.statistics.get("coins", 0)
	
	if coins < price:
		return {"success": false, "error": "Not enough coins"}
	
	# Deduct coins
	save.statistics.coins = coins - price
	save.statistics.total_spent = save.statistics.get("total_spent", 0) + price
	
	# Add to owned
	state.owned.append(skin_id)
	state.total_spent = state.total_spent + price
	
	# If first skin of this type, equip it
	if state.equipped == 1 and skin_id != 1:
		state.equipped = skin_id
	
	_save_state(state)
	SaveSystem.save_game(save)
	
	return {"success": true, "skin_id": skin_id}

## Equip skin
static func equip_skin(skin_id: int) -> bool:
	var state = _load_state()
	
	if not (skin_id in state.owned):
		return false
	
	state.equipped = skin_id
	_save_state(state)
	return true

## Get equipped skin data
static func get_equipped_skin_data() -> Dictionary:
	var equipped_id = get_equipped_skin()
	for skin in SKIN_DEFINITIONS:
		if skin.id == equipped_id:
			return skin
	return SKIN_DEFINITIONS[0]

## Get all available skins (owned + unlocked)
static func get_available_skins() -> Array[Dictionary]:
	var state = _load_state()
	var available = []
	
	for skin in SKIN_DEFINITIONS:
		var entry = skin.duplicate()
		entry.owned = skin_id in state.owned
		entry.equipped = (skin.id == state.equipped)
		available.append(entry)
	
	return available

static func _load_state() -> SkinState:
	var file = FileAccess.open("user://skins.dat", FileAccess.READ)
	if not file:
		var state = SkinState.new()
		state.owned = [1]  # Start with first skin
		state.equipped = 1
		return state
	
	var json = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json)
	if data.error != OK:
		var state = SkinState.new()
		state.owned = [1]
		state.equipped = 1
		return state
	
	var state = SkinState.new()
	state.owned = data.get("owned", [1])
	state.equipped = data.get("equipped", 1)
	state.total_spent = data.get("total_spent", 0)
	return state

static func _save_state(state: SkinState) -> void:
	var file = FileAccess.open("user://skins.dat", FileAccess.WRITE)
	if not file:
		push_error("Could not save skins state")
		return
	
	var dict = {
		"owned": state.owned,
		"equipped": state.equipped,
		"total_spent": state.total_spent
	}
	
	var json = JSON.stringify(dict, "\t")
	file.store_string(json)
	file.close()

## Get equipped skin color index
static func get_equipped_color_index() -> int:
	var equipped = get_equipped_skin_data()
	return equipped.base_color

## Get equipped skin headpiece
static func get_equipped_headpiece() -> String:
	var equipped = get_equipped_skin_data()
	return equipped.headpiece