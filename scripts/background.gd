extends Node2D

var chips = []
var traces = []
var current_theme = null

func _ready():
	add_to_group("debuggable")
	generate_circuitry()
	
	var manager = get_node_or_null("/root/ThemeManager")
	if manager:
		manager.theme_updated.connect(_on_theme_updated)
		current_theme = manager.current_colors
	
	queue_redraw()

func _on_theme_updated(colors: Dictionary):
	current_theme = colors
	queue_redraw()

func set_debug(_val: bool):
	queue_redraw()

func generate_circuitry():
	var screen_size = Vector2(1450, 900)
	var grid_size = 40.0
	
	for i in range(15):
		var w = randi_range(1, 3) * grid_size
		var h = randi_range(1, 3) * grid_size
		var x = floor(randf_range(0, screen_size.x - w) / grid_size) * grid_size
		var y = floor(randf_range(0, screen_size.y - h) / grid_size) * grid_size
		chips.append(Rect2(x, y, w, h))
		
	for i in range(30):
		var start = Vector2(
			floor(randf_range(0, screen_size.x) / grid_size) * grid_size,
			floor(randf_range(0, screen_size.y) / grid_size) * grid_size
		)
		var mid_x = floor(randf_range(0, screen_size.x) / grid_size) * grid_size
		var mid = Vector2(mid_x, start.y)
		var end_y = floor(randf_range(0, screen_size.y) / grid_size) * grid_size
		var end = Vector2(mid_x, end_y)
		traces.append([start, mid, end])

func _draw():
	var screen_size = Vector2(1450, 900)
	var grid_size = 40.0
	var is_debug = false
	if get_parent().has_method("is_class") and get_parent().get("debug_mode") != null:
		is_debug = get_parent().debug_mode
	
	var theme = current_theme
	if not theme:
		theme = {
			"bg_tint": Color(0.85, 0.88, 0.9, 1.0),
			"grid": Color(0.4, 0.6, 0.8, 0.1),
			"accent": Color(0.3, 0.8, 0.5, 0.4)
		}

	draw_rect(Rect2(0, 0, screen_size.x, screen_size.y), theme["bg_tint"])
	
	var grid_color = theme["grid"]
	var grid_width = 2.0 if is_debug else 1.0
	
	for x in range(0, int(screen_size.x) + 1, int(grid_size)):
		draw_line(Vector2(x, 0), Vector2(x, screen_size.y), grid_color, grid_width)
	for y in range(0, int(screen_size.y) + 1, int(grid_size)):
		draw_line(Vector2(0, y), Vector2(screen_size.x, y), grid_color, grid_width)

	var chip_color = Color(0.75, 0.78, 0.8, 1.0).lerp(theme["bg_tint"], 0.2)
	for chip in chips:
		draw_rect(chip, chip_color, true)
		draw_rect(chip, chip_color.darkened(0.1), false, 2.0)
		
	for i in range(traces.size()):
		var t = traces[i]
		var trace_color = theme["accent"] if i % 2 == 0 else theme["grid"]
		trace_color.a = 0.4
		draw_line(t[0], t[1], trace_color, 2.0)
		draw_line(t[1], t[2], trace_color, 2.0)
		draw_circle(t[0], 3.0, trace_color)
		draw_circle(t[2], 3.0, trace_color)
