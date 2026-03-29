extends Node2D

@export var tower_scenes: Dictionary = {
	"basic": preload("res://scenes/tower.tscn"),
	"pulse": preload("res://scenes/pulse_tower.tscn"),
	"laser": preload("res://scenes/laser_tower.tscn"),
	"ray": preload("res://scenes/ray_tower.tscn"),
	"overclock": preload("res://scenes/overclock_node.tscn"),
	"rift": preload("res://scenes/rift_tower.tscn"),
	"stasis": preload("res://scenes/stasis_tower.tscn")
}
@export var tower_costs: Dictionary = {
	"basic": 50,
	"pulse": 150,
	"laser": 250,
	"ray": 400,
	"overclock": 350,
	"rift": 500,
	"stasis": 450
}
@export var enemy_scene: PackedScene = preload("res://scenes/enemy.tscn")

@onready var path: Path2D = $Path2D
@onready var visual_path: Line2D = $Line2D
@onready var towers_container: Node2D = $Towers
@onready var gold_label: Label = %GoldLabel
@onready var lives_label: Label = %LivesLabel
@onready var level_label: Label = %LevelLabel
@onready var speed_button: Button = %SpeedButton
@onready var pause_btn: Button = %PauseBtn
@onready var debug_btn: Button = %DebugBtn
@onready var restart_btn: Button = %RestartBtn
@onready var spawn_timer: Timer = $SpawnTimer

var ghost_tower: Node2D
var debug_mode: bool = false
var path_buffer: float = 15.0 
var grid_size: float = 40.0
var sidebar_width: float = 250.0

# Game Stats
var gold: int = 200
var lives: int = 20
var level: int = 1
var enemies_spawned: int = 0
var current_speed: float = 1.0
var selected_type: String = "basic"

# Long Press Logic
var is_pressing: bool = false
var press_time: float = 0.0
var long_press_threshold: float = 0.5
var press_start_pos: Vector2

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	$Background.position = Vector2.ZERO
	$Line2D.position = Vector2.ZERO
	$Path2D.position = Vector2.ZERO
	$Towers.position = Vector2.ZERO
	
	generate_random_path()
	update_hud()
	update_ghost()
	$SpawnTimer.start()

func update_ghost():
	if is_instance_valid(ghost_tower): ghost_tower.queue_free()
	ghost_tower = tower_scenes[selected_type].instantiate()
	ghost_tower.modulate = Color(1, 1, 1, 0.5)
	ghost_tower.z_index = 100
	ghost_tower.set_script(null) 
	if ghost_tower.is_in_group("towers"):
		ghost_tower.remove_from_group("towers")
	
	for child in ghost_tower.get_children():
		if child is Control: child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ghost_tower)

func generate_random_path() -> void:
	var screen_width = get_viewport_rect().size.x - sidebar_width
	var screen_height = get_viewport_rect().size.y
	var cols = floor(screen_width / grid_size)
	var rows = floor(screen_height / grid_size)
	var best_path: PackedVector2Array = []
	
	for attempt in range(2000):
		var astar_loop = AStar2D.new()
		for x in range(1, cols - 1):
			for y in range(1, rows - 1):
				var id = x + y * cols
				astar_loop.add_point(id, Vector2(x, y))
				if randf() < 0.01: astar_loop.set_point_disabled(id, true)
				else: astar_loop.set_point_weight_scale(id, randf_range(1.0, 5000.0))

		for x in range(1, cols - 1):
			for y in range(1, rows - 1):
				var id = x + y * cols
				if astar_loop.is_point_disabled(id): continue
				for d in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
					var nx = x + d.x
					var ny = y + d.y
					var n = nx + ny * cols
					if nx >= 1 and nx < cols - 1 and ny >= 1 and ny < rows - 1:
						if astar_loop.has_point(n) and not astar_loop.is_point_disabled(n):
							astar_loop.connect_points(id, n)

		var shared_y = randi_range(2, rows - 3)
		var start_id = 1 + shared_y * cols
		var wp1_id = (cols - 2) + 1 * cols # Top Right
		var wp2_id = (cols - 2) + (rows - 2) * cols # Bottom Right
		
		astar_loop.set_point_disabled(start_id, false)
		astar_loop.set_point_disabled(wp1_id, false)
		astar_loop.set_point_disabled(wp2_id, false)
		
		var p1 = astar_loop.get_point_path(start_id, wp1_id)
		# Disable p1 points for next steps
		for p in p1:
			var pid = int(p.x) + int(p.y) * cols
			if pid != wp1_id and pid != start_id: astar_loop.set_point_disabled(pid, true)
			
		var p2 = astar_loop.get_point_path(wp1_id, wp2_id)
		# Disable p2 points for next steps
		for p in p2:
			var pid = int(p.x) + int(p.y) * cols
			if pid != wp2_id and pid != wp1_id: astar_loop.set_point_disabled(pid, true)
			
		var p3 = astar_loop.get_point_path(wp2_id, start_id)
		
		if p1.size() > 0 and p2.size() > 0 and p3.size() > 0:
			var combined: PackedVector2Array = []
			combined.append_array(p1)
			for i in range(1, p2.size()): combined.append(p2[i])
			for i in range(1, p3.size()): combined.append(p3[i])
				
			if combined.size() > 800:
				best_path = combined
				break

			elif combined.size() > best_path.size():
				best_path = combined.duplicate()

	var curve = Curve2D.new()
	var offset = Vector2(grid_size / 2.0, grid_size / 2.0)
	
	if best_path.size() > 0:
		var final_points: Array[Vector2] = []
		var shared_y_pos = best_path[0].y * grid_size + grid_size / 2.0
		final_points.append(Vector2(-grid_size, shared_y_pos))
		final_points.append(Vector2(grid_size / 2.0, shared_y_pos))
		for p in best_path:
			final_points.append(p * grid_size + Vector2(grid_size / 2.0, grid_size / 2.0))
		final_points.append(Vector2(grid_size / 2.0, shared_y_pos))
		final_points.append(Vector2(-grid_size, shared_y_pos))

		for i in range(final_points.size()):
			var p = final_points[i]
			var h_in = Vector2.ZERO
			var h_out = Vector2.ZERO
			if i > 0 and i < final_points.size() - 1:
				var prev = final_points[i-1]
				var next = final_points[i+1]
				var d1 = p - prev
				var d2 = next - p
				if not d1.is_equal_approx(d2):
					var strength = (grid_size / 2.0) * 0.55228
					h_in = -d1.normalized() * strength
					h_out = d2.normalized() * strength
			curve.add_point(p, h_in, h_out)
	
	path.curve = curve
	var baked = curve.get_baked_points()
	visual_path.points = baked
	if visual_path.has_node("InnerLine"):
		visual_path.get_node("InnerLine").points = baked

func _process(delta: float) -> void:
	if is_pressing:
		press_time += delta
		if press_time >= long_press_threshold:
			remove_tower_at(press_start_pos)
			is_pressing = false 
			press_time = 0.0

	var raw_mouse_pos = get_global_mouse_position()
	var arena_width = get_viewport_rect().size.x - sidebar_width

	if raw_mouse_pos.x > arena_width:
		ghost_tower.visible = false
		return

	ghost_tower.visible = true
	var snapped_pos = Vector2(
		floor(raw_mouse_pos.x / grid_size) * grid_size + grid_size / 2.0,
		floor(raw_mouse_pos.y / grid_size) * grid_size + grid_size / 2.0
	)
	ghost_tower.global_position = snapped_pos
	var cost = tower_costs[selected_type]
	var can_place = not is_on_path(snapped_pos) and gold >= cost and not is_tower_at(snapped_pos)
	ghost_tower.modulate = Color(1, 1, 1, 0.5) if can_place else Color(2, 0, 0, 0.5)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.keycode == KEY_ESCAPE):
		get_tree().quit()
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_G:
			gold = 99999
			update_hud()
		if event.keycode == KEY_K:
			for enemy in get_tree().get_nodes_in_group("enemies"):
				enemy.take_damage(9999)

	var raw_pos = get_global_mouse_position()
	var arena_width = get_viewport_rect().size.x - sidebar_width
	if raw_pos.x > arena_width: return

	var snapped_pos = Vector2(
		floor(raw_pos.x / grid_size) * grid_size + grid_size / 2.0,
		floor(raw_pos.y / grid_size) * grid_size + grid_size / 2.0
	)
	if event is InputEventMouseButton:
		if raw_pos.x > arena_width: 
			is_pressing = false
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				is_pressing = true
				press_time = 0.0
				press_start_pos = snapped_pos
			else:
				if is_pressing:
					if press_time < long_press_threshold:
						var cost = tower_costs[selected_type]
						if not is_on_path(snapped_pos) and gold >= cost and not is_tower_at(snapped_pos):
							place_tower(snapped_pos)
					is_pressing = false
					press_time = 0.0
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			remove_tower_at(snapped_pos)

func is_on_path(pos: Vector2) -> bool:
	var local_pos = path.to_local(pos)
	var closest_point = path.curve.get_closest_point(local_pos)
	return local_pos.distance_to(closest_point) < path_buffer

func is_tower_at(pos: Vector2) -> bool:
	for tower in towers_container.get_children():
		if tower.global_position.distance_to(pos) < 5.0: return true
	return false

func place_tower(pos: Vector2) -> void:
	gold -= tower_costs[selected_type]
	var new_tower = tower_scenes[selected_type].instantiate()
	new_tower.global_position = pos
	new_tower.z_index = 50
	new_tower.add_to_group("towers")
	new_tower.set_meta("tower_type", selected_type)
	towers_container.add_child(new_tower)
	update_hud()

func remove_tower_at(pos: Vector2) -> void:
	for tower in towers_container.get_children():
		if tower.global_position.distance_to(pos) < 5.0:
			var type = tower.get_meta("tower_type", "basic")
			var refund = floor(tower_costs[type] * 0.5)
			gold += refund
			tower.queue_free()
			update_hud()
			return

func _on_basic_btn_pressed():
	selected_type = "basic"
	update_ghost()

func _on_pulse_btn_pressed():
	selected_type = "pulse"
	update_ghost()

func _on_laser_btn_pressed():
	selected_type = "laser"
	update_ghost()

func _on_ray_btn_pressed():
	selected_type = "ray"
	update_ghost()

func _on_overclock_btn_pressed():
	selected_type = "overclock"
	update_ghost()

func _on_rift_btn_pressed():
	selected_type = "rift"
	update_ghost()

func _on_stasis_btn_pressed():
	selected_type = "stasis"
	update_ghost()

func on_enemy_killed(reward: int) -> void:
	gold += reward
	update_hud()

func on_enemy_escaped() -> void:
	lives -= 1
	update_hud()
	if lives <= 0: get_tree().reload_current_scene()

func update_hud() -> void:
	if is_instance_valid(gold_label): gold_label.text = "GOLD: " + str(gold)
	if is_instance_valid(lives_label): lives_label.text = "LIVES: " + str(lives)
	if is_instance_valid(level_label): level_label.text = "LEVEL: " + str(level)
	if is_instance_valid(speed_button): speed_button.text = "SPEED: " + str(current_speed) + "X"

func _on_speed_button_pressed() -> void:
	current_speed = 3.0 if current_speed == 1.0 else 1.0
	Engine.time_scale = current_speed
	update_hud()

func _on_pause_btn_pressed() -> void:
	get_tree().paused = !get_tree().paused
	pause_btn.text = "RESUME" if get_tree().paused else "PAUSE"
	print("Pause toggled. Paused: ", get_tree().paused, " Tower count: ", towers_container.get_child_count())
	# Force a redraw of the arena to ensure towers are visible
	towers_container.queue_redraw()
	$Background.queue_redraw()
	queue_redraw()

func _draw() -> void:
	if debug_mode:
		var points = path.curve.get_baked_points()
		if points.size() > 1:
			draw_polyline(points, Color(1, 0, 1, 1), 1.0)
		var p0 = path.curve.get_point_position(0)
		draw_circle(p0, 10.0, Color(1, 1, 1, 1))
		if path.curve.get_point_count() > 1:
			var p1 = path.curve.get_point_position(1)
			draw_circle(p1, 8.0, Color(0, 1, 0, 1))

func _on_debug_btn_pressed() -> void:
	debug_mode = !debug_mode
	get_tree().call_group("debuggable", "set_debug", debug_mode)
	$Background.queue_redraw()
	queue_redraw()

func _on_restart_btn_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_spawn_timer_timeout() -> void:
	enemies_spawned += 1
	if enemies_spawned % 10 == 0:
		level += 1
		update_hud()
	var enemy = enemy_scene.instantiate()
	path.add_child(enemy)
	enemy.setup(level)
	enemy.escaped.connect(on_enemy_escaped)
	enemy.killed.connect(on_enemy_killed)
