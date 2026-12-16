extends MultiMeshInstance3D
class_name CharacterMultiMesh

## Colorfolk - Karakter Çizimi (MultiMeshInstance3D)
## 32 karakter tek draw call ile çizilir.

@export var max_characters: int = 32
@export var character_mesh: ArrayMesh
@export var character_material: ShaderMaterial

## Karakter verileri (GPU'ya gönderilecek)
var _character_data: Array[Dictionary] = []
var _instance_count: int = 0

## Animasyon parametreleri
var _time_accumulator: float = 0.0
@export var walk_speed: float = 2.0
@export var bounce_height: float = 0.15
@export var bounce_frequency: float = 8.0
@export var squash_amount: float = 0.2

func _ready() -> void:
	_setup_multi_mesh()
	
func _setup_multi_mesh() -> void:
	if not character_mesh:
		return
	
	multimesh = MultiMesh.new()
	multimesh.mesh = character_mesh
	# Godot: transform_format ve use_colors ancak instance_count == 0 iken
	# değiştirilebilir; instance_count en son ayarlanmalı.
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.instance_count = max_characters
	
	# Material ayarla
	if character_material:
		multimesh.mesh.surface_set_material(0, character_material)
	
	# Başlangıçta tüm instance'ları gizle (scale 0)
	for i in range(max_characters):
		multimesh.set_instance_transform(i, Transform3D.IDENTITY.scaled(Vector3(0.001, 0.001, 0.001)))
		multimesh.set_instance_color(i, Color(1, 1, 1, 0))
	
	_instance_count = 0

## Karakter ekle
func add_character(character_id: int, color: Color, start_position: Vector3, target_position: Vector3) -> bool:
	if _instance_count >= max_characters:
		return false
	
	var data = {
		"id": character_id,
		"instance_index": _instance_count,
		"color": color,
		"start_pos": start_position,
		"target_pos": target_position,
		"progress": 0.0,
		"state": "walking",  # walking, entering, celebrating, waiting
		"animation_offset": randf() * 3.14159,  # Rastgele faz için
	}
	
	_character_data.append(data)
	
	# Instance'ı görünür yap
	var transform = Transform3D.IDENTITY.translated(start_position)
	multimesh.set_instance_transform(_instance_count, transform)
	multimesh.set_instance_color(_instance_count, Color(color.r, color.g, color.b, 1.0))
	
	_instance_count += 1
	return true

## Karakteri güncelle
func update_character(character_id: int, progress: float, state: String = "") -> void:
	for data in _character_data:
		if data.id == character_id:
			data.progress = progress
			if state != "":
				data.state = state
			break

## Karakteri kaldır
func remove_character(character_id: int) -> void:
	var idx = -1
	for i in range(_character_data.size()):
		var data = _character_data[i]
		if data.id == character_id:
			idx = i
			break
	
	if idx == -1:
		return
	
	var instance_index = _character_data[idx].instance_index
	
	# Instance'ı gizle
	multimesh.set_instance_transform(instance_index, Transform3D.IDENTITY.scaled(Vector3(0.001, 0.001, 0.001)))
	multimesh.set_instance_color(instance_index, Color(1, 1, 1, 0))
	
	# Son instance'ı bu pozisyona taşı (swap-remove)
	if idx != _character_data.size() - 1:
		var last_data = _character_data[_character_data.size() - 1]
		last_data.instance_index = instance_index
		_character_data[idx] = last_data
		
		# Transform ve rengi kopyala
		var last_transform = multimesh.get_instance_transform(_character_data.size() - 1)
		var last_color = multimesh.get_instance_color(_character_data.size() - 1)
		multimesh.set_instance_transform(instance_index, last_transform)
		multimesh.set_instance_color(instance_index, last_color)
	
	_character_data.remove_at(idx)
	_instance_count -= 1

## Tüm karakterleri frame başı güncelle (procedural animasyon)
func _process(delta: float) -> void:
	_time_accumulator += delta
	
	for data in _character_data:
		var instance_index = data.instance_index
		var transform = multimesh.get_instance_transform(instance_index)
		
		# Pozisyon interpolasyonu
		var current_pos = data.start_pos.lerp(data.target_pos, data.progress)
		
		# Procedural yürüme animasyonu (zıplama + ezilme)
		var bounce = sin(_time_accumulator * bounce_frequency + data.animation_offset) * bounce_height
		var squash = 1.0 - abs(sin(_time_accumulator * bounce_frequency + data.animation_offset)) * squash_amount
		
		# State'e göre animasyon
		match data.state:
			"walking":
				transform.origin = current_pos + Vector3(0, bounce, 0)
				transform = transform.scaled(Vector3(squash, 1.0 / squash, squash))
			
			"entering":
				# Eve girerken eğilme/anima
				var enter_bounce = sin(data.progress * 3.14159) * 0.3
				transform.origin = current_pos + Vector3(0, enter_bounce, 0)
				transform = transform.scaled(Vector3(0.8, 1.2, 0.8))
			
			"celebrating":
				# Ev dolduğunda zıplama
				var celeb_bounce = sin(_time_accumulator * 10.0 + data.animation_offset) * 0.2
				transform.origin = current_pos + Vector3(0, celeb_bounce, 0)
			
			"waiting":
				# Bankta beklerken hafif sallanma
				var wait_sway = sin(_time_accumulator * 2.0 + data.animation_offset) * 0.05
				transform.origin = current_pos + Vector3(wait_sway, 0, 0)
		
		multimesh.set_instance_transform(instance_index, transform)

## Renk güncelle
func set_character_color(character_id: int, color: Color) -> void:
	for data in _character_data:
		if data.id == character_id:
			data.color = color
			multimesh.set_instance_color(data.instance_index, Color(color.r, color.g, color.b, 1.0))
			break

## Tüm karakterleri temizle
func clear_all() -> void:
	for i in range(_instance_count):
		multimesh.set_instance_transform(i, Transform3D.IDENTITY.scaled(Vector3(0.001, 0.001, 0.001)))
		multimesh.set_instance_color(i, Color(1, 1, 1, 0))
	_character_data.clear()
	_instance_count = 0