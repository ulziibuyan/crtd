extends "res://scripts/tower.gd"

@export var damage_per_second: float = 30.0
@export var burst_damage: float = 60.0
@export var burst_cooldown: float = 2.0
@export var range_radius: float = 250.0
@export var ray_width: float = 40.0
@export var ray_length: float = 2000.0

@onready var laser_line = $LaserLine
@onready var ray_visual = $RayVisual
@onready var ray_area = $RayArea
@onready var ray_shape = $RayArea/CollisionShape2D
@onready var burst_timer = $BurstTimer
@onready var visual_core = $Base/Core

func _ready() -> void:
	attack_range = range_radius
	super._ready()
	base_range_area.get_child(0).shape.radius = range_radius
	burst_timer.wait_time = burst_cooldown
	
	if laser_line: laser_line.show(); laser_line.visible = false
	if ray_visual: ray_visual.show(); ray_visual.visible = false
	if visual_core: visual_core.show()
	
	# Configure Ray Area
	var shape = RectangleShape2D.new()
	shape.size = Vector2(ray_length, ray_width)
	ray_shape.shape = shape
	ray_shape.position = Vector2(ray_length / 2.0, 0)
	
	if ray_visual:
		ray_visual.points = [Vector2.ZERO, Vector2(ray_length, 0)]
		ray_visual.width = ray_width

func _process(delta: float) -> void:
	super._process(delta)
	update_target_laser()
	
	if is_instance_valid(current_target):
		if laser_line:
			laser_line.visible = true
			laser_line.points = [Vector2.ZERO, to_local(current_target.global_position)]
		current_target.take_damage(damage_per_second * delta)
		
		# Visual effect on core (charging glow)
		var charge_ratio = 1.0 - (burst_timer.time_left / burst_cooldown)
		if visual_core:
			visual_core.modulate = Color(1.0, 1.0 - charge_ratio, 1.0 - charge_ratio, 1.0)
	else:
		if laser_line: laser_line.visible = false
		if visual_core: visual_core.modulate = Color(1, 1, 1, 1)

func update_target_laser() -> void:
	if is_instance_valid(current_target):
		var dist = global_position.distance_to(current_target.global_position)
		if dist > range_radius:
			current_target = null
			
	if not is_instance_valid(current_target):
		find_target()

func _on_burst_timer_timeout() -> void:
	if is_instance_valid(current_target):
		fire_ray_burst()

func fire_ray_burst() -> void:
	look_at(current_target.global_position)
	if ray_visual:
		ray_visual.visible = true
		ray_visual.modulate.a = 1.0
	
	await get_tree().physics_frame
	
	var overlaps = ray_area.get_overlapping_areas()
	for area in overlaps:
		var enemy = area.get_parent()
		if enemy.is_in_group("enemies"):
			enemy.take_damage(burst_damage)
	
	if ray_visual:
		var tween = create_tween()
		tween.tween_property(ray_visual, "modulate:a", 0.0, 0.4)
		tween.finished.connect(func(): ray_visual.visible = false)
