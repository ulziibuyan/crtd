extends CanvasLayer

func _ready():
	%MasterSlider.value_changed.connect(_on_master_changed)
	%MusicSlider.value_changed.connect(_on_music_changed)
	%ThemeOption.item_selected.connect(_on_theme_selected)
	%FullscreenCheck.toggled.connect(_on_fullscreen_toggled)
	%CloseBtn.pressed.connect(_on_close_pressed)
	%ExitBtn.pressed.connect(_on_exit_pressed)
	
	# Initialize values from current state
	%FullscreenCheck.button_pressed = (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	
	# Initialize theme dropdown
	var manager = get_node_or_null("/root/ThemeManager")
	if manager:
		match manager.manual_theme:
			"": %ThemeOption.selected = 0
			"morning": %ThemeOption.selected = 1
			"afternoon": %ThemeOption.selected = 2
			"night": %ThemeOption.selected = 3

func _on_theme_selected(index: int):
	var manager = get_node_or_null("/root/ThemeManager")
	if not manager: return
	
	match index:
		0: manager.set_manual_theme("") # Auto
		1: manager.set_manual_theme("morning")
		2: manager.set_manual_theme("afternoon")
		3: manager.set_manual_theme("night")

func _on_master_changed(value):
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(value))

func _on_music_changed(value):
	var bus_idx = AudioServer.get_bus_index("Music")
	if bus_idx != -1:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(value))

func _on_fullscreen_toggled(pressed):
	if pressed:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

func _on_close_pressed():
	get_tree().paused = false
	queue_free()

func _on_exit_pressed():
	get_tree().quit()
