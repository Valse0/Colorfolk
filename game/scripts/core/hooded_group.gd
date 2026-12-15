extends Node
class_name HoodedGroup

## Colorfolk - Hooded Groups (Kapüşonlu grup) (M2)
## Implements "Kapüşonlu grup" - color reveals when reaching front of queue

## Hooded group data
class HoodedGroupData:
	var base_group: Dictionary
	var revealed: bool = false
	var true_color: int = -1
	
	func _init(group: Dictionary):
		base_group = group.duplicate()
		true_color = group.color_index

## Check if a group is a hooded group
static func is_hooded(group: Dictionary) -> bool:
	return group.has("hooded") and group.hooded == true

## Reveal the true color when group reaches front of queue
static func reveal_color(group: Dictionary) -> void:
	if is_hooded(group) and not group.revealed:
		group.revealed = true
		group.color_index = group.true_color
		print("Hooded group revealed as color: %d" % group.color_index)

## Create a hooded group
static func create_hooded_group(color_index: int, count: int) -> Dictionary:
	return {
		color_index: 0,  # Hidden (gray)
		true_color: color_index,
		count: count,
		hooded: true,
		revealed: false
	}

## Process hooded group - reveal when at front of queue
static func process_hooded_groups(queues: Array) -> void:
	for queue in queues:
		if queue.size() > 0:
			var front = queue[0]
			if is_hooded(front) and not front.revealed:
				reveal_color(front)

## Get display color for hooded group (gray if hidden, true color if revealed)
static func get_display_color(group: Dictionary, palette: ColorPalette) -> Color:
	if is_hooded(group):
		if group.revealed:
			return palette.get_character_color(group.true_color)
		else:
			# Return gray for hidden
			return Color(0.5, 0.5, 0.5)
	return palette.get_character_color(group.color_index)

## Check if group is still hidden
static func is_hidden(group: Dictionary) -> bool:
	return is_hooded(group) and not group.revealed

## Get true color for logic (even if hidden)
static func get_true_color(group: Dictionary) -> int:
	if is_hooded(group):
		return group.true_color
	return group.color_index