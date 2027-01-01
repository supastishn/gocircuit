extends Node3D
const FLOOR_SURFACE_Y: float = 0.138
const FLOOR_CLAMP_LIMIT: float = 48.0
const PIN_COLLISION_MASK: int = 4
const COMPONENT_COLLISION_MASK: int = 2
const POINTER_TAP_THRESHOLD_PX: float = 16.0
const RAY_LENGTH: float = 500.0
const SCRIPT_EXPORT_FLAGS: int = PROPERTY_USAGE_SCRIPT_VARIABLE | PROPERTY_USAGE_EDITOR
const MAIN_MENU_SCENE_PATH: String = "res://main_menu.tscn"
const COMPONENT_SCENE: PackedScene = preload("res://components/component.tscn")
const WIRE_SCRIPT: Script = preload("res://components/wire.gd")
const RESISTOR_SCRIPT: Script = preload("res://components/linear/resistor/resistor.gd")
const BATTERY_SCRIPT: Script = preload("res://components/linear/battery/battery.gd")
const CAPACITOR_SCRIPT: Script = preload("res://components/linear/capacitor/capacitor.gd")
const CURRENT_SOURCE_SCRIPT: Script = preload("res://components/linear/current_source/current_source.gd")
const SWITCH_SCRIPT: Script = preload("res://components/linear/switch/switch.gd")
const AMMETER_SCRIPT := preload("res://components/linear/ammeter/ammeter.gd")
const VOLTMETER_SCRIPT := preload("res://components/linear/voltmeter/voltmeter.gd")
const BREADBOARD_SCRIPT := preload("res://components/breadboard/breadboard.gd")
const INDUCTOR_SCRIPT := preload("res://components/linear/inductor/inductor.gd")
const POTENTIOMETER_SCRIPT := preload("res://components/linear/potentiometer/potentiometer.gd")
const NMOS_SCRIPT := preload("res://components/nonlinear/mosfet/nmos.gd")
const PMOS_SCRIPT := preload("res://components/nonlinear/mosfet/pmos.gd")
const MOTOR_SCRIPT := preload("res://components/linear/motor/motor.gd")
const DIODE_SCRIPT: Script = preload("res://components/nonlinear/diode/diode.gd")
const LED_SCRIPT: Script = preload("res://components/nonlinear/led/led.gd")
var dragging_component: Component = null
var drag_is_from_palette: bool = false
var drag_from_palette_entered_floor: bool = false
var drag_moved: bool = false
var drag_press_screen_pos: Vector2 = Vector2.ZERO
var drag_original_world_pos: Vector3 = Vector3.ZERO
var drag_offset: Vector3 = Vector3.ZERO
var drag_pointer_touch_index: int = -1
var last_pressed_touch_index: int = -1
var last_pressed_touch_pos: Vector2 = Vector2.ZERO
var selected_pin: Pin = null
var hovered_target_pin: Pin = null
var wire_press_pos: Vector2 = Vector2.ZERO
var wire_drag_started: bool = false
var wire_pointer_touch_index: int = -1
var preview_wire: Wire = null
var inspected_component: Component = null
var inspector_field_bindings: Array[Dictionary] = []
var is_running: bool = false
var topology_dirty: bool = true
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		last_pressed_touch_index = -1
		last_pressed_touch_pos = Vector2.ZERO
		if dragging_component != null:
			_cancel_active_drag()
		if selected_pin != null:
			_cancel_wiring()
func _ready() -> void:
	$CanvasLayer/Control/HBox/PaletteScroll/PaletteHBox/ResistorButton.button_down.connect(_on_palette_button_down.bind(RESISTOR_SCRIPT))
	$CanvasLayer/Control/HBox/PaletteScroll/PaletteHBox/BatteryButton.button_down.connect(_on_palette_button_down.bind(BATTERY_SCRIPT))
	$CanvasLayer/Control/HBox/PaletteScroll/PaletteHBox/CapacitorButton.button_down.connect(_on_palette_button_down.bind(CAPACITOR_SCRIPT))
	$CanvasLayer/Control/HBox/PaletteScroll/PaletteHBox/CurrentSourceButton.button_down.connect(_on_palette_button_down.bind(CURRENT_SOURCE_SCRIPT))
	$CanvasLayer/Control/HBox/PaletteScroll/PaletteHBox/DiodeButton.button_down.connect(_on_palette_button_down.bind(DIODE_SCRIPT))
	$CanvasLayer/Control/HBox/PaletteScroll/PaletteHBox/LEDButton.button_down.connect(_on_palette_button_down.bind(LED_SCRIPT))
	$CanvasLayer/Control/HBox/PaletteScroll/PaletteHBox/SwitchButton.button_down.connect(_on_palette_button_down.bind(SWITCH_SCRIPT))
	$CanvasLayer/Control/HBox/PaletteScroll/PaletteHBox/AmmeterButton.button_down.connect(_on_palette_button_down.bind(AMMETER_SCRIPT))
	$CanvasLayer/Control/HBox/PaletteScroll/PaletteHBox/VoltmeterButton.button_down.connect(_on_palette_button_down.bind(VOLTMETER_SCRIPT))
	$CanvasLayer/Control/HBox/PaletteScroll/PaletteHBox/BreadboardButton.button_down.connect(_on_palette_button_down.bind(BREADBOARD_SCRIPT))
	$CanvasLayer/Control/HBox/PaletteScroll/PaletteHBox/InductorButton.button_down.connect(_on_palette_button_down.bind(INDUCTOR_SCRIPT))
	$CanvasLayer/Control/HBox/PaletteScroll/PaletteHBox/PotentiometerButton.button_down.connect(_on_palette_button_down.bind(POTENTIOMETER_SCRIPT))
	$CanvasLayer/Control/HBox/PaletteScroll/PaletteHBox/NMOSButton.button_down.connect(_on_palette_button_down.bind(NMOS_SCRIPT))
	$CanvasLayer/Control/HBox/PaletteScroll/PaletteHBox/PMOSButton.button_down.connect(_on_palette_button_down.bind(PMOS_SCRIPT))
	$CanvasLayer/Control/HBox/PaletteScroll/PaletteHBox/MotorButton.button_down.connect(_on_palette_button_down.bind(MOTOR_SCRIPT))
	$CanvasLayer/Control/HBox/MenuButton.pressed.connect(_on_menu_button_pressed)
	$CanvasLayer/Control/HBox/SettingsButton.pressed.connect(_open_settings_page)
	$CanvasLayer/Control/HBox/RunButton.pressed.connect(_on_run_button_pressed)
	$CanvasLayer/Control/InspectorPanel/Margin/VBox/HeaderHBox/CloseButton.pressed.connect(_close_inspector)
	$CanvasLayer/Control/InspectorPanel/Margin/VBox/DeleteButton.pressed.connect(_on_delete_inspected_pressed)
	$CanvasLayer/Control/SettingsMenu.settings_applied.connect(_on_settings_applied)
	if $Camera != null:
		$Camera.set("sensitivity", CircuitManager.camera_sensitivity)
	preload("res://ui/component_palette.gd").new().install(self)
func _process(delta: float) -> void:
	if is_settings_open():
		return
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit or focus_owner is TextEdit:
		return
	var cam_movement: Vector3 = Vector3.ZERO
	if Input.is_action_pressed("left"):
		cam_movement.x -= 1.0
	if Input.is_action_pressed("right"):
		cam_movement.x += 1.0
	if Input.is_action_pressed("forward"):
		cam_movement.z -= 1.0
	if Input.is_action_pressed("backward"):
		cam_movement.z += 1.0
	if cam_movement != Vector3.ZERO:
		cam_movement = cam_movement.normalized()
		cam_movement = $Camera.basis * cam_movement
		cam_movement *= CircuitManager.camera_move_speed * delta
		$Camera.position += cam_movement
		$Camera.position.y = maxf($Camera.position.y, FLOOR_SURFACE_Y + 0.35)
func _physics_process(_delta: float) -> void:
	if not is_running:
		return
	if dragging_component != null and drag_is_from_palette:
		return
	if topology_dirty:
		_rebuild_circuit_system(false)
	var solved_v: PackedFloat64Array = CircuitManager.perform_newton_raphson()
	if not CircuitManager.last_solve_succeeded:
		_stop_simulation_with_error(CircuitManager.last_solve_error)
		return
	_advance_component_states(solved_v)
	_refresh_simulation_readouts()
func _release_text_focus_if_outside(screen_pos: Vector2) -> void:
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit or focus_owner is TextEdit:
		if not focus_owner.get_global_rect().has_point(screen_pos):
			focus_owner.release_focus()
func _input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		if event.canceled:
			if event.index == last_pressed_touch_index:
				last_pressed_touch_index = -1
				last_pressed_touch_pos = Vector2.ZERO
			if dragging_component != null and event.index == drag_pointer_touch_index:
				_cancel_active_drag()
			if selected_pin != null and event.index == wire_pointer_touch_index:
				_cancel_wiring("Wire cancelled")
			return
		if event.pressed:
			last_pressed_touch_index = event.index
			last_pressed_touch_pos = event.position
			_release_text_focus_if_outside(event.position)
		else:
			if event.index == last_pressed_touch_index:
				last_pressed_touch_index = -1
			if dragging_component != null and event.index == drag_pointer_touch_index:
				var should_consume_touch: bool = not drag_is_from_palette or drag_from_palette_entered_floor
				_finish_component_drag(event.position)
				if should_consume_touch:
					get_viewport().set_input_as_handled()
				return
			if selected_pin != null and event.index == wire_pointer_touch_index:
				_handle_wire_pointer_release(event.position)
	elif event is InputEventScreenDrag:
		if dragging_component != null and event.index == drag_pointer_touch_index:
			if drag_is_from_palette and _is_palette_toolbar_position(event.position):
				if event.position.distance_to(drag_press_screen_pos) >= POINTER_TAP_THRESHOLD_PX:
					drag_moved = true
				return
			_update_dragging_component(event.position)
			get_viewport().set_input_as_handled()
			return
		if selected_pin != null and event.index == wire_pointer_touch_index:
			_update_preview_wire(event.position)
	elif event is InputEventMouseButton:
		if event.pressed:
			_release_text_focus_if_outside(event.position)
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			if dragging_component != null and drag_pointer_touch_index == -1:
				var should_consume_mouse: bool = not drag_is_from_palette or drag_from_palette_entered_floor
				_finish_component_drag(event.position)
				if should_consume_mouse:
					get_viewport().set_input_as_handled()
				return
			if selected_pin != null and wire_pointer_touch_index == -1:
				_handle_wire_pointer_release(event.position)
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			if dragging_component != null:
				_cancel_active_drag()
				get_viewport().set_input_as_handled()
				return
			if selected_pin != null:
				_cancel_wiring("Wire cancelled")
				get_viewport().set_input_as_handled()
				return
	elif event is InputEventMouseMotion:
		if dragging_component != null and drag_pointer_touch_index == -1:
			if drag_is_from_palette and _is_palette_toolbar_position(event.position):
				if event.position.distance_to(drag_press_screen_pos) >= POINTER_TAP_THRESHOLD_PX:
					drag_moved = true
				return
			_update_dragging_component(event.position)
			get_viewport().set_input_as_handled()
			return
		if selected_pin != null and wire_pointer_touch_index == -1:
			_update_preview_wire(event.position)
func _unhandled_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if is_settings_open():
		return
	if dragging_component != null:
		return
	if event is InputEventScreenTouch:
		if event.canceled:
			return
		if event.pressed:
			if _is_touch_on_ui(event.position):
				return
			if _handle_world_press(event.position, event.index):
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if _is_touch_on_ui(event.position):
				return
			if _handle_world_press(event.position, -1):
				get_viewport().set_input_as_handled()
func is_settings_open() -> bool:
	var settings_menu := get_node_or_null("CanvasLayer/Control/SettingsMenu") as Control
	return settings_menu != null and settings_menu.visible
func should_block_camera_at(screen_pos: Vector2) -> bool:
	if is_settings_open():
		return true
	if dragging_component != null:
		return true
	if _raycast_pin(screen_pos) != null:
		return true
	if _raycast_component(screen_pos) != null:
		return true
	return false
func _on_palette_button_down(component_script: Script) -> void:
	if selected_pin != null:
		_cancel_wiring()
	if dragging_component != null:
		_cancel_active_drag()
	var instance := COMPONENT_SCENE.instantiate() as Node3D
	instance.set_script(component_script)
	var component := instance as Component
	if component == null:
		instance.queue_free()
		return
	if component_script == RESISTOR_SCRIPT:
		var clamped_default: float = clampf(
			CircuitManager.default_resistor_resistance,
			CircuitManager.min_user_property_value,
			CircuitManager.max_user_property_value
		)
		component.set("resistance", clamped_default)
	dragging_component = component
	drag_is_from_palette = true
	# Show a camera-aimed preview immediately; mobile taps should not look like a no-op.
	drag_from_palette_entered_floor = false
	drag_moved = false
	drag_offset = Vector3.ZERO
	drag_pointer_touch_index = last_pressed_touch_index
	var pointer_pos: Vector2 = last_pressed_touch_pos if drag_pointer_touch_index != -1 else get_viewport().get_mouse_position()
	drag_press_screen_pos = pointer_pos
	$Components.add_child(component)
	component.visible = true
	var aim_y: float = FLOOR_SURFACE_Y + component.get_floor_offset() + 0.12
	component.global_position = _get_camera_aim_floor_position(aim_y)
	_set_status("Tap to place " + component.get_component_name() + " at camera aim, or drag onto floor")
func _on_menu_button_pressed() -> void:
	_commit_all_inspector_inputs()
	if dragging_component != null:
		_cancel_active_drag()
	if selected_pin != null:
		_cancel_wiring()
	is_running = false
	CircuitManager.reset()
	get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)
func _on_run_button_pressed() -> void:
	_commit_all_inspector_inputs()
	if dragging_component != null and drag_is_from_palette:
		_cancel_active_drag()
	if selected_pin != null:
		_cancel_wiring()
	var run_button := $CanvasLayer/Control/HBox/RunButton as Button
	if is_running:
		is_running = false
		run_button.text = "Run"
		_clear_component_label_readouts()
		_update_inspector_readout()
		_set_status("Simulation stopped")
		return
	_reset_all_component_states()
	_rebuild_circuit_system(true)
	is_running = true
	run_button.text = "Stop"
	var dt_ms: float = 1000.0 / float(maxi(Engine.physics_ticks_per_second, 1))
	_set_status("Simulation running (dt = %.2f ms)" % dt_ms)
func _rebuild_circuit_system(clear_cache: bool) -> void:
	CircuitManager.prepare_nodes()
	CircuitManager.prepare_jacobian(clear_cache)
	topology_dirty = false
func _reset_all_component_states() -> void:
	for child in $Components.get_children():
		var comp := child as Component
		if comp != null and not comp.is_queued_for_deletion():
			comp.reset_state()
func _advance_component_states(solved_v: PackedFloat64Array) -> void:
	for child in $Components.get_children():
		var comp := child as Component
		if comp != null and not comp.is_queued_for_deletion():
			comp.step_state(solved_v, CircuitManager.pins)
func _stop_simulation_with_error(error_message: String) -> void:
	is_running = false
	var run_button := $CanvasLayer/Control/HBox/RunButton as Button
	run_button.text = "Run"
	_clear_component_label_readouts()
	_update_inspector_readout()
	var message: String = error_message if not error_message.is_empty() else "Simulation error"
	push_warning(message)
	_set_status("Error: " + message)
func _clear_component_label_readouts() -> void:
	for child in $Components.get_children():
		var comp := child as Component
		if comp != null and not comp.is_queued_for_deletion():
			comp.update_label_readout()
			if comp is LED_SCRIPT:
				comp.update_brightness(0.0)
func _refresh_simulation_readouts() -> void:
	for child in $Components.get_children():
		var comp := child as Component
		if comp == null or comp.is_queued_for_deletion():
			continue
		if comp.pins.size() >= 2:
			var v0: Variant = CircuitManager.get_pin_voltage(comp.pins[0].id)
			var v1: Variant = CircuitManager.get_pin_voltage(comp.pins[1].id)
			if v0 != null and v1 != null:
				var voltage := float(v0) - float(v1)
				var readout := ""
				if comp is AMMETER_SCRIPT:
					readout = "%s A" % _format_value(CircuitManager.guess[comp.current_index])
				elif comp is VOLTMETER_SCRIPT:
					readout = "%s V" % _format_value(voltage) if comp.has_common_reference else "— V"
				elif CircuitManager.show_voltage_overlays:
					readout = "dV: %s V" % _format_value(voltage)
				if comp is LED_SCRIPT:
					comp.update_brightness(voltage)
					if comp.is_overcurrent:
						if not readout.is_empty():
							readout += "\n"
						readout += comp.overcurrent_warning()
				comp.update_label_readout(readout)
				continue
		comp.update_label_readout()
	_update_inspector_readout()
func _format_value(val: float) -> String:
	var mag: float = absf(val)
	if mag > 0.0 and (mag < 1e-3 or mag >= 1e5):
		var exponent: int = int(floor(log(mag) / log(10.0)))
		var mantissa: float = val / pow(10.0, exponent)
		var exponent_sign: String = "+" if exponent >= 0 else ""
		return "%.4f" % mantissa + "e" + exponent_sign + str(exponent)
	return "%.4f" % val
func _handle_world_press(screen_pos: Vector2, touch_index: int) -> bool:
	var hit_pin: Pin = _raycast_pin(screen_pos)
	if hit_pin != null:
		if selected_pin == null:
			selected_pin = hit_pin
			wire_press_pos = screen_pos
			wire_drag_started = true
			wire_pointer_touch_index = touch_index
			selected_pin.set_highlighted(true, Color(1.0, 0.85, 0.2))
			_create_preview_wire(selected_pin.get_wire_anchor_position())
			_set_status("Click or drag to another pin to add wire")
			return true
		if hit_pin == selected_pin:
			_cancel_wiring("Wire cancelled")
			return true
		_create_wire(selected_pin, hit_pin)
		_cancel_wiring()
		return true
	if selected_pin != null:
		wire_press_pos = screen_pos
		wire_drag_started = false
		wire_pointer_touch_index = touch_index
	var hit_component: Component = _raycast_component(screen_pos)
	if hit_component != null:
		if selected_pin != null:
			_cancel_wiring()
		dragging_component = hit_component
		drag_is_from_palette = false
		drag_moved = false
		drag_press_screen_pos = screen_pos
		drag_original_world_pos = hit_component.global_position
		drag_pointer_touch_index = touch_index
		var lift_y: float = FLOOR_SURFACE_Y + hit_component.get_floor_offset() + 0.12
		var hit_point: Variant = _try_screen_to_floor(screen_pos, lift_y)
		if hit_point != null:
			var floor_vec: Vector3 = hit_point
			drag_offset = Vector3(
				hit_component.global_position.x - floor_vec.x,
				0.0,
				hit_component.global_position.z - floor_vec.z
			)
		else:
			drag_offset = Vector3.ZERO
		return true
	return false
func _handle_wire_pointer_release(screen_pos: Vector2) -> void:
	var moved_dist: float = screen_pos.distance_to(wire_press_pos)
	if wire_drag_started:
		if moved_dist < POINTER_TAP_THRESHOLD_PX:
			wire_drag_started = false
			wire_pointer_touch_index = -1
			return
		var target_pin: Pin = _raycast_pin(screen_pos)
		if target_pin != null and target_pin != selected_pin:
			_create_wire(selected_pin, target_pin)
			_cancel_wiring()
		else:
			_cancel_wiring("Wire cancelled")
	else:
		wire_pointer_touch_index = -1
		if moved_dist < POINTER_TAP_THRESHOLD_PX:
			_cancel_wiring("Wire cancelled")
func _update_dragging_component(screen_pos: Vector2) -> void:
	if dragging_component == null:
		return
	if drag_is_from_palette:
		if not drag_moved and screen_pos.distance_to(drag_press_screen_pos) < POINTER_TAP_THRESHOLD_PX:
			return
		drag_moved = true
		if _is_touch_on_ui(screen_pos) or _is_palette_toolbar_position(screen_pos):
			return
	else:
		if not drag_moved:
			if screen_pos.distance_to(drag_press_screen_pos) < POINTER_TAP_THRESHOLD_PX:
				return
			drag_moved = true
			_set_status("Moving " + dragging_component.get_component_name())
	var lift_y: float = FLOOR_SURFACE_Y + dragging_component.get_floor_offset() + 0.12
	var floor_hit: Variant = _try_screen_to_floor(screen_pos, lift_y)
	if floor_hit != null:
		if drag_is_from_palette:
			drag_from_palette_entered_floor = true
			dragging_component.visible = true
		var floor_pos: Vector3 = floor_hit
		dragging_component.global_position = Vector3(
			clampf(floor_pos.x + drag_offset.x, -FLOOR_CLAMP_LIMIT, FLOOR_CLAMP_LIMIT),
			lift_y,
			clampf(floor_pos.z + drag_offset.z, -FLOOR_CLAMP_LIMIT, FLOOR_CLAMP_LIMIT)
		)
func _finish_component_drag(screen_pos: Vector2) -> void:
	if dragging_component == null:
		return
	if drag_is_from_palette:
		_update_dragging_component(screen_pos)
		if not drag_from_palette_entered_floor:
			if drag_moved or (_is_touch_on_ui(screen_pos) and not _is_palette_toolbar_position(screen_pos)):
				_cancel_active_drag()
				return
			var aim_drop_y: float = FLOOR_SURFACE_Y + dragging_component.get_floor_offset()
			dragging_component.global_position = _get_camera_aim_floor_position(aim_drop_y)
			dragging_component.visible = true
			topology_dirty = true
			var tapped_name: String = dragging_component.get_component_name()
			_reset_drag_state("Placed " + tapped_name)
			return
		if not dragging_component.visible:
			_cancel_active_drag()
			return
	if _is_touch_on_ui(screen_pos) or _is_palette_toolbar_position(screen_pos):
		_cancel_active_drag()
		return
	if not drag_is_from_palette and not drag_moved:
		var tapped_component: Component = dragging_component
		tapped_component.global_position = drag_original_world_pos
		_reset_drag_state("Inspecting " + tapped_component.get_component_name())
		if is_running and tapped_component is SWITCH_SCRIPT:
			tapped_component.closed = not tapped_component.closed
			_set_status("Switch ON" if tapped_component.closed else "Switch OFF")
		_inspect_component(tapped_component)
		return
	var drop_y: float = FLOOR_SURFACE_Y + dragging_component.get_floor_offset()
	var floor_hit: Variant = _try_screen_to_floor(screen_pos, drop_y)
	if floor_hit != null:
		var floor_pos: Vector3 = floor_hit
		dragging_component.global_position = Vector3(
			clampf(floor_pos.x + drag_offset.x, -FLOOR_CLAMP_LIMIT, FLOOR_CLAMP_LIMIT),
			drop_y,
			clampf(floor_pos.z + drag_offset.z, -FLOOR_CLAMP_LIMIT, FLOOR_CLAMP_LIMIT)
		)
	else:
		dragging_component.global_position.y = drop_y
	if drag_is_from_palette:
		topology_dirty = true
	var placed_name: String = dragging_component.get_component_name()
	_reset_drag_state("Placed " + placed_name)
func _get_camera_aim_floor_position(plane_y: float) -> Vector3:
	var camera := $Camera as Camera3D
	if camera == null:
		return Vector3(0.0, plane_y, 0.0)
	var viewport_center: Vector2 = get_viewport().get_visible_rect().size * 0.5
	var ray_origin: Vector3 = camera.project_ray_origin(viewport_center)
	var ray_dir: Vector3 = camera.project_ray_normal(viewport_center)
	var floor_plane := Plane(Vector3.UP, plane_y)
	var hit: Variant = floor_plane.intersects_ray(ray_origin, ray_dir)
	if hit != null:
		var hit_pos: Vector3 = hit
		if absf(hit_pos.x) <= FLOOR_CLAMP_LIMIT and absf(hit_pos.z) <= FLOOR_CLAMP_LIMIT:
			return Vector3(hit_pos.x, plane_y, hit_pos.z)
		var horizontal_offset := Vector2(hit_pos.x - ray_origin.x, hit_pos.z - ray_origin.z)
		if horizontal_offset.length() <= 60.0:
			return Vector3(
				clampf(hit_pos.x, -FLOOR_CLAMP_LIMIT, FLOOR_CLAMP_LIMIT),
				plane_y,
				clampf(hit_pos.z, -FLOOR_CLAMP_LIMIT, FLOOR_CLAMP_LIMIT)
			)
	var forward_xz := Vector3(ray_dir.x, 0.0, ray_dir.z)
	if forward_xz.length_squared() < 1e-6:
		forward_xz = Vector3(0.0, 0.0, -1.0)
	else:
		forward_xz = forward_xz.normalized()
	var fallback_pos: Vector3 = ray_origin + forward_xz * 5.0
	return Vector3(
		clampf(fallback_pos.x, -FLOOR_CLAMP_LIMIT, FLOOR_CLAMP_LIMIT),
		plane_y,
		clampf(fallback_pos.z, -FLOOR_CLAMP_LIMIT, FLOOR_CLAMP_LIMIT)
	)
func _is_palette_toolbar_position(screen_pos: Vector2) -> bool:
	var top_bar := get_node_or_null("CanvasLayer/Control/TopBar") as Control
	var palette := get_node_or_null("CanvasLayer/Control/ComponentPalette") as Control
	return (top_bar != null and top_bar.get_global_rect().has_point(screen_pos)) or (palette != null and palette.is_visible_in_tree() and palette.get_global_rect().has_point(screen_pos))
func _cancel_active_drag() -> void:
	if dragging_component == null:
		return
	if drag_is_from_palette:
		var cancelled := dragging_component
		$Components.remove_child(cancelled)
		cancelled.queue_free()
		_reset_drag_state("Placement cancelled")
	else:
		dragging_component.global_position = drag_original_world_pos
		_reset_drag_state("Move cancelled")
func _reset_drag_state(status_message: String) -> void:
	var pointer_index: int = drag_pointer_touch_index
	dragging_component = null
	drag_is_from_palette = false
	drag_from_palette_entered_floor = false
	drag_moved = false
	drag_offset = Vector3.ZERO
	drag_pointer_touch_index = -1
	if pointer_index != -1 and last_pressed_touch_index == pointer_index:
		last_pressed_touch_index = -1
		last_pressed_touch_pos = Vector2.ZERO
	_set_status(status_message)
func _inspect_component(component: Component) -> void:
	if component == null or not is_instance_valid(component) or component.is_queued_for_deletion():
		return
	_commit_all_inspector_inputs()
	inspected_component = component
	inspector_field_bindings.clear()
	var panel := $CanvasLayer/Control/InspectorPanel as Control
	var title_label := $CanvasLayer/Control/InspectorPanel/Margin/VBox/HeaderHBox/TitleLabel as Label
	var props_vbox := $CanvasLayer/Control/InspectorPanel/Margin/VBox/Scroll/PropsVBox as VBoxContainer
	title_label.text = component.get_component_name()
	for child in props_vbox.get_children():
		props_vbox.remove_child(child)
		child.queue_free()
	var prop_list: Array[Dictionary] = component.get_property_list()
	for prop in prop_list:
		var usage: int = int(prop.get("usage", 0))
		var prop_type: int = int(prop.get("type", TYPE_NIL))
		if (usage & SCRIPT_EXPORT_FLAGS) != SCRIPT_EXPORT_FLAGS or prop_type == TYPE_NIL:
			continue
		var prop_name: String = String(prop.get("name", ""))
		if prop_name.is_empty():
			continue
		if component.get_component_name() == "Battery" and prop_name == "internal_resistance" and String(component.get("model_type")) == "Ideal":
			continue
		_add_inspector_property_row(props_vbox, component, prop_name, prop_type)
	if inspector_field_bindings.is_empty():
		var empty_label := Label.new()
		empty_label.text = "No editable properties"
		if component is AMMETER_SCRIPT:
			empty_label.text = "Connect in series.\nPositive current enters the red terminal."
		elif component is VOLTMETER_SCRIPT:
			empty_label.text = "Connect in parallel.\nVoltage is red minus black."
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		props_vbox.add_child(empty_label)
	_update_inspector_readout()
	panel.visible = true
func _add_inspector_property_row(parent_box: VBoxContainer, comp: Component, prop_name: String, prop_type: int) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_label := Label.new()
	name_label.text = prop_name.capitalize()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var current_value: Variant = comp.get(prop_name)
	if prop_type == TYPE_STRING and comp.get_component_name() == "Battery" and prop_name == "model_type":
		var selector := OptionButton.new()
		selector.custom_minimum_size = Vector2(120, 44)
		selector.add_item("Ideal")
		selector.add_item("Non-ideal")
		selector.select(1 if String(current_value) == "Non-ideal" else 0)
		selector.item_selected.connect(func(index: int) -> void:
			_on_inspector_value_changed("Non-ideal" if index == 1 else "Ideal", comp, prop_name)
			_inspect_component(comp)
		)
		row.add_child(selector)
		inspector_field_bindings.append({"prop": prop_name, "type": prop_type, "control": selector})
		parent_box.add_child(row)
		return
	if prop_type == TYPE_BOOL:
		var check_box := CheckBox.new()
		check_box.focus_mode = Control.FOCUS_NONE
		check_box.button_pressed = bool(current_value)
		check_box.toggled.connect(_on_inspector_value_changed.bind(comp, prop_name))
		row.add_child(check_box)
		inspector_field_bindings.append({"prop": prop_name, "type": prop_type, "control": check_box})
	elif prop_type == TYPE_COLOR:
		var picker := ColorPickerButton.new()
		picker.custom_minimum_size = Vector2(120, 44)
		picker.edit_alpha = false
		picker.color = current_value
		picker.color_changed.connect(_on_inspector_value_changed.bind(comp, prop_name))
		row.add_child(picker)
		inspector_field_bindings.append({"prop": prop_name, "type": prop_type, "control": picker})
	else:
		var line_edit := LineEdit.new()
		line_edit.custom_minimum_size = Vector2(120, 44)
		var initial_text := _inspector_value_text(current_value)
		line_edit.text = initial_text
		var binding: Dictionary = {
			"prop": prop_name,
			"type": prop_type,
			"control": line_edit,
			"last_committed_text": initial_text
		}
		line_edit.text_submitted.connect(_on_inspector_line_submitted.bind(comp, binding))
		line_edit.focus_exited.connect(_on_inspector_line_focus_exited.bind(comp, binding))
		row.add_child(line_edit)
		inspector_field_bindings.append(binding)
	parent_box.add_child(row)
func _inspector_value_text(value: Variant) -> String:
	if value is float and value != 0.0 and absf(value) < 1e-9:
		return _format_value(value)
	return str(value)
func _on_inspector_value_changed(value: Variant, comp: Component, prop_name: String) -> void:
	if not is_instance_valid(comp) or comp.is_queued_for_deletion():
		return
	comp.set(prop_name, value)
	var display_value: String = "#" + value.to_html(false) if value is Color else str(value)
	_set_status("Updated %s.%s = %s" % [comp.get_component_name(), prop_name.capitalize(), display_value])
func _on_inspector_line_submitted(_submitted_text: String, comp: Component, binding: Dictionary) -> void:
	_apply_inspector_property(comp, binding)
	var line_edit := binding.get("control") as LineEdit
	if line_edit != null and is_instance_valid(line_edit):
		line_edit.release_focus()
func _on_inspector_line_focus_exited(comp: Component, binding: Dictionary) -> void:
	_apply_inspector_property(comp, binding)
func _apply_inspector_property(comp: Component, binding: Dictionary) -> void:
	var line_edit := binding.get("control") as LineEdit
	if not is_instance_valid(comp) or comp.is_queued_for_deletion() or line_edit == null or not is_instance_valid(line_edit):
		return
	var prop_name: String = String(binding["prop"])
	var prop_type: int = int(binding["type"])
	var last_committed_text: String = String(binding.get("last_committed_text", ""))
	var raw_text: String = line_edit.text.strip_edges()
	if raw_text == last_committed_text:
		return
	var parsed: Variant = null
	var was_clamped: bool = false
	var min_val: float = CircuitManager.min_user_property_value
	var max_val: float = CircuitManager.max_user_property_value
	if comp is NMOS_SCRIPT:
		min_val = maxf(0.0, min_val)
	if prop_type == TYPE_FLOAT:
		if raw_text.is_valid_float():
			var raw_val: float = raw_text.to_float()
			if is_finite(raw_val):
				var clamped_val: float = clampf(raw_val, min_val, max_val)
				was_clamped = clamped_val != raw_val
				parsed = clamped_val
	elif prop_type == TYPE_INT:
		if raw_text.is_valid_int():
			var raw_int: int = raw_text.to_int()
			var min_int: int = int(clampf(ceilf(min_val), -1e9, 1e9))
			var max_int: int = int(clampf(floorf(max_val), float(min_int), 1e9))
			var clamped_int: int = clampi(raw_int, min_int, max_int)
			was_clamped = clamped_int != raw_int
			parsed = clamped_int
	elif prop_type == TYPE_STRING:
		parsed = raw_text
	if parsed == null:
		line_edit.text = last_committed_text
		return
	comp.set(prop_name, parsed)
	var formatted_text := _inspector_value_text(comp.get(prop_name))
	line_edit.text = formatted_text
	binding["last_committed_text"] = formatted_text
	if not is_running and prop_name == "initial_voltage":
		comp.reset_state()
	if was_clamped:
		_set_status("Clamped %s.%s to %s (range %s to %s)" % [comp.get_component_name(), prop_name.capitalize(), formatted_text, str(min_val), str(max_val)])
	else:
		_set_status("Updated %s.%s = %s" % [comp.get_component_name(), prop_name.capitalize(), formatted_text])
func _commit_all_inspector_inputs() -> void:
	if inspected_component == null or not is_instance_valid(inspected_component) or inspected_component.is_queued_for_deletion():
		return
	for binding in inspector_field_bindings:
		var control: Variant = binding.get("control")
		if control is LineEdit:
			_apply_inspector_property(inspected_component, binding)
func _open_settings_page() -> void:
	_commit_all_inspector_inputs()
	if selected_pin != null:
		_cancel_wiring()
	if dragging_component != null:
		_cancel_active_drag()
	$CanvasLayer/Control/SettingsMenu.open_menu()
func _on_settings_applied() -> void:
	if $Camera != null:
		$Camera.set("sensitivity", CircuitManager.camera_sensitivity)
	_set_status("Settings updated (Shunt: %s Ohm, Range: %s..%s)" % [
		str(CircuitManager.shunt_resistance),
		str(CircuitManager.min_user_property_value),
		str(CircuitManager.max_user_property_value)
	])
func _update_inspector_readout() -> void:
	var readout_label := $CanvasLayer/Control/InspectorPanel/Margin/VBox/ReadoutLabel as Label
	if inspected_component == null or not is_instance_valid(inspected_component) or inspected_component.is_queued_for_deletion():
		readout_label.text = "Voltages: --"
		return
	if not is_running or not CircuitManager.last_solve_succeeded:
		readout_label.text = "Voltages: Run simulation to evaluate"
		return
	if inspected_component is VOLTMETER_SCRIPT and not inspected_component.has_common_reference:
		readout_label.text = "No common reference"
		return
	var lines: PackedStringArray = PackedStringArray()
	if inspected_component is NMOS_SCRIPT:
		var mos := inspected_component as NMOS_SCRIPT
		var drain: Variant = CircuitManager.get_pin_voltage(mos.pins[0].id)
		var source: Variant = CircuitManager.get_pin_voltage(mos.pins[1].id)
		var gate: Variant = CircuitManager.get_pin_voltage(mos.pins[2].id)
		if drain != null and source != null and gate != null:
			var state := mos.channel(gate, drain, source)
			readout_label.text = "%s · ID %s A\nVGS %s V · VDS %s V" % [
				state.region, _format_value(state.current), _format_value(gate - source), _format_value(drain - source)]
			return
	for i in range(inspected_component.pins.size()):
		var pin: Pin = inspected_component.pins[i]
		var pin_v: Variant = CircuitManager.get_pin_voltage(pin.id)
		if pin_v != null:
			lines.append("Pin %d: %s V" % [i, _format_value(float(pin_v))])
		else:
			lines.append("Pin %d: --" % i)
	if inspected_component.pins.size() >= 2:
		var v0: Variant = CircuitManager.get_pin_voltage(inspected_component.pins[0].id)
		var v1: Variant = CircuitManager.get_pin_voltage(inspected_component.pins[1].id)
		if v0 != null and v1 != null:
			lines.append("dV (0-1): %s V" % _format_value(float(v0) - float(v1)))
	if inspected_component is LED_SCRIPT and inspected_component.is_overcurrent:
		lines.append(inspected_component.overcurrent_warning())
	var current_idx_variant: Variant = inspected_component.get("current_index")
	if current_idx_variant != null:
		var current_idx: int = int(current_idx_variant)
		if current_idx >= 0 and current_idx < CircuitManager.guess.size():
			lines.append("Branch I: %s A" % _format_value(CircuitManager.guess[current_idx]))
	readout_label.text = "\n".join(lines)
func _close_inspector() -> void:
	_commit_all_inspector_inputs()
	inspected_component = null
	inspector_field_bindings.clear()
	$CanvasLayer/Control/InspectorPanel.visible = false
func _on_delete_inspected_pressed() -> void:
	if inspected_component == null or not is_instance_valid(inspected_component):
		_close_inspector()
		return
	var target: Component = inspected_component
	var target_name: String = target.get_component_name()
	if selected_pin != null and target.pins.has(selected_pin):
		_cancel_wiring()
	if hovered_target_pin != null and target.pins.has(hovered_target_pin):
		hovered_target_pin = null
	var wires_to_remove: Array[Wire] = []
	for child in $Wires.get_children():
		var wire := child as Wire
		if wire != null and (target.pins.has(wire.pin_a) or target.pins.has(wire.pin_b)):
			wires_to_remove.append(wire)
	for wire in wires_to_remove:
		$Wires.remove_child(wire)
		wire.queue_free()
	inspected_component = null
	inspector_field_bindings.clear()
	$CanvasLayer/Control/InspectorPanel.visible = false
	$Components.remove_child(target)
	target.queue_free()
	topology_dirty = true
	_set_status("Deleted " + target_name)
func _create_preview_wire(start_pos: Vector3) -> void:
	if preview_wire != null and is_instance_valid(preview_wire):
		$Wires.remove_child(preview_wire)
		preview_wire.queue_free()
	var wire_node := Node3D.new()
	wire_node.set_script(WIRE_SCRIPT)
	preview_wire = wire_node as Wire
	$Wires.add_child(preview_wire)
	preview_wire.set_wire_color(Color(1.0, 0.85, 0.25))
	preview_wire.update_endpoints(start_pos, start_pos)
func _update_preview_wire(screen_pos: Vector2) -> void:
	if selected_pin == null or preview_wire == null or not is_instance_valid(preview_wire):
		return
	var start_pos: Vector3 = selected_pin.get_wire_anchor_position()
	var target_pin: Pin = _raycast_pin(screen_pos)
	if hovered_target_pin != null and hovered_target_pin != target_pin and hovered_target_pin != selected_pin:
		hovered_target_pin.set_highlighted(false)
		hovered_target_pin = null
	if target_pin != null and target_pin != selected_pin:
		hovered_target_pin = target_pin
		hovered_target_pin.set_highlighted(true, Color(0.3, 1.0, 0.45))
		preview_wire.set_wire_color(Color(0.3, 1.0, 0.45))
		preview_wire.update_endpoints(start_pos, target_pin.get_wire_anchor_position())
		return
	preview_wire.set_wire_color(Color(1.0, 0.85, 0.25))
	var floor_hit: Variant = _try_screen_to_floor(screen_pos, start_pos.y)
	if floor_hit != null:
		preview_wire.update_endpoints(start_pos, floor_hit)
func _cancel_wiring(status_message: String = "") -> void:
	if is_instance_valid(selected_pin):
		selected_pin.set_highlighted(false)
	if is_instance_valid(hovered_target_pin):
		hovered_target_pin.set_highlighted(false)
	selected_pin = null
	hovered_target_pin = null
	wire_drag_started = false
	wire_pointer_touch_index = -1
	if preview_wire != null and is_instance_valid(preview_wire):
		if preview_wire.get_parent() == $Wires:
			$Wires.remove_child(preview_wire)
		preview_wire.queue_free()
	preview_wire = null
	if not status_message.is_empty():
		_set_status(status_message)
func _create_wire(first_pin: Pin, second_pin: Pin) -> void:
	if first_pin == null or second_pin == null or first_pin == second_pin:
		return
	for child in $Wires.get_children():
		var existing_wire := child as Wire
		if existing_wire != null:
			var same_forward: bool = existing_wire.pin_a == first_pin and existing_wire.pin_b == second_pin
			var same_reverse: bool = existing_wire.pin_a == second_pin and existing_wire.pin_b == first_pin
			if same_forward or same_reverse:
				_set_status("Pins already connected")
				return
	var wire_node := Node3D.new()
	wire_node.set_script(WIRE_SCRIPT)
	var wire := wire_node as Wire
	$Wires.add_child(wire)
	wire.setup(first_pin, second_pin)
	CircuitManager.connect_pin(first_pin.id, second_pin.id)
	topology_dirty = true
	_set_status("Connected wire")
func _raycast_pin(screen_pos: Vector2) -> Pin:
	var collider: Object = _raycast_collision(screen_pos, PIN_COLLISION_MASK)
	if collider is Node:
		return (collider as Node).get_parent() as Pin
	return null
func _raycast_component(screen_pos: Vector2) -> Component:
	var collider: Object = _raycast_collision(screen_pos, COMPONENT_COLLISION_MASK)
	if collider is Node:
		return (collider as Node).get_parent() as Component
	return null
func _raycast_collision(screen_pos: Vector2, collision_mask: int) -> Object:
	var camera := $Camera as Camera3D
	if camera == null:
		return null
	var ray_origin: Vector3 = camera.project_ray_origin(screen_pos)
	var ray_dir: Vector3 = camera.project_ray_normal(screen_pos)
	var ray_end: Vector3 = ray_origin + ray_dir * RAY_LENGTH
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end, collision_mask)
	var result: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if result.has("collider"):
		return result["collider"]
	return null
func _try_screen_to_floor(screen_pos: Vector2, plane_y: float) -> Variant:
	var camera := $Camera as Camera3D
	if camera == null:
		return null
	var ray_origin: Vector3 = camera.project_ray_origin(screen_pos)
	var ray_dir: Vector3 = camera.project_ray_normal(screen_pos)
	var floor_plane := Plane(Vector3.UP, plane_y)
	return floor_plane.intersects_ray(ray_origin, ray_dir)
func _is_touch_on_ui(screen_pos: Vector2) -> bool:
	var camera := $Camera
	if camera != null and camera.has_method("_is_touch_on_ui"):
		return camera._is_touch_on_ui(screen_pos)
	return false
func _set_status(message: String) -> void:
	var status_label := get_node_or_null("CanvasLayer/Control/StatusLabel") as Label
	if status_label != null:
		status_label.text = message
