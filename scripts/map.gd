extends Node2D

@export var tower_scenes: Dictionary = {
	"basic": preload("res://scenes/tower.tscn"),
	"pulse": preload("res://scenes/pulse_tower.tscn"),
	"thermal_lance": preload("res://scenes/thermal_lance_tower.tscn"),
	"overclock": preload("res://scenes/overclock_node.tscn"),
	"scrambler": preload("res://scenes/scrambler_tower.tscn")
}
@export var tower_costs: Dictionary = {
	"basic": 50, "pulse": 150, "thermal_lance": 400, "overclock": 350, "scrambler": 450
}
@export var enemy_scene: PackedScene = preload("res://scenes/enemy.tscn")
@export var settings_menu_scene: PackedScene = preload("res://scenes/settings_menu.tscn")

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
@onready var settings_btn: Button = %SettingsBtn
@onready var spawn_timer: Timer = $SpawnTimer

# Cockpit nodes
@onready var status_panel = $HUD/SidebarUI/Content/VBoxContainer/StatusPanel
@onready var weapons_panel = $HUD/SidebarUI/Content/VBoxContainer/WeaponsPanel
@onready var controls_panel = $HUD/SidebarUI/Content/VBoxContainer/ControlsPanel
@onready var sidebar_panel = $HUD/SidebarUI/Panel

var ghost_tower: Node2D
var debug_mode: bool = false
var grid_size: float = 40.0
var sidebar_width: float = 250.0
var gold: int = 200
var lives: int = 20
var level: int = 1
var enemies_spawned: int = 0
var current_speed: float = 1.0
var selected_type: String = "basic"
var current_theme = null

# Long Press
var is_pressing: bool = false
var press_time: float = 0.0
var long_press_threshold: float = 0.5
var press_start_pos: Vector2

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	
	var manager = get_node_or_null("/root/ThemeManager")
	if manager:
		manager.theme_updated.connect(_on_theme_updated)
		_on_theme_updated(manager.current_colors)
	
	generate_random_path()
	update_hud()
	update_ghost()
	$SpawnTimer.start()

func _on_theme_updated(colors: Dictionary):
	current_theme = colors
	for p in [status_panel, weapons_panel, controls_panel]:
		if p:
			var style = StyleBoxFlat.new()
			style.bg_color = colors["ui_panel"]
			style.border_color = colors["accent"]
			style.border_width_left = 1; style.border_width_top = 1
			style.border_width_right = 1; style.border_width_bottom = 1
			style.corner_radius_top_left = 4; style.corner_radius_top_right = 4
			style.corner_radius_bottom_right = 4; style.corner_radius_bottom_left = 4
			p.add_theme_stylebox_override("panel", style)
	
	if sidebar_panel:
		var style = sidebar_panel.get_theme_stylebox("panel").duplicate()
		if style is StyleBoxFlat:
			style.border_color = colors["accent"]; style.border_color.a = 0.2
			sidebar_panel.add_theme_stylebox_override("panel", style)

func generate_random_path() -> void:
	var sw = 1200.0
	var sh = 900.0
	var cols = floor(sw / grid_size)
	var rows = floor(sh / grid_size)
	var best: PackedVector2Array = []
	
	for att in range(100):
		var astar = AStar2D.new()
		for x in range(1, cols - 1):
			for y in range(1, rows - 1):
				var id = x + y * cols
				astar.add_point(id, Vector2(x, y))
				astar.set_point_weight_scale(id, randf_range(1.0, 50.0))
		for x in range(1, cols - 1):
			for y in range(1, rows - 1):
				var id = x + y * cols
				for d in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
					var n = (x + d.x) + (y + d.y) * cols
					if astar.has_point(n): astar.connect_points(id, n)
		
		var sy = randi_range(2, rows - 3)
		var sid = 1 + sy * cols
		var w1 = (cols - 2) + 1 * cols
		var w2 = (cols - 2) + (rows - 2) * cols
		
		var p1 = astar.get_point_path(sid, w1)
		var p2 = astar.get_point_path(w1, w2)
		var p3 = astar.get_point_path(w2, sid)
		
		if p1.size() > 0 and p2.size() > 0 and p3.size() > 0:
			var c = Array(p1)
			for i in range(1, p2.size()): c.append(p2[i])
			for i in range(1, p3.size()): c.append(p3[i])
			if c.size() > best.size():
				best = PackedVector2Array(c)
				if best.size() > 300: break

	if best.size() > 0:
		var curve = Curve2D.new()
		var shared_y = best[0].y * grid_size + grid_size / 2.0
		curve.add_point(Vector2(-grid_size, shared_y))
		curve.add_point(Vector2(grid_size / 2.0, shared_y))
		for p in best: curve.add_point(p * grid_size + Vector2(grid_size / 2.0, grid_size / 2.0))
		curve.add_point(Vector2(grid_size / 2.0, shared_y))
		curve.add_point(Vector2(-grid_size, shared_y))
		path.curve = curve
		
		if visual_path:
			visual_path.points = curve.get_baked_points()
			visual_path.width = 4.0
			visual_path.default_color = Color(0.4, 0.6, 1, 0.8)
			if visual_path.has_node("InnerLine"): 
				visual_path.get_node("InnerLine").hide()

func update_ghost():
	if is_instance_valid(ghost_tower): ghost_tower.queue_free()
	ghost_tower = tower_scenes[selected_type].instantiate()
	ghost_tower.modulate = Color(1, 1, 1, 0.5)
	ghost_tower.z_index = 100
	ghost_tower.set_script(null) 
	for child in ghost_tower.get_children():
		if child is Control: child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ghost_tower)

func _process(delta: float):
	if is_pressing:
		press_time += delta
		if press_time >= long_press_threshold:
			remove_tower_at(press_start_pos); is_pressing = false; press_time = 0.0
	var raw = get_global_mouse_position()
	var aw = 1200.0
	if raw.x > aw: ghost_tower.visible = false; return
	ghost_tower.visible = true
	var snapped = Vector2(floor(raw.x / 40.0) * 40.0 + 20.0, floor(raw.y / 40.0) * 40.0 + 20.0)
	ghost_tower.global_position = snapped
	var can = not is_on_path(snapped) and gold >= tower_costs[selected_type] and not is_tower_at(snapped)
	ghost_tower.modulate = Color(1, 1, 1, 0.5) if can else Color(2, 0, 0, 0.5)

func _input(event: InputEvent):
	if event.is_action_pressed("ui_cancel"): get_tree().quit()
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_G: gold = 99999; update_hud()
		if event.keycode == KEY_R: generate_random_path()
		if event.keycode == KEY_K:
			for e in get_tree().get_nodes_in_group("enemies"): e.take_damage(9999)
	var raw = get_global_mouse_position()
	if raw.x > 1200.0: return
	var snapped = Vector2(floor(raw.x / 40.0) * 40.0 + 20.0, floor(raw.y / 40.0) * 40.0 + 20.0)
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed: is_pressing = true; press_time = 0.0; press_start_pos = snapped
			elif is_pressing:
				if press_time < long_press_threshold:
					if not is_on_path(snapped) and gold >= tower_costs[selected_type] and not is_tower_at(snapped): place_tower(snapped)
				is_pressing = false
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed: remove_tower_at(snapped)

func is_on_path(pos: Vector2) -> bool:
	var lp = path.to_local(pos)
	return lp.distance_to(path.curve.get_closest_point(lp)) < 15.0

func is_tower_at(pos: Vector2) -> bool:
	for t in towers_container.get_children():
		if t.global_position.distance_to(pos) < 5.0: return true
	return false

func place_tower(pos: Vector2):
	gold -= tower_costs[selected_type]
	var t = tower_scenes[selected_type].instantiate()
	t.global_position = pos; t.z_index = 50; t.add_to_group("towers"); t.set_meta("tower_type", selected_type)
	towers_container.add_child(t); update_hud()

func remove_tower_at(pos: Vector2):
	for t in towers_container.get_children():
		if t.global_position.distance_to(pos) < 5.0:
			gold += floor(tower_costs[t.get_meta("tower_type", "basic")] * 0.5)
			t.queue_free(); update_hud(); return

func _on_basic_btn_pressed(): selected_type = "basic"; update_ghost()
func _on_pulse_btn_pressed(): selected_type = "pulse"; update_ghost()
func _on_thermal_lance_btn_pressed(): selected_type = "thermal_lance"; update_ghost()
func _on_overclock_btn_pressed(): selected_type = "overclock"; update_ghost()
func _on_scrambler_btn_pressed(): selected_type = "scrambler"; update_ghost()

func on_enemy_killed(r: int): gold += r; update_hud()
func on_enemy_escaped():
	lives -= 1; update_hud()
	if lives <= 0: get_tree().reload_current_scene()

func update_hud():
	if is_instance_valid(gold_label): gold_label.text = "GOLD: " + str(gold)
	if is_instance_valid(lives_label): lives_label.text = "LIVES: " + str(lives)
	if is_instance_valid(level_label): level_label.text = "LEVEL: " + str(level)
	if is_instance_valid(speed_button): speed_button.text = "SPEED: " + str(current_speed) + "X"

func _on_speed_button_pressed():
	current_speed = 3.0 if current_speed == 1.0 else 1.0
	Engine.time_scale = current_speed; update_hud()

func _on_pause_btn_pressed():
	get_tree().paused = !get_tree().paused
	pause_btn.text = "RESUME" if get_tree().paused else "PAUSE"

func _on_debug_btn_pressed():
	debug_mode = !debug_mode
	get_tree().call_group("debuggable", "set_debug", debug_mode)

func _on_restart_btn_pressed(): get_tree().paused = false; get_tree().reload_current_scene()
func _on_settings_btn_pressed(): get_tree().root.add_child(settings_menu_scene.instantiate()); get_tree().paused = true

func _on_spawn_timer_timeout():
	enemies_spawned += 1
	print("MAP: Spawning enemy #", enemies_spawned)
	if enemies_spawned % 10 == 0: level += 1; update_hud()
	var e = enemy_scene.instantiate()
	path.add_child(e); e.setup(level)
	e.escaped.connect(on_enemy_escaped); e.killed.connect(on_enemy_killed)

func _draw():
	if is_instance_valid(path) and path.curve:
		var pts = path.curve.get_baked_points()
		if pts.size() > 1:
			draw_polyline(pts, Color(0.4, 0.6, 1, 0.3), 2.0) # Thin faint path
	
	if debug_mode:
		var pts = path.curve.get_baked_points()
		if pts.size() > 1:
			draw_polyline(pts, Color(1, 0, 1, 1), 1.0)
		var p0 = path.curve.get_point_position(0)
		draw_circle(p0, 10.0, Color(1, 1, 1, 1))
