extends "res://scripts/tower.gd"

@export var buff_radius: float = 120.0
@export var fire_rate_buff: float = 1.5 # 1.5x faster
@export var damage_buff: float = 1.2 # 1.2x damage

@onready var range_area = $RangeArea
@onready var range_shape = $RangeArea/CollisionShape2D
@onready var tethers = $Tethers

var affected_towers = []

func _ready() -> void:
	attack_range = buff_radius
	super._ready()
	range_shape.shape.radius = buff_radius

func _process(delta: float) -> void:
	super._process(delta)
	update_buffs()
	draw_tethers()

func update_buffs() -> void:
	var overlaps = range_area.get_overlapping_areas()
	var current_towers = []
	
	for area in overlaps:
		var tower = area.get_parent()
		if is_instance_valid(tower) and tower != self and tower.is_in_group("towers"):
			current_towers.append(tower)
			if not affected_towers.has(tower):
				apply_buff(tower)
				affected_towers.append(tower)
	
	# Remove buff from towers that left the radius
	var to_remove = []
	for tower in affected_towers:
		if not is_instance_valid(tower) or not current_towers.has(tower):
			remove_buff(tower)
			to_remove.append(tower)
	
	for tower in to_remove:
		affected_towers.erase(tower)

func apply_buff(tower: Node2D) -> void:
	if tower.has_node("ShootTimer"):
		var timer = tower.get_node("ShootTimer")
		timer.wait_time /= fire_rate_buff
	
	if "damage" in tower:
		tower.damage *= damage_buff
	if "damage_per_second" in tower:
		tower.damage_per_second *= damage_buff

func remove_buff(tower: Node2D) -> void:
	if not is_instance_valid(tower): return
	
	if tower.has_node("ShootTimer"):
		var timer = tower.get_node("ShootTimer")
		timer.wait_time *= fire_rate_buff
	
	if "damage" in tower:
		tower.damage /= damage_buff
	if "damage_per_second" in tower:
		tower.damage_per_second /= damage_buff

func draw_tethers() -> void:
	for child in tethers.get_children():
		child.queue_free()
		
	for tower in affected_towers:
		if is_instance_valid(tower):
			var line = Line2D.new()
			line.width = 2.0
			line.default_color = Color(0.4, 0.6, 0.9, 0.6) # Sterile blue tether
			line.points = [Vector2.ZERO, to_local(tower.global_position)]
			tethers.add_child(line)
