extends Node2D

var parent_map

func _ready():
	parent_map = get_parent()
	z_index = 10 
	if parent_map and parent_map.has_signal("path_changed"):
		parent_map.path_changed.connect(queue_redraw)
	queue_redraw()

func _process(_delta):
	pass

func _draw():
	if not parent_map or not is_instance_valid(parent_map.path) or not parent_map.path.curve:
		return
		
	var path = parent_map.path
	var baked_pts = path.curve.get_baked_points()
	var theme_accent = parent_map.current_theme["accent"] if parent_map.current_theme else Color(0.4, 0.6, 1, 1)
	
	var dot_color = theme_accent
	dot_color.a = 0.7
	
	for i in range(baked_pts.size()):
		var pt = baked_pts[i]
		
		# Calculate direction for parallel offset
		var tangent = Vector2.RIGHT
		if i < baked_pts.size() - 1:
			tangent = (baked_pts[i+1] - pt).normalized()
		elif i > 0:
			tangent = (pt - baked_pts[i-1]).normalized()
			
		var normal = Vector2(-tangent.y, tangent.x)
		var lane_offset = normal * 5.0 # Distance between the two dots
		
		# Draw the pair of dots (Double Dots)
		draw_circle(pt + lane_offset, 2.2, dot_color)
		draw_circle(pt - lane_offset, 2.2, dot_color)
		
		# Add a tiny bright core to each for high-fidelity look
		var core_color = Color.WHITE.lerp(dot_color, 0.4)
		draw_circle(pt + lane_offset, 1.0, core_color)
		draw_circle(pt - lane_offset, 1.0, core_color)
