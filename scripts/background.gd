extends Node2D

var chips = []
var traces = []

func _ready():
	add_to_group("debuggable")
	generate_circuitry()
	queue_redraw()

func set_debug(_val: bool):
	queue_redraw()

func generate_circuitry():
	var sidebar_width = 250.0
	var screen_size = get_viewport_rect().size
	var arena_width = screen_size.x
	var grid_size = 40.0
	
	# Generate "Microchips" (Rectangles)
	for i in range(15):
		var w = randi_range(1, 3) * grid_size
		var h = randi_range(1, 3) * grid_size
		var x = floor(randf_range(0, arena_width - w) / grid_size) * grid_size
		var y = floor(randf_range(0, screen_size.y - h) / grid_size) * grid_size
		chips.append(Rect2(x, y, w, h))
		
	# Generate "Data Traces" (L-shaped lines)
	for i in range(30):
		var start = Vector2(
			floor(randf_range(0, arena_width) / grid_size) * grid_size,
			floor(randf_range(0, screen_size.y) / grid_size) * grid_size
		)
		var mid_x = floor(randf_range(0, arena_width) / grid_size) * grid_size
		var mid = Vector2(mid_x, start.y)
		var end_y = floor(randf_range(0, screen_size.y) / grid_size) * grid_size
		var end = Vector2(mid_x, end_y)
		traces.append([start, mid, end])

func _draw():
	var sidebar_width = 250.0
	var screen_size = get_viewport_rect().size
	var arena_width = screen_size.x
	var grid_size = 40.0
	var is_debug = false
	if get_parent().has_method("is_class") and get_parent().get("debug_mode") != null:
		is_debug = get_parent().debug_mode
	
	if is_debug:
		# Draw Checkerboard (faint clinical blue)
		for x in range(0, int(arena_width / grid_size)):
			for y in range(0, int(screen_size.y / grid_size)):
				if (x + y) % 2 == 0:
					draw_rect(Rect2(x * grid_size, y * grid_size, grid_size, grid_size), Color(0.5, 0.7, 1, 0.05))
				# Draw cell center dot (surgical green)
				draw_circle(Vector2(x * grid_size + grid_size/2.0, y * grid_size + grid_size/2.0), 1.5, Color(0.2, 0.8, 0.4, 0.5))
	
	# Draw Grid (faint gray)
	var grid_color = Color(0.5, 0.6, 0.7, 0.2) if is_debug else Color(0.7, 0.75, 0.8, 0.1)
	var grid_width = 2.0 if is_debug else 1.0
	
	for x in range(0, int(arena_width) + 1, int(grid_size)):
		draw_line(Vector2(x, 0), Vector2(x, screen_size.y), grid_color, grid_width)
	for y in range(0, int(screen_size.y) + 1, int(grid_size)):
		draw_line(Vector2(0, y), Vector2(arena_width, y), grid_color, grid_width)

	# Draw Chips (Metallic/Surgical Gray)
	var chip_color = Color(0.75, 0.78, 0.8, 1.0)
	for chip in chips:
		draw_rect(chip, chip_color, true)
		draw_rect(chip, chip_color.darkened(0.1), false, 2.0) # Outline
		
	# Draw Traces (Medical Green and Oxygen Blue)
	for i in range(traces.size()):
		var t = traces[i]
		var trace_color = Color(0.3, 0.8, 0.5, 0.4) if i % 2 == 0 else Color(0.4, 0.6, 0.9, 0.4)
		draw_line(t[0], t[1], trace_color, 2.0)
		draw_line(t[1], t[2], trace_color, 2.0)
		draw_circle(t[0], 3.0, trace_color)
		draw_circle(t[2], 3.0, trace_color)
