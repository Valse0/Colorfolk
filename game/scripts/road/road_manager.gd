extends Node3D
class_name RoadManager

## Colorfolk - Yol Yöneticisi
## Yol döngüsünü oluşturur ve karakterlerin yol üzerindeki pozisyonlarını hesaplar.

signal road_created(path_length: float)

@export var road_tile_scene: PackedScene
@export var road_width: float = 1.0

var _road_tiles: Array[Node3D] = []
var _road_path: Array[Vector2i] = []
var _path_length: float = 0.0
var _grid_size: Vector2i = Vector2i(6, 6)

func create_road(path: Array[Vector2i], grid_size: Vector2i) -> void:
	clear_road()
	_road_path = path.duplicate()
	_grid_size = grid_size
	
	if not road_tile_scene:
		push_error("Road tile scene not assigned!")
		return
	
	var grid_center = Vector3(grid_size.x * 0.5 - 0.5, 0, grid_size.y * 0.5 - 0.5)
	
	for i in range(_road_path.size()):
		var cell = _road_path[i]
		var tile = road_tile_scene.instantiate()
		tile.name = "RoadTile_%d" % i
		
		var pos = Vector3(cell.x, 0, cell.y) - grid_center
		tile.position = pos
		
		# Döşeme yönünü ayarla (bir sonraki hücreye göre)
		if i < _road_path.size() - 1:
			var next_cell = _road_path[i + 1]
			var dir = Vector2(next_cell.x - cell.x, next_cell.y - cell.y)
			var angle = atan2(dir.x, dir.y)  # Z ekseni etrafında
			tile.rotation.y = angle
		
		add_child(tile)
		_road_tiles.append(tile)
	
	_path_length = _road_path.size()
	road_created.emit(_path_length)

## Yol pozisyonunu (0.0-1.0) dünya koordinatına çevir
func get_world_position(progress: float) -> Vector3:
	if _road_path.is_empty():
		return Vector3.ZERO
	
	var grid_center = Vector3(_grid_size.x * 0.5 - 0.5, 0, _grid_size.y * 0.5 - 0.5)
	var total_segments = _road_path.size()
	var exact_index = progress * total_segments
	var segment_index = int(floor(exact_index)) % total_segments
	var segment_progress = exact_index - floor(exact_index)
	
	var current_cell = _road_path[segment_index]
	var next_index = (segment_index + 1) % total_segments
	var next_cell = _road_path[next_index]
	
	var current_pos = Vector3(current_cell.x, 0, current_cell.y) - grid_center
	var next_pos = Vector3(next_cell.x, 0, next_cell.y) - grid_center
	
	return current_pos.lerp(next_pos, segment_progress)

## Yol yönünü al (ilerleme yönü)
func get_road_direction(progress: float) -> Vector3:
	if _road_path.is_empty():
		return Vector3(1, 0, 0)
	
	var total_segments = _road_path.size()
	var exact_index = progress * total_segments
	var segment_index = int(floor(exact_index)) % total_segments
	var next_index = (segment_index + 1) % total_segments
	
	var current_cell = _road_path[segment_index]
	var next_cell = _road_path[next_index]
	
	var dir = Vector3(next_cell.x - current_cell.x, 0, next_cell.y - current_cell.y)
	return dir.normalized()

## Yol döngüsünün toplam uzunluğu
func get_path_length() -> float:
	return _path_length

func clear_road() -> void:
	for tile in _road_tiles:
		if tile.is_inside_tree():
			tile.queue_free()
	_road_tiles.clear()
	_road_path.clear()
	_path_length = 0.0