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
		
	for i in range(40):
		var start = Vector2(
			floor(randf_range(0, screen_size.x) / grid_size) * grid_size,
			floor(randf_range(0, screen_size.y) / grid_size) * grid_size
		)
		var length = randi_range(5, 15)
		var dir = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP].pick_random()
		var pts = []
		for j in range(length):
			pts.append(start + dir * j * grid_size)
		traces.append(pts)

func _process(_delta):
	pass

func _draw():
	var screen_size = Vector2(1450, 900)
	var dot_spacing = 20.0
	
	var theme = current_theme
	if not theme:
		theme = {
			"bg_tint": Color(0.02, 0.03, 0.05, 1.0),
			"grid": Color(0.4, 0.6, 0.8, 0.2),
			"accent": Color(0.3, 0.8, 0.5, 0.4)
		}

	draw_rect(Rect2(0, 0, screen_size.x, screen_size.y), theme["bg_tint"])
	
	var grid_dot_color = theme["grid"]
	grid_dot_color.a = 0.15
	for x in range(0, int(screen_size.x) + 1, int(dot_spacing)):
		for y in range(0, int(screen_size.y) + 1, int(dot_spacing)):
			draw_circle(Vector2(x, y), 1.2, grid_dot_color)

	for chip in chips:
		var chip_color = theme["accent"].lerp(Color.WHITE, 0.2)
		chip_color.a = 0.3
		for x in range(int(chip.position.x), int(chip.end.x), 10):
			for y in range(int(chip.position.y), int(chip.end.y), 10):
				draw_circle(Vector2(x + 5, y + 5), 2.0, chip_color)
		
	for pts in traces:
		var trace_color = theme["accent"]
		trace_color.a = 0.3 # Constant alpha
		for pt in pts:
			draw_circle(pt, 2.0, trace_color) # Constant size
