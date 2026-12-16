extends Control
class_name LevelEditorUI

## Colorfolk - Level Editor UI
## Visual level editor for designing and testing levels

@onready var grid_container = %GridContainer
@onready var tool_palette = %ToolPalette
@onready var property_panel = %PropertyPanel
@onready var save_button = %SaveButton
@onready var load_button = %LoadButton
@onready var test_button = %TestButton
@onready var clear_button = %ClearButton
@onready var grid_size_selector = %GridSizeSelector
@onready var color_count_selector = %ColorCountSelector
@onready var bank_slots_selector = %BankSlotsSelector
@onready var status_label = %StatusLabel

## Signals
signal level_saved(level_data: LevelData)
signal level_tested(level_data: LevelData)
signal closed

## Tool types
enum ToolType {
	SELECT = 0,
	ROAD = 1,
	HOUSE = 2,
	ERASER = 3,
	DOOR = 4,
	HAND_HOLDING = 5,
	HOODED = 6,
	JOKER = 7
}

var current_tool: int = ToolType.SELECT
var current_house_shape: String = "kulube"
var current_house_color: int = 0
var current_door_direction: Vector2i = Vector2i(0, -1)
var grid_size: Vector2i = Vector2i(8, 8)
var color_count: int = 3
var bank_slots: int = 4
var max_group_size: int = 8

var grid_data: Dictionary = {}  # cell -> {type, data}
var road_path: Array[Vector2i] = []
var houses: Array[Dictionary] = []
var selected_cell: Vector2i = Vector2i(-1, -1)

func _ready() -> void:
	save_button.pressed.connect(_on_save_pressed)
	load_button.pressed.connect(_on_load_pressed)
	test_button.pressed.connect(_on_test_pressed)
	clear_button.pressed.connect(_on_clear_pressed)
	grid_size_selector.value_changed.connect(_on_grid_size_changed)
	color_count_selector.value_changed.connect(_on_color_count_changed)
	bank_slots_selector.value_changed.connect(_on_bank_slots_changed)
	
	_init_tool_palette()
	_init_grid()
	_refresh_grid()

func _init_tool_palette() -> void:
	for child in tool_palette.get_children():
		child.queue_free()
	
	var tools = [
		{name: "Select", type: ToolType.SELECT, icon: "cursor"},
		{name: "Road", type: ToolType.ROAD, icon: "road"},
		{name: "House", type: ToolType.HOUSE, icon: "house"},
		{name: "Eraser", type: ToolType.ERASER, icon: "eraser"},
		{name: "Door", type: ToolType.DOOR, icon: "door"},
		{name: "Hand-holding", type: ToolType.HAND_HOLDING, icon: "hand_holding"},
		{name: "Hooded", type: ToolType.HOODED, icon: "hood"},
		{name: "Joker", type: ToolType.JOKER, icon: "joker"},
	]
	
	for tool in tools:
		var btn = Button.new()
		btn.text = tool.name
		btn.custom_minimum_size = Vector2(100, 40)
		btn.theme_override_font_size = 14
		btn.toggle_mode = true
		btn.pressed.connect(_on_tool_selected.bind(tool.type))
		tool_palette.add_child(btn)

func _init_grid() -> void:
	grid_container.columns = grid_size.x
	for child in grid_container.get_children():
		child.queue_free()
	
	for y in range(grid_size.y):
		for x in range(grid_size.x):
			var btn = Button.new()
			btn.custom_minimum_size = Vector2(40, 40)
			btn.name = "Cell_%d_%d" % [x, y]
			btn.pressed.connect(_on_cell_pressed.bind(Vector2i(x, y)))
			grid_container.add_child(btn)
			grid_data["%d,%d" % [x, y]] = {type: ToolType.SELECT, data: {}}

func _refresh_grid() -> void:
	for y in range(grid_size.y):
		for x in range(grid_size.x):
			var key = "%d,%d" % [x, y]
			var btn = grid_container.get_node("Cell_%d_%d" % [x, y])
			if not btn:
				continue
			
			var data = grid_data.get(key, {type: ToolType.SELECT, data: {}})
			
			# Update button appearance based on type
			match data.type:
				ToolType.ROAD:
					btn.add_theme_stylebox_override("normal", _get_road_stylebox())
					btn.text = "🛣️"
				ToolType.HOUSE:
					var house_data = data.data
					var color = ColorPalette.new().get_character_color(house_data.get("color", 0))
					btn.add_theme_color_override("font_color", color)
					btn.text = "🏠"
				ToolType.DOOR:
					btn.text = "🚪"
				ToolType.HAND_HOLDING:
					btn.text = "🤝"
				ToolType.HOODED:
					btn.text = "🧥"
				ToolType.JOKER:
					btn.text = "🃏"
				_:
					btn.add_theme_stylebox_override("normal", _get_empty_stylebox())
					btn.text = ""
			
			if Vector2i(x, y) == selected_cell:
				btn.add_theme_stylebox_override("focus", _get_selected_stylebox())

func _get_empty_stylebox() -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.15, 0.15, 0.18, 1)
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_color = Color(0.3, 0.3, 0.35)
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	return sb

func _get_road_stylebox() -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.2, 0.2, 0.25, 1)
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_color = Color(0.4, 0.4, 0.45)
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	return sb

func _get_selected_stylebox() -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.2, 0.4, 0.6, 0.5)
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_color = Color(0.3, 0.7, 1.0)
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	return sb

func _on_tool_selected(tool_type: int) -> void:
	current_tool = tool_type
	status_label.text = "Tool: %s" % _get_tool_name(tool_type)

func _get_tool_name(type: int) -> String:
	match type:
		ToolType.SELECT: return "Select"
		ToolType.ROAD: return "Road"
		ToolType.HOUSE: return "House (%s)" % current_house_shape
		ToolType.ERASER: return "Eraser"
		ToolType.DOOR: return "Door"
		ToolType.HAND_HOLDING: return "Hand-holding"
		ToolType.HOODED: return "Hooded"
		ToolType.JOKER: return "Joker"
		_: return "Unknown"

func _on_cell_pressed(cell: Vector2i) -> void:
	var key = "%d,%d" % [cell.x, cell.y]
	var data = grid_data.get(key, {type: ToolType.SELECT, data: {}})
	
	match current_tool:
		ToolType.SELECT:
			selected_cell = cell
			_refresh_property_panel(data)
		
		ToolType.ROAD:
			_set_cell_road(cell)
		
		ToolType.HOUSE:
			_set_cell_house(cell)
		
		ToolType.ERASER:
			_clear_cell(cell)
		
		ToolType.DOOR:
			_set_cell_door(cell)
		
		ToolType.HAND_HOLDING:
			_toggle_hand_holding(cell)
		
		ToolType.HOODED:
			_toggle_hooded(cell)
		
		ToolType.JOKER:
			_set_cell_joker(cell)
	
	_refresh_grid()
	_refresh_property_panel(grid_data.get("%d,%d" % [cell.x, cell.y], {}))

func _set_cell_road(cell: Vector2i) -> void:
	var key = "%d,%d" % [cell.x, cell.y]
	grid_data[key] = {type: ToolType.ROAD, data: {}}
	
	# Update road path
	if cell not in road_path:
		road_path.append(cell)

func _set_cell_house(cell: Vector2i) -> void:
	var key = "%d,%d" % [cell.x, cell.y]
	grid_data[key] = {
		type: ToolType.HOUSE,
		data: {
			shape: current_house_shape,
			color: current_house_color,
			door_direction: current_door_direction,
			hand_holding: false,
			hooded: false
		}
	}
	houses.append({
		cell: cell,
		shape: current_house_shape,
		color: current_house_color
	})

func _set_cell_door(cell: Vector2i) -> void:
	var key = "%d,%d" % [cell.x, cell.y]
	var data = grid_data.get(key, {type: ToolType.HOUSE, data: {}})
	data.data.door_direction = current_door_direction
	grid_data[key] = data

func _toggle_hand_holding(cell: Vector2i) -> void:
	var key = "%d,%d" % [cell.x, cell.y]
	var data = grid_data.get(key, {type: ToolType.HOUSE, data: {}})
	data.data.hand_holding = not data.data.get("hand_holding", false)
	grid_data[key] = data

func _toggle_hooded(cell: Vector2i) -> void:
	var key = "%d,%d" % [cell.x, cell.y]
	var data = grid_data.get(key, {type: ToolType.HOUSE, data: {}})
	data.data.hooded = not data.data.get("hooded", false)
	grid_data[key] = data

func _set_cell_joker(cell: Vector2i) -> void:
	# Joker placement for level
	var key = "%d,%d" % [cell.x, cell.y]
	grid_data[key] = {type: ToolType.JOKER, data: {type: "joker_spawn"}}

func _clear_cell(cell: Vector2i) -> void:
	var key = "%d,%d" % [cell.x, cell.y]
	grid_data[key] = {type: ToolType.SELECT, data: {}}
	
	if cell in road_path:
		road_path.erase(cell)
	
	# Remove from houses
	for i in range(houses.size() - 1, -1, -1):
		if houses[i].cell == cell:
			houses.remove_at(i)
			break

func _refresh_property_panel(data: Dictionary) -> void:
	for child in property_panel.get_children():
		child.queue_free()
	
	var type = data.get("type", ToolType.SELECT)
	match type:
		ToolType.ROAD:
			var label = Label.new()
			label.text = "Road Cell"
			property_panel.add_child(label)
		
		ToolType.HOUSE:
			var house_data = data.data
			var shape_label = Label.new()
			shape_label.text = "Shape: %s" % house_data.get("shape", "kulube")
			property_panel.add_child(shape_label)
			
			var color_label = Label.new()
			color_label.text = "Color: %d" % house_data.get("color", 0)
			property_panel.add_child(color_label)
			
			var door_cb = CheckButton.new()
			door_cb.text = "Has Door"
			door_cb.button_pressed = house_data.get("door_direction", Vector2i(0,0)) != Vector2i(0,0)
			door_cb.toggled.connect(_on_door_toggled)
			property_panel.add_child(door_cb)
			
			var hh_cb = CheckButton.new()
			hh_cb.text = "Hand-holding"
			hh_cb.button_pressed = house_data.get("hand_holding", false)
			hh_cb.toggled.connect(_on_hand_holding_toggled)
			property_panel.add_child(hh_cb)
			
			var hooded_cb = CheckButton.new()
			hooded_cb.text = "Hooded Group"
			hooded_cb.button_pressed = house_data.get("hooded", false)
			hooded_cb.toggled.connect(_on_hooded_toggled)
			property_panel.add_child(hooded_cb)
		
		ToolType.JOKER:
			var label = Label.new()
			label.text = "Joker Spawn Point"
			property_panel.add_child(label)

func _on_door_toggled(pressed: bool) -> void:
	if selected_cell != Vector2i(-1, -1):
		var key = "%d,%d" % [selected_cell.x, selected_cell.y]
		var data = grid_data.get(key, {type: ToolType.HOUSE, data: {}})
		data.data.door_direction = current_door_direction if pressed else Vector2i(0,0)
		grid_data[key] = data
		_refresh_grid()

func _on_hand_holding_toggled(pressed: bool) -> void:
	if selected_cell != Vector2i(-1, -1):
		var key = "%d,%d" % [selected_cell.x, selected_cell.y]
		var data = grid_data.get(key, {type: ToolType.HOUSE, data: {}})
		data.data.hand_holding = pressed
		grid_data[key] = data
		_refresh_grid()

func _on_hooded_toggled(pressed: bool) -> void:
	if selected_cell != Vector2i(-1, -1):
		var key = "%d,%d" % [selected_cell.x, selected_cell.y]
		var data = grid_data.get(key, {type: ToolType.HOUSE, data: {}})
		data.data.hooded = pressed
		grid_data[key] = data
		_refresh_grid()

func _on_grid_size_changed(value: float) -> void:
	grid_size.x = int(value)
	_init_grid()
	_refresh_grid()

func _on_color_count_changed(value: float) -> void:
	color_count = int(value)

func _on_bank_slots_changed(value: float) -> void:
	bank_slots = int(value)

func _on_save_pressed() -> void:
	var level = _create_level_data()
	var path = "user://levels/custom_level_%d.tres" % Time.get_unix_time_from_system()
	ResourceSaver.save(level, path)
	status_label.text = "Level saved to %s" % path
	level_saved.emit(level)

func _on_load_pressed() -> void:
	# Open file dialog
	var dialog = FileDialog.new()
	add_child(dialog)
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	# dialog.filters = ["*.tres"]
	# dialog.current_dir = "user://levels/"
	dialog.file_selected.connect(_on_level_file_selected)
	dialog.popup_centered()

func _on_level_file_selected(path: String) -> void:
	var level = load(path)
	if level:
		_load_level_data(level)
		status_label.text = "Level loaded from %s" % path

func _load_level_data(level: LevelData) -> void:
	# Clear current
	_clear_all()
	
	grid_size = level.grid_size
	color_count = level.color_count
	bank_slots = level.bank_slots
	max_group_size = level.max_group_size
	
	_init_grid()
	
	# Load road
	road_path = level.road_path.duplicate()
	for cell in road_path:
		var key = "%d,%d" % [cell.x, cell.y]
		grid_data[key] = {type: ToolType.ROAD, data: {}}
	
	# Load houses
	for house_data in level.houses:
		for cell in house_data.cells:
			var key = "%d,%d" % [cell.x, cell.y]
			grid_data[key] = {
				type: ToolType.HOUSE,
				data: {
					shape: house_data.shape_type,
					color: house_data.color_index,
					door_direction: house_data.get("door_direction", Vector2i(0,0)),
					hand_holding: house_data.get("hand_holding", false),
					hooded: house_data.get("hooded", false)
				}
			}
	
	_refresh_grid()

func _on_test_pressed() -> void:
	var level = _create_level_data()
	var validation = LevelValidator.validate(level)
	
	if not validation.valid:
		status_label.text = "Validation failed: %s" % validation.errors
		return
	
	if not validation.solvable:
		status_label.text = "Level not solvable!"
		return
	
	level_tested.emit(level)
	status_label.text = "Level tested successfully! Solvable: %s" % validation.solvable

func _on_clear_pressed() -> void:
	_clear_all()
	_init_grid()
	_refresh_grid()
	status_label.text = "Level cleared"

func _clear_all() -> void:
	grid_data.clear()
	road_path.clear()
	houses.clear()
	selected_cell = Vector2i(-1, -1)

func _create_level_data() -> LevelData:
	var level = LevelData.new()
	level.level_index = 0
	level.grid_size = grid_size
	level.color_count = color_count
	level.bank_slots = bank_slots
	level.max_group_size = max_group_size
	level.road_path = road_path.duplicate()
	
	# Convert houses
	level.houses = []
	for house in houses:
		level.houses.append({
			id: houses.find(house),
			cells: house.cells.duplicate(),
			color_index: house.color,
			shape_type: house.shape,
			door_direction: house.get("door_direction", Vector2i(0,0)),
			hand_holding: house.get("hand_holding", false),
			hooded: house.get("hooded", false)
		})
	
	# Generate initial/upcoming groups based on houses
	level.initial_groups = []
	level.upcoming_groups = []
	level.target_win_rate_first_try = 0.5
	
	return level

func _on_close_pressed() -> void:
	closed.emit()