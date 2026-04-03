extends "res://scripts/tower.gd"

@export var fire_rate: float = 0.8
@export var range_radius: float = 200.0
@export var effect_duration: float = 3.0

@onready var range_area = $RangeArea
@onready var range_shape = $RangeArea/CollisionShape2D
@onready var beam_line = $BeamLine
@onready var visual_core = $Base/Core

func _ready() -> void:
	attack_range = range_radius
	super._ready()
	var shape = CircleShape2D.new()
	shape.radius = range_radius
	range_shape.shape = shape
	
	if beam_line: beam_line.show(); beam_line.visible = false
	if visual_core: visual_core.show()

func _process(delta: float) -> void:
	super._process(delta)
	
	# Smooth color flicker (Scrambler Blue and Glitch Magenta)
	var time = Time.get_ticks_msec() * 0.01
	if visual_core:
		visual_core.modulate = Color(0.4, 0.6, 1.0, 1) if fmod(time, 0.4) < 0.2 else Color(4, 0, 4, 1)
	
	update_target_scrambler()
	
	if is_instance_valid(current_target):
		if beam_line:
			beam_line.visible = true
			beam_line.points = [Vector2.ZERO, to_local(current_target.global_position)]
			beam_line.default_color = Color(0.4, 0.6, 1.0, 0.8) if fmod(time, 0.2) < 0.1 else Color(1, 0, 1, 0.8)
		
		current_target.apply_slow(effect_duration)
		current_target.apply_glitch(effect_duration)
	else:
		if beam_line: beam_line.visible = false

func update_target_scrambler() -> void:
	if is_instance_valid(current_target):
		var dist = global_position.distance_to(current_target.global_position)
		if dist > range_radius:
			current_target = null
			
	if not is_instance_valid(current_target):
		find_target()

func _on_shoot_timer_timeout() -> void:
	pass # Not used for beam tower
