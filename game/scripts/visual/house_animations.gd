extends Node
class_name HouseAnimations

## Colorfolk - House Completion Animations
## Implements the "house jumps once, belt opens" animation per PLAN.md

## Animation constants (per colorfolk-hareket skill)
const JUMP_HEIGHT = 0.3
const JUMP_DURATION_UP = 0.3
const JUMP_DURATION_DOWN = 0.4
const BELT_OPEN_DURATION = 0.5
const WINDOW_LIGHT_DURATION = 0.5
const TRANS_QUINT = 3  # TRANS_QUINT for strong ease-out
const EASE_OUT = 2    # EASE_OUT for entering/exiting

## House completion animation
static func play_completion_animation(house_node: Node3D, color_index: int, palette: ColorPalette) -> void:
	var tween = house_node.create_tween()
	tween.set_parallel(true)
	
	# 1. House jumps once (up then down with spring)
	tween.tween_property(house_node, "position:y", house_node.position.y + JUMP_HEIGHT, JUMP_DURATION_UP)
		.set_trans(Tween.TRANS_SPRING)
		.set_ease(Tween.EASE_OUT)
	tween.tween_property(house_node, "position:y", house_node.position.y, JUMP_DURATION_DOWN)
		.set_trans(Tween.TRANS_SPRING)
		.set_ease(Tween.EASE_OUT)
	
	# 2. Belt/roof opens - material progress transition
	for child in house_node.get_children():
		if child is MeshInstance3D and child.material_override:
			var mat = child.material_override
			if mat is ShaderMaterial:
				# Progress 0.0 -> 1.0 (faded to vibrant)
				tween.tween_property(mat, "shader_parameter/progress", 1.0, BELT_OPEN_DURATION)
					.set_trans(Tween.TRANS_QUINT)
					.set_ease(Tween.EASE_OUT)
				
				# Window lights turn on
				var window_lit = palette.get_window_lit_color(color_index)
				tween.tween_property(mat, "shader_parameter/window_color", window_lit, WINDOW_LIGHT_DURATION)
					.set_trans(Tween.TRANS_QUINT)
					.set_ease(Tween.EASE_OUT)
	
	# 3. Camera shake (subtle) - optional
	# _add_camera_shake(tween)

## Character enter animation
static func play_character_enter(mesh_instance: MultiMeshInstance3D, instance_index: int, target_pos: Vector3) -> void:
	var tween = mesh_instance.create_tween()
	
	# Move to house entrance
	var start_pos = mesh_instance.multimesh.get_instance_transform(instance_index).origin
	tween.tween_property(mesh_instance.multimesh, "instance_transform/" + str(instance_index) + "/origin", target_pos, 0.5)
		.set_trans(Tween.TRANS_QUINT)
		.set_ease(Tween.EASE_OUT)
	
	# Scale down slightly as entering
	tween.parallel().tween_property(mesh_instance.multimesh, "instance_transform/" + str(instance_index) + "/basis", Basis.IDENTITY.scaled(Vector3(0.8, 1.2, 0.8)), 0.3)
		.set_trans(Tween.TRANS_QUINT)
		.set_ease(Tween.EASE_OUT)
	
	# Disappear (fade out)
	tween.tween_property(mesh_instance.multimesh, "instance_color/" + str(instance_index), Color(1, 1, 1, 0), 0.3)
		.set_trans(Tween.TRANS_QUINT)
		.set_ease(Tween.EASE_OUT)

## Window light up sequence (staggered)
static func play_window_lights(house_node: Node3D, color_index: int, palette: ColorPalette) -> void:
	var window_lit = palette.get_window_lit_color(color_index)
	var tween = house_node.create_tween()
	
	var delay = 0.0
	for child in house_node.get_children():
		if child is MeshInstance3D and child.material_override:
			var mat = child.material_override
			if mat is ShaderMaterial:
				# Stagger window lights
				tween.tween_property(mat, "shader_parameter/window_color", window_lit, WINDOW_LIGHT_DURATION)
					.set_trans(Tween.TRANS_QUINT)
					.set_ease(Tween.EASE_OUT)
					.set_delay(delay)
				delay += 0.05

## Level completion camera pull back
static func play_level_complete_camera(camera: Camera3D, grid_size: Vector2i) -> void:
	var tween = camera.create_tween()
	
	var max_dim = max(grid_size.x, grid_size.y)
	var target_size = max_dim * 1.0
	var target_pos = Vector3(0, max_dim * 1.5, max_dim * 1.0)
	
	# Pull back camera
	tween.tween_property(camera, "size", target_size, 1.5)
		.set_trans(Tween.TRANS_QUINT)
		.set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(camera, "position", target_pos, 1.5)
		.set_trans(Tween.TRANS_QUINT)
		.set_ease(Tween.EASE_OUT)
	
	# Slight rotation for cinematic feel
	tween.parallel().tween_property(camera, "rotation", Vector3(-1.0, 0, 0), 1.5)
		.set_trans(Tween.TRANS_QUINT)
		.set_ease(Tween.EASE_OUT)

## Character celebration (when house completes)
static func play_character_celebration(mesh_instance: MultiMeshInstance3D, instance_indices: Array[int]) -> void:
	var tween = mesh_instance.create_tween()
	
	for idx in instance_indices:
		# Small jump animation
		var transform = mesh_instance.multimesh.get_instance_transform(idx)
		var start_pos = transform.origin
		
		tween.tween_property(mesh_instance.multimesh, "instance_transform/" + str(idx) + "/origin:y", start_pos.y + 0.2, 0.3)
			.set_trans(Tween.TRANS_SPRING)
			.set_ease(Tween.EASE_OUT)
		tween.tween_property(mesh_instance.multimesh, "instance_transform/" + str(idx) + "/origin:y", start_pos.y, 0.4)
			.set_trans(Tween.TRANS_SPRING)
			.set_ease(Tween.EASE_OUT)
		
		# Spin
		tween.parallel().tween_property(mesh_instance.multimesh, "instance_transform/" + str(idx) + "/basis", transform.basis.rotated(Vector3(0, 1, 0), 6.28), 1.0)
			.set_trans(Tween.TRANS_LINEAR)
			.set_ease(Tween.EASE_IN_OUT)

## Bank character waiting animation
static func play_bank_waiting(mesh_instance: MultiMeshInstance3D, instance_index: int, time: float) -> void:
	# Sway animation handled in character_multi_mesh.gd _process
	pass