extends "res://scripts/tower.gd"

@export var damage_per_second: float = 20.0
@export var range_radius: float = 200.0

@onready var laser_line = $LaserLine
@onready var range_area = $RangeArea
@onready var range_shape = $RangeArea/CollisionShape2D

func _ready() -> void:
	attack_range = range_radius
	super._ready()
	range_shape.shape.radius = range_radius
	laser_line.visible = false

func _process(delta: float) -> void:
	update_target_laser()
	
	if is_instance_valid(current_target):
		laser_line.visible = true
		laser_line.points = [Vector2.ZERO, to_local(current_target.global_position)]
		current_target.take_damage(damage_per_second * delta)
	else:
		laser_line.visible = false

func update_target_laser() -> void:
	if is_instance_valid(current_target):
		var dist = global_position.distance_to(current_target.global_position)
		if dist > range_radius:
			current_target = null
			
	if not is_instance_valid(current_target):
		find_target()
