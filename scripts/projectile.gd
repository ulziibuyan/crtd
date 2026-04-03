extends Area2D

@export var speed: float = 600.0
var target: Node2D = null

func _ready():
	for child in get_children():
		if child is Node2D or child is Control:
			if not child is CollisionShape2D: child.hide()

func _process(delta: float) -> void:
	queue_redraw()
	if not is_instance_valid(target):
		queue_free()
		return
		
	var direction = (target.global_position - global_position).normalized()
	global_position += direction * speed * delta

func _draw():
	# Projectile is a bright white dot
	draw_circle(Vector2.ZERO, 3.5, Color.WHITE)

func _on_area_entered(area: Area2D) -> void:
	var enemy = area.get_parent()
	if enemy.is_in_group("enemies"):
		enemy.take_damage(10)
		queue_free()
