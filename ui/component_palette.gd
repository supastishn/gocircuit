extends PanelContainer
## Component browser only. Reuses the simulator's existing placement buttons.
const MODELS := preload("res://components/model_display.gd").MODELS
var simulator: Node3D
var toggle: Button

func install(owner_simulator: Node3D) -> void:
	simulator = owner_simulator
	name = "ComponentPalette"
	var ui := simulator.get_node("CanvasLayer/Control")
	ui.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	anchor_bottom = 1.0
	offset_left = 12
	offset_top = 84
	offset_right = 256
	offset_bottom = -12
	var style := StyleBoxFlat.new()
	style.bg_color = Color("202b3b")
	style.set_corner_radius_all(12)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.name = "Body"
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var title := Label.new()
	title.text = "COMPONENTS"
	column.add_child(title)
	var hint := Label.new()
	hint.text = "Tap to place · Drag onto floor"
	hint.add_theme_font_size_override("font_size", 12)
	column.add_child(hint)
	var old_scroll := simulator.get_node("CanvasLayer/Control/HBox/PaletteScroll")
	var old_row := old_scroll.get_node("PaletteHBox")
	var scroll := ScrollContainer.new()
	scroll.name = "PaletteScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "Items"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for button in old_row.get_children():
		button.reparent(list)
		button.custom_minimum_size = Vector2(204, 106)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_constant_override("outline_size", 2)
		var caption: String = button.text
		button.text = ""
		_add_preview(button, MODELS[caption])
		var label := Label.new()
		label.text = caption
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.position = Vector2(12, 76)
		button.add_child(label)
	old_scroll.get_parent().remove_child(old_scroll)
	old_scroll.queue_free()
	toggle = Button.new()
	toggle.name = "ComponentsButton"
	toggle.text = "Hide parts"
	toggle.custom_minimum_size = Vector2(130, 52)
	toggle.focus_mode = Control.FOCUS_NONE
	var bar := simulator.get_node("CanvasLayer/Control/HBox")
	bar.add_child(toggle)
	bar.move_child(toggle, 0)
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	bar.move_child(spacer, 1)
	toggle.pressed.connect(_toggle)
	simulator.get_node("CanvasLayer/DPadContainer").position.x = 276
	ui.get_node("StatusLabel").offset_left = 272

func _toggle() -> void:
	visible = not visible
	toggle.text = "Hide parts" if visible else "Show parts"
	simulator.get_node("CanvasLayer/DPadContainer").position.x = 276 if visible else 24
	simulator.get_node("CanvasLayer/Control/StatusLabel").offset_left = 272 if visible else 12

func _add_preview(button: Button, model_scene: PackedScene) -> void:
	var container := SubViewportContainer.new()
	container.position = Vector2(8, 4)
	container.size = Vector2(188, 72)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(container)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(188, 72)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	container.add_child(viewport)
	var model := model_scene.instantiate() as Node3D
	viewport.add_child(model)
	var bounds := AABB()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.name != "ContactShadow":
			bounds = bounds.merge(mesh.global_transform * mesh.get_aabb())
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(bounds.size.z, bounds.size.x * 72.0 / 188.0) * 1.12
	viewport.add_child(camera)
	camera.position = bounds.get_center() + Vector3.UP * 5.0
	camera.rotation_degrees.x = -90.0
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, -30, 0)
	light.light_energy = 1.5
	viewport.add_child(light)
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color.WHITE
	settings.ambient_light_energy = 0.55
	environment.environment = settings
	viewport.add_child(environment)
