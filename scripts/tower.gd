extends Node2D
class_name Tower

@export var projectile_scene: PackedScene = preload("res://scenes/projectile.tscn")
var current_target: Node2D = null

@export var attack_range: float = 150.0
var is_debug: bool = false
@onready var damage_label = Label.new()
@onready var base_range_area = $RangeArea

func _draw() -> void:
	if is_debug:
		draw_circle(Vector2.ZERO, attack_range, Color(1, 0, 1, 0.15))
		draw_arc(Vector2.ZERO, attack_range, 0, TAU, 64, Color(1, 0, 1, 0.5), 1.0)

func _ready() -> void:
	print("Tower initialized: ", name, " at ", global_position)
	process_mode = PROCESS_MODE_PAUSABLE
	add_to_group("towers")
	add_to_group("debuggable")

	damage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	damage_label.position = Vector2(-20, -35)
	var mono_font = SystemFont.new()
	mono_font.font_names = PackedStringArray(["Monospace", "Courier New", "DejaVu Sans Mono"])
	
	var settings = LabelSettings.new()
	settings.font = mono_font
	settings.font_size = 12
	settings.font_color = Color(0, 0, 0, 1) # Black text
	settings.outline_size = 2
	settings.outline_color = Color(1, 1, 1, 1) # White outline
	damage_label.label_settings = settings
	
	damage_label.visible = false
	add_child(damage_label)

	# Check initial debug state
	var map = get_tree().current_scene
	if map and map.has_method("is_class") and map.get("debug_mode") != null:
		set_debug(map.debug_mode)

func set_debug(val: bool):
	is_debug = val
	damage_label.visible = is_debug
	queue_redraw()

func _process(_delta: float) -> void:
	if is_debug:
		var display_text = ""
		var dmg_val = 0.0
		if "damage" in self: 
			dmg_val = self.damage
			display_text = "DMG: " + str(int(dmg_val))
		elif "damage_per_second" in self: 
			dmg_val = self.damage_per_second
			display_text = "DMG: " + str(int(dmg_val))
		
		# Add Fire Rate
		var fr = 0.0
		if "fire_rate" in self: fr = self.fire_rate
		elif "pulse_interval" in self: fr = self.pulse_interval
		elif has_node("ShootTimer"): fr = $ShootTimer.wait_time
		elif has_node("BurstTimer"): fr = $BurstTimer.wait_time
		elif has_node("DamageTimer"): fr = $DamageTimer.wait_time
		
		if fr > 0:
			display_text += "\nRATE: " + str(snapped(fr, 0.1)) + "s"
		
		# Special case for Overclock
		if "fire_rate_buff" in self:
			display_text = "BUFF"
			
		damage_label.text = display_text

func _on_shoot_timer_timeout() -> void:
	find_target()
	if is_instance_valid(current_target):
		shoot()

func find_target() -> void:
	var overlaps = base_range_area.get_overlapping_areas()
	var potential_targets: Array[Node2D] = []
	
	for area in overlaps:
		var parent = area.get_parent()
		if parent.is_in_group("enemies"):
			potential_targets.append(parent)
	
	if potential_targets.size() > 0:
		# Target the enemy furthest along the path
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
