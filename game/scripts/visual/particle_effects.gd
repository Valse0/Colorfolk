extends Node
class_name ParticleEffects

## Colorfolk - Particle Effects
## Implements visual juice: house completion particles, character effects, etc.

## House completion burst effect
static func create_house_completion_burst(position: Vector3, color: Color, parent: Node) -> GpuParticles3D:
	var particles = GpuParticles3D.new()
	parent.add_child(particles)
	particles.position = position
	particles.amount = 50
	particles.time_to_live = 1.0
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.spread = 180
	particles.gravity = Vector3(0, -2, 0)
	
	# Initial velocity
	particles.initial_velocity = 5.0
	particles.velocity_random = 0.3
	
	# Scale
	particles.scale = 0.15
	particles.scale_random = 0.5
	
	# Color
	particles.color = color
	particles.color_ramp = Gradient.new()
	var ramp = particles.color_ramp
	ramp.set_offsets(PackedFloat32Array([0.0, 0.5, 1.0]))
	ramp.set_colors(PackedColorArray([color, color * Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)]))
	
	# Lifetime
	particles.lifetime = 1.5
	particles.lifetime_random = 0.3
	
	# Size
	particles.scale = 0.3
	particles.scale_curve = Curve.new()
	var curve = particles.scale_curve
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.5, 1.5))
	curve.add_point(Vector2(1.0, 0.0))
	
	particles.emitting = true
	
	# Auto-cleanup
	var timer = Timer.new()
	timer.one_shot = true
	particles.add_child(timer)
	timer.timeout.connect(particles.queue_free.bind())
	timer.start(2.0)
	
	return particles

## Character trail effect
static func create_character_trail(color: Color, parent: Node) -> GpuParticles3D:
	var particles = GpuParticles3D.new()
	parent.add_child(particles)
	particles.amount = 20
	particles.time_to_live = 0.5
	particles.one_shot = false
	particles.explosiveness = 0.0
	particles.spread = 10
	particles.gravity = Vector3(0, -1, 0)
	particles.initial_velocity = 1.0
	particles.velocity_random = 0.5
	particles.scale = 0.1
	particles.scale_random = 0.3
	particles.color = color
	particles.color_ramp = Gradient.new()
	var ramp = particles.color_ramp
	ramp.set_offsets(PackedFloat32Array([0.0, 1.0]))
	ramp.set_colors(PackedColorArray([color, Color(1, 1, 1, 0)]))
	particles.emitting = true
	return particles

## House completion sparkle (persistent)
static func create_house_sparkle(position: Vector3, color: Color, parent: Node) -> GpuParticles3D:
	var particles = GpuParticles3D.new()
	parent.add_child(particles)
	particles.position = position
	particles.amount = 15
	particles.time_to_live = 2.0
	particles.one_shot = false
	particles.explosiveness = 0.0
	particles.spread = 30
	particles.gravity = Vector3(0, 0.5, 0)
	particles.initial_velocity = 0.5
	particles.velocity_random = 0.2
	particles.scale = 0.2
	particles.scale_random = 0.3
	particles.color = color
	particles.color_ramp = Gradient.new()
	var ramp = particles.color_ramp
	ramp.set_offsets(PackedFloat32Array([0.0, 0.5, 1.0]))
	ramp.set_colors(PackedColorArray([color, color * Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)]))
	particles.emitting = true
	return particles

## Level completion fireworks
static func create_level_complete_fireworks(position: Vector3, colors: Array[Color], parent: Node) -> void:
	for color in colors:
		var particles = GpuParticles3D.new()
		parent.add_child(particles)
		particles.position = position + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
		particles.amount = 100
		particles.time_to_live = 2.0
		particles.one_shot = true
		particles.explosiveness = 1.0
		particles.spread = 360
		particles.gravity = Vector3(0, -5, 0)
		particles.initial_velocity = 15.0
		particles.velocity_random = 0.5
		particles.scale = 0.2
		particles.scale_random = 0.5
		particles.color = color
		particles.emitting = true
		
		# Auto-cleanup
		var timer = Timer.new()
		timer.one_shot = true
		particles.add_child(timer)
		timer.timeout.connect(particles.queue_free.bind())
		timer.start(3.0)

## Character celebration particles
static func create_character_celebration(position: Vector3, color: Color, parent: Node) -> void:
	# Burst
	create_house_completion_burst(position, color, parent)
	
	# Sparkle
	var sparkle = create_house_sparkle(position + Vector3(0, 0.5, 0), color, parent)
	
	# Auto-cleanup for sparkle
	var timer = Timer.new()
	timer.one_shot = true
	sparkle.add_child(timer)
	timer.timeout.connect(sparkle.queue_free.bind())
	timer.start(3.0)

## Window light particles (subtle)
static func create_window_glow(position: Vector3, color: Color, parent: Node) -> GpuParticles3D:
	var particles = GpuParticles3D.new()
	parent.add_child(particles)
	particles.position = position
	particles.amount = 5
	particles.time_to_live = 3.0
	particles.one_shot = false
	particles.explosiveness = 0.0
	particles.spread = 5
	particles.gravity = Vector3(0, 0.2, 0)
	particles.initial_velocity = 0.1
	particles.velocity_random = 0.05
	particles.scale = 0.1
	particles.color = color
	particles.color_ramp = Gradient.new()
	var ramp = particles.color_ramp
	ramp.set_offsets(PackedFloat32Array([0.0, 1.0]))
	ramp.set_colors(PackedColorArray([color, color]))
	particles.emitting = true
	return particles

## Level completion celebration sequence
static func play_level_completion_sequence(position: Vector3, colors: Array[Color], parent: Node) -> void:
	# Fireworks
	create_level_complete_fireworks(position, colors, parent)
	
	# Central burst
	for color in colors:
		create_house_completion_burst(position, color, parent)
	
	# Ground ring
	for i in range(12):
		var angle = i * 30.0
		var offset = Vector3(cos(deg_to_rad(angle)) * 3, 0, sin(deg_to_rad(angle)) * 3)
		create_house_sparkle(position + offset, colors[i % colors.size()], parent)