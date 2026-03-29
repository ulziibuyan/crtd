extends "res://scripts/tower.gd"

@export var fire_rate: float = 1.0
@export var range_radius: float = 240.0

@onready var range_area = $RangeArea
@onready var range_shape = $RangeArea/CollisionShape2D
@onready var shoot_timer = $ShootTimer
@onready var visual_core = $Base/Core

func _ready() -> void:
	attack_range = range_radius
	super._ready()
	range_shape.shape.radius = range_radius
	shoot_timer.wait_time = fire_rate

func _process(delta: float) -> void:
	# Visual jitter
	visual_core.position = Vector2(10 + randf_range(-2, 2), 10 + randf_range(-2, 2))
	visual_core.modulate = Color(0.2, 0.8, 0.4, 1) if randf() > 0.5 else Color(0.4, 0.6, 0.9, 1)

func _on_shoot_timer_timeout() -> void:
	find_target()
	if is_instance_valid(current_target):
		shoot()

func find_target() -> void:
	var overlaps = range_area.get_overlapping_areas()
	var potential_targets: Array[Node2D] = []
	for area in overlaps:
		var parent = area.get_parent()
		if parent.is_in_group("enemies") and not parent.glitch_timer > 0:
			potential_targets.append(parent)
	
	if potential_targets.size() == 0: # If all are glitched, target anyway
		for area in overlaps:
			var parent = area.get_parent()
			if parent.is_in_group("enemies"):
				potential_targets.append(parent)

	if potential_targets.size() > 0:
		var best_target = potential_targets[0]
		for target in potential_targets:
			if target.progress > best_target.progress:
				best_target = target
		current_target = best_target
	else:
		current_target = null

func shoot() -> void:
	var proj = projectile_scene.instantiate()
	proj.target = current_target
	proj.global_position = global_position
	get_tree().current_scene.add_child(proj)
