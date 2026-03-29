extends "res://scripts/tower.gd"

@export var slow_duration: float = 0.5
@export var range_radius: float = 180.0

@onready var beam_line = $BeamLine
@onready var range_area = $RangeArea
@onready var range_shape = $RangeArea/CollisionShape2D

func _ready() -> void:
	attack_range = range_radius
	super._ready()
	range_shape.shape.radius = range_radius
	beam_line.visible = false

func _process(delta: float) -> void:
	update_target_slow()
	
	if is_instance_valid(current_target):
		beam_line.visible = true
		beam_line.points = [Vector2.ZERO, to_local(current_target.global_position)]
		current_target.apply_slow(slow_duration)
	else:
		beam_line.visible = false

func update_target_slow() -> void:
	if is_instance_valid(current_target):
		var dist = global_position.distance_to(current_target.global_position)
		if dist > range_radius:
			current_target = null
			
	if not is_instance_valid(current_target):
		find_target()
