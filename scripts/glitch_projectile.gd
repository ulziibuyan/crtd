extends Node2D

@export var speed: float = 250.0
@export var glitch_duration: float = 4.0

var target: Node2D = null

func _process(delta: float) -> void:
	if not is_instance_valid(target):
		queue_free()
		return
		
	var direction = (target.global_position - global_position).normalized()
	global_position += direction * speed * delta
	
	if global_position.distance_to(target.global_position) < 10.0:
		target.apply_glitch(glitch_duration)
		queue_free()

func _on_timer_timeout():
	var visual = $ColorRect
	visual.position = Vector2(-4 + randf_range(-2, 2), -4 + randf_range(-2, 2))
	visual.color = Color(0, 4, 4, 1) if randf() > 0.5 else Color(4, 0, 4, 1)
