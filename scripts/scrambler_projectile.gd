extends Node2D

@export var speed: float = 300.0
var target: Node2D = null
var duration: float = 3.0

func setup_scrambler(t: Node2D, d: float):
	target = t
	duration = d

func _process(delta: float) -> void:
	if not is_instance_valid(target):
		queue_free()
		return
		
	var direction = (target.global_position - global_position).normalized()
	global_position += direction * speed * delta
	
	if global_position.distance_to(target.global_position) < 10.0:
		target.apply_slow(duration)
		target.apply_glitch(duration)
		queue_free()

func _on_timer_timeout():
	$ColorRect.color = Color(0.4, 0.6, 1.0, 1) if randf() > 0.5 else Color(4, 0, 4, 1)
	$ColorRect.position = Vector2(-4 + randf_range(-2, 2), -4 + randf_range(-2, 2))
