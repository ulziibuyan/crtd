extends Area2D

@export var speed: float = 400.0
var target: Node2D = null

func _process(delta: float) -> void:
	if not is_instance_valid(target):
		queue_free()
		return
		
	var direction = (target.global_position - global_position).normalized()
	global_position += direction * speed * delta

func _on_area_entered(area: Area2D) -> void:
	var enemy = area.get_parent()
	if enemy.is_in_group("enemies"):
		print("Hit enemy! Current health: ", enemy.health)
		enemy.take_damage(10)
		queue_free()
