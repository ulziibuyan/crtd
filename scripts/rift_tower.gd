extends "res://scripts/tower.gd"

@export var teleport_distance: float = 200.0
@export var cooldown: float = 3.0
@export var range_radius: float = 200.0

@onready var range_area = $RangeArea
@onready var range_shape = $RangeArea/CollisionShape2D
@onready var timer = $Timer
@onready var vortex = $Base/Vortex

func _ready() -> void:
	attack_range = range_radius
	super._ready()
	range_shape.shape.radius = range_radius
	timer.wait_time = cooldown

func _process(delta: float) -> void:
	vortex.rotation += delta * 5.0
	vortex.scale = Vector2.ONE * (1.0 + sin(Time.get_ticks_msec() * 0.01) * 0.1)

func _on_timer_timeout() -> void:
	find_target()
	if is_instance_valid(current_target):
		teleport_enemy(current_target)

func find_target() -> void:
	var overlaps = range_area.get_overlapping_areas()
	var potential_targets: Array[Node2D] = []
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

func teleport_enemy(enemy: Node2D) -> void:
	var new_progress = max(0.0, enemy.progress - teleport_distance)
	
	# Visual effect at old position
	create_vortex_effect(enemy.global_position)
	
	enemy.progress = new_progress
	
	# Visual effect at new position
	create_vortex_effect(enemy.global_position)

func create_vortex_effect(pos: Vector2) -> void:
	var effect = Panel.new()
	effect.custom_minimum_size = Vector2(40, 40)
	effect.position = pos - Vector2(20, 20)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 1)
	style.set_corner_radius_all(100)
	style.set_border_width_all(2)
	style.border_color = Color(2, 0, 4, 1)
	effect.add_theme_stylebox_override("panel", style)
	get_tree().current_scene.add_child(effect)
	
	var tween = create_tween()
	effect.scale = Vector2.ZERO
	effect.pivot_offset = Vector2(20, 20)
	tween.tween_property(effect, "scale", Vector2(1.5, 1.5), 0.3)
	tween.parallel().tween_property(effect, "modulate:a", 0.0, 0.3)
	tween.finished.connect(func(): effect.queue_free())
