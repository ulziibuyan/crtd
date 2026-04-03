extends PathFollow2D

signal escaped
signal killed(reward)

@export var speed: float = 150.0
@export var health: float = 20.0
@export var gold_value: int = 10

var max_health: float
var base_speed: float
var slow_timer: float = 0.0
var shimmer_timer: float = 0.0
var shimmer_phase: float = 0.0
var glitch_timer: float = 0.0
var glitch_dot_timer: float = 0.0
var damage_glitch_timer: float = 0.0
var is_debug: bool = false

# String segment offsets
var chain_points = []

@onready var health_label = Label.new()

func _ready() -> void:
	process_mode = PROCESS_MODE_PAUSABLE
	add_to_group("enemies")
	add_to_group("debuggable")
	max_health = health
	base_speed = speed
	
	# Generate a longer, more flexible chain
	var last_pos = Vector2.ZERO
	chain_points.append(last_pos)
	for i in range(12): # More segments for a string feel
		var angle = randf() * TAU
		var dist = randf_range(5, 10)
		last_pos += Vector2(cos(angle), sin(angle)) * dist
		chain_points.append(last_pos)
	
	for child in get_children():
		if child is Node2D or child is Control:
			if child != health_label: child.hide()
	
	health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	health_label.position = Vector2(-20, -45)
	var settings = LabelSettings.new()
	settings.font_size = 14
	settings.font_color = Color(0, 0, 0, 1)
	settings.outline_size = 2
	settings.outline_color = Color(1, 1, 1, 1)
	health_label.label_settings = settings
	add_child(health_label)
	
	var map = get_tree().current_scene
	if map and map.has_method("is_class") and map.get("debug_mode") != null:
		set_debug(map.debug_mode)

func set_debug(val: bool):
	is_debug = val
	health_label.visible = is_debug

func setup(level: int) -> void:
	health = 20.0 + (level - 1) * 10.0
	speed = 150.0 + (level - 1) * 10.0
	gold_value = 10 + (level - 1) * 2
	max_health = health
	base_speed = speed

func _process(delta: float) -> void:
	shimmer_phase += delta * 6.0 
	queue_redraw()
	
	var current_speed = base_speed
	if damage_glitch_timer > 0: damage_glitch_timer -= delta
	elif glitch_timer > 0:
		glitch_timer -= delta
		glitch_dot_timer -= delta
		if glitch_dot_timer <= 0: take_damage(2.0); glitch_dot_timer = 0.5
		if fmod(shimmer_phase * 2.0, 1.0) < 0.3: current_speed = -base_speed * 0.5
	
	if slow_timer > 0: slow_timer -= delta; current_speed *= 0.5
	
	speed = current_speed
	progress += speed * delta
	if progress_ratio >= 1.0: escaped.emit(); queue_free()

func _draw():
	var health_ratio = clamp(health / max_health, 0.0, 1.0)
	var healthy_color = Color(0.2, 0.8, 0.4, 1) 
	var damaged_color = Color(0.9, 0.2, 0.2, 1) 
	var base_color = damaged_color.lerp(healthy_color, health_ratio)
	
	if slow_timer > 0: base_color = base_color.lerp(Color(0.4, 0.6, 1.0, 1.0), 0.6)
	
	var time = Time.get_ticks_msec() * 0.001
	var alpha = 1.0
	if damage_glitch_timer > 0:
		alpha = 0.5 if fmod(time * 10.0, 0.2) < 0.1 else 1.0
	elif glitch_timer > 0:
		alpha = 0.3 if fmod(time * 10.0, 0.4) < 0.2 else 1.0

	# Calculate current animated points
	var animated_points = PackedVector2Array()
	for i in range(chain_points.size()):
		var p = chain_points[i]
		# High-frequency "wiggling" math
		var wiggle = Vector2(
			sin(time * 8.0 + i * 0.8),
			cos(time * 7.0 + i * 0.9)
		) * 4.0
		
		# Jitter if glitching
		if damage_glitch_timer > 0:
			wiggle += Vector2(randf_range(-5, 5), randf_range(-5, 5))
			
		animated_points.append(p + wiggle)

	# 1. THE STRING: Draw multiple layers for a thick, glowing feel
	var str_color = base_color
	str_color.a = alpha * 0.4
	draw_polyline(animated_points, str_color, 6.0, true)
	
	str_color.a = alpha * 0.8
	draw_polyline(animated_points, str_color, 2.0, true)

	# 2. THE PULSE: Shimmering dots that travel along the string
	for i in range(animated_points.size()):
		var wave = fmod(shimmer_phase - float(i) * 0.3, 4.0)
		if wave > 0 and wave < 1.0:
			var s_val = 1.0 - abs(wave - 0.5) * 2.0
			var p_color = Color.WHITE.lerp(base_color, 0.2)
			p_color.a = s_val * alpha
			draw_circle(animated_points[i], 3.0 + s_val * 2.0, p_color)

	# Hit flash
	if shimmer_timer > 0:
		shimmer_timer -= get_process_delta_time()
		draw_polyline(animated_points, Color(5, 5, 5, 1.0), 8.0, true)

func apply_slow(duration: float): slow_timer = max(slow_timer, duration)
func apply_glitch(duration: float): glitch_timer = max(glitch_timer, duration)

func take_damage(amount: float) -> void:
	health -= amount
	shimmer_timer = 0.15 
	damage_glitch_timer = 0.1
	if health <= 0: killed.emit(gold_value); queue_free()
