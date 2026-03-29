extends "res://scripts/tower.gd"

@export var damage: float = 40.0
@export var fire_rate: float = 1.5
@export var ray_width: float = 40.0
@export var ray_length: float = 2000.0

@onready var ray_visual = $RayVisual
@onready var ray_area = $RayArea
@onready var ray_shape = $RayArea/CollisionShape2D
@onready var shoot_timer = $ShootTimer

var is_firing: bool = false

func _ready() -> void:
	attack_range = ray_length
	super._ready()
	shoot_timer.wait_time = fire_rate
	ray_visual.visible = false
	ray_area.monitoring = true
	
	# Configure the ray collision shape
	var shape = RectangleShape2D.new()
	shape.size = Vector2(ray_length, ray_width)
	ray_shape.shape = shape
	ray_shape.position = Vector2(ray_length / 2.0, 0)
	
	# Configure visual
	ray_visual.points = [Vector2.ZERO, Vector2(ray_length, 0)]
	ray_visual.width = ray_width

func _on_shoot_timer_timeout() -> void:
	find_target()
	if is_instance_valid(current_target):
		fire_ray(current_target)

func find_target() -> void:
	var potential_targets = get_tree().get_nodes_in_group("enemies")
	
	if potential_targets.size() > 0:
		var best_target = potential_targets[0]
		for target in potential_targets:
			if target.progress > best_target.progress:
				best_target = target
		current_target = best_target
	else:
		current_target = null

func fire_ray(target: Node2D) -> void:
	look_at(target.global_position)
	
	is_firing = true
	ray_visual.visible = true
	ray_visual.modulate.a = 1.0
	
	# Wait for a physics frame to ensure Area2D detects overlaps
	await get_tree().physics_frame
	
	var overlaps = ray_area.get_overlapping_areas()
	for area in overlaps:
		var enemy = area.get_parent()
		if enemy.is_in_group("enemies"):
			enemy.take_damage(damage)
	
	# Visual flash effect
	var tween = create_tween()
	tween.tween_property(ray_visual, "modulate:a", 0.0, 0.4)
	tween.finished.connect(func(): ray_visual.visible = false; is_firing = false)
