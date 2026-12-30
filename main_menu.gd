extends Control
const SIMULATOR_SCENE_PATH: String = "res://simulator.tscn"
func _ready() -> void:
	$MenuPanel/Margin/VBox/StartButton.pressed.connect(_on_start_pressed)
	$MenuPanel/Margin/VBox/SettingsButton.pressed.connect(_on_settings_pressed)
	var quit_button := $MenuPanel/Margin/VBox/QuitButton as Button
	if OS.has_feature("web"):
		quit_button.visible = false
	else:
		quit_button.pressed.connect(_on_quit_pressed)
func _on_start_pressed() -> void:
	CircuitManager.reset()
	get_tree().change_scene_to_file(SIMULATOR_SCENE_PATH)
func _on_settings_pressed() -> void:
	$SettingsMenu.open_menu()
func _on_quit_pressed() -> void:
	get_tree().quit()