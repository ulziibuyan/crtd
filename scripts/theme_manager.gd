extends Node

signal theme_updated(colors: Dictionary)

# Define Theme Palettes (Retro Medical Terminal Colors)
var themes = {
	"morning": { # Surgical Clinical (White/Cyan)
		"bg_tint": Color(0.1, 0.12, 0.15, 1.0), # Dark base for better dot visibility
		"grid": Color(0.4, 0.6, 1.0, 0.3),
		"accent": Color(0.2, 0.8, 1.0, 0.6),
		"ui_panel": Color(0.1, 0.12, 0.15, 0.8)
	},
	"afternoon": { # High-Intensity Ops (Teal/Green)
		"bg_tint": Color(0.05, 0.08, 0.07, 1.0),
		"grid": Color(0.2, 0.8, 0.4, 0.3),
		"accent": Color(0.1, 0.7, 0.5, 0.6),
		"ui_panel": Color(0.05, 0.1, 0.08, 0.8)
	},
	"night": { # Emergency Red (Deep Red/Black)
		"bg_tint": Color(0.05, 0.02, 0.02, 1.0),
		"grid": Color(0.9, 0.2, 0.2, 0.3),
		"accent": Color(0.8, 0.1, 0.1, 0.6),
		"ui_panel": Color(0.15, 0.05, 0.05, 0.8)
	}
}

var current_colors = themes["morning"]
var manual_theme: String = "" # Empty means auto

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	update_theme()
	
	# Update every minute
	var timer = Timer.new()
	timer.wait_time = 60.0
	timer.autostart = true
	timer.timeout.connect(update_theme)
	add_child(timer)

func update_theme():
	if manual_theme != "" and themes.has(manual_theme):
		current_colors = themes[manual_theme]
		theme_updated.emit(current_colors)
		return

	var time = Time.get_time_dict_from_system()
	var hour = time.hour
	
	var new_theme = "night"
	if hour >= 6 and hour < 12: new_theme = "morning"
	elif hour >= 12 and hour < 18: new_theme = "afternoon"
	
	current_colors = themes[new_theme]
	theme_updated.emit(current_colors)
	print("Theme updated to: ", new_theme, " (Hour: ", hour, ")")

func set_manual_theme(theme_name: String):
	manual_theme = theme_name
	update_theme()
