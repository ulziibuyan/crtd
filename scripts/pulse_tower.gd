extends "res://scripts/tower.gd"

@export var damage: float = 15.0
@export var pulse_interval: float = 1.0

@onready var range_area = $RangeArea
@onready var damage_timer = $DamageTimer
@onready var pulse_visual = $PulseVisual

func _ready() -> void:
	attack_range = 120.0
	super._ready()
	damage_timer.wait_time = pulse_interval
	damage_timer.start()
	if pulse_visual: pulse_visual.show(); pulse_visual.scale = Vector2.ZERO

func _on_damage_timer_timeout() -> void:
	var overlaps = range_area.get_overlapping_areas()
	var enemies_hit = {} 
	
	for area in overlaps:
		var enemy = area.get_parent()
		if enemy.is_in_group("enemies"):
			enemies_hit[enemy.get_instance_id()] = enemy
				
	for enemy_id in enemies_hit:
		enemies_hit[enemy_id].take_damage(damage)
	
	# Pulse Visual Effect (Solid)
	if pulse_visual:
		var tween = create_tween()
		pulse_visual.scale = Vector2.ZERO
		pulse_visual.modulate.a = 0.8
		tween.tween_property(pulse_visual, "scale", Vector2(1, 1), 0.3).set_trans(Tween.TRANS_CIRC).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(pulse_visual, "modulate:a", 0.0, 0.3)
