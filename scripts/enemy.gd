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

@onready var visual_container = $Visuals
@onready var visual = $Visuals/Panel
@onready var sparkles = $Visuals/Sparkles
@onready var health_label = Label.new()

func _ready() -> void:
	process_mode = PROCESS_MODE_PAUSABLE
	add_to_group("enemies")
	add_to_group("debuggable")
	max_health = health
	base_speed = speed
	update_visuals()
	for s in sparkles.get_children():
		s.visible = false
	
	health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	health_label.position = Vector2(-20, -35)
	var mono_font = SystemFont.new()
	mono_font.font_names = PackedStringArray(["Monospace", "Courier New", "DejaVu Sans Mono"])
	
	var settings = LabelSettings.new()
	settings.font = mono_font
	settings.font_size = 12
	settings.font_color = Color(0, 0, 0, 1) # Black text
	settings.outline_size = 2
	settings.outline_color = Color(1, 1, 1, 1) # White outline
	health_label.label_settings = settings
	
	add_child(health_label)
	
	# Check initial debug state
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
	shimmer_phase += delta * 20.0 # Faster phase for glinting
	
	if is_debug:
		health_label.text = str(int(health)) + "/" + str(int(max_health))
	
	var current_speed = base_speed
	
	if shimmer_timer > 0:
		shimmer_timer -= delta
		# Randomly flicker/move sparkles slightly during shimmer
		for s in sparkles.get_children():
			s.visible = true
			var hue = fmod(shimmer_phase + randf() * 0.5, 1.0)
			var style = s.get_theme_stylebox("panel").duplicate()
			style.bg_color = Color.from_hsv(hue, 0.3, 25.0, 1.0)
			s.add_theme_stylebox_override("panel", style)
			s.position = Vector2(randf_range(-12, 12), randf_range(-12, 12))
	else:
		for s in sparkles.get_children():
			s.visible = false
	
	if damage_glitch_timer > 0:
		damage_glitch_timer -= delta
		# Intense jitter
		visual_container.position = Vector2(randf_range(-6, 6), randf_range(-6, 6))
		update_visuals()
	elif glitch_timer > 0:
		glitch_timer -= delta
		glitch_dot_timer -= delta
		if glitch_dot_timer <= 0:
			take_damage(2.0)
			glitch_dot_timer = 0.5
		
		# 30% chance to move backward
		if fmod(shimmer_phase, 1.0) < 0.3:
			current_speed = -base_speed * 0.5
		
		# Jitter visual
		visual_container.position = Vector2(randf_range(-2, 2), randf_range(-2, 2))
		update_visuals()
	else:
		visual_container.position = Vector2.ZERO

	if slow_timer > 0:
		slow_timer -= delta
		current_speed *= 0.5
		update_visuals() 
	
	speed = current_speed
	progress += speed * delta
	
	if progress_ratio >= 1.0:
		escaped.emit()
		queue_free()

func apply_slow(duration: float) -> void:
	slow_timer = max(slow_timer, duration)

func apply_glitch(duration: float) -> void:
	glitch_timer = max(glitch_timer, duration)
	update_visuals()

func take_damage(amount: float) -> void:
	health -= amount
	shimmer_timer = 0.15 
	damage_glitch_timer = 0.1 # Brief intense glitch
	update_visuals()
	if health <= 0:
		if glitch_timer > 0:
			infect_nearby()
		killed.emit(gold_value)
		queue_free()

func infect_nearby() -> void:
	var detection_radius = 100.0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy != self:
			if global_position.distance_to(enemy.global_position) < detection_radius:
				enemy.apply_glitch(3.0)

func update_visuals() -> void:
	if not is_instance_valid(visual): return
	
	var style = visual.get_theme_stylebox("panel").duplicate()
	if not style is StyleBoxFlat: return
	
	var health_ratio = clamp(health / max_health, 0.0, 1.0)
	
	# Transition from Medical Green (Healthy) to Emergency Red (Damaged)
	var healthy_color = Color(0.2, 0.8, 0.4, 1) # Clinical Green
	var damaged_color = Color(0.9, 0.2, 0.2, 1) # Urgent Red
	
	var final_color = damaged_color.lerp(healthy_color, health_ratio)
	
	if slow_timer > 0:
		# Sterile Blue tint for slow
		final_color = final_color.lerp(Color(0.4, 0.6, 0.9, 1.0), 0.6)
	
	if damage_glitch_timer > 0:
		# Static Gray glitch
		final_color = final_color.lerp(Color(0.7, 0.75, 0.8, 1), 0.9)
	elif glitch_timer > 0:
		# Clinical Green/Blue flicker
		var glitch_mix = Color(0.2, 0.8, 0.4, 1) if fmod(shimmer_phase, 0.2) < 0.1 else Color(0.4, 0.6, 0.9, 1)
		final_color = final_color.lerp(glitch_mix, 0.8)
	
	style.bg_color = final_color
	visual.add_theme_stylebox_override("panel", style)
