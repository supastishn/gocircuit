extends ColorRect
class_name SettingsMenu
const MIN_SHUNT_RESISTANCE: float = 1.0
const MAX_SHUNT_RESISTANCE: float = 1e12
const MIN_ALLOWED_USER_BOUND: float = 1e-15
const MAX_ALLOWED_USER_BOUND: float = 1e15
const MIN_PHYSICS_TICKS: int = 1
const MAX_PHYSICS_TICKS: int = 1000
const MIN_NR_ITERATIONS: int = 1
const MAX_NR_ITERATIONS: int = 1000
const MIN_NR_TOLERANCE: float = 1e-12
const MAX_NR_TOLERANCE: float = 1e-1
const MIN_PIVOT_EPSILON: float = 1e-15
const MAX_PIVOT_EPSILON: float = 1e-3
const MIN_CAMERA_SENSITIVITY: float = 0.0005
const MAX_CAMERA_SENSITIVITY: float = 0.05
const MIN_CAMERA_SPEED: float = 0.5
const MAX_CAMERA_SPEED: float = 50.0
signal settings_applied
signal menu_closed
func _ready() -> void:
	$SettingsPanel/Margin/VBox/HeaderHBox/CloseButton.pressed.connect(close_menu)
	$SettingsPanel/Margin/VBox/FooterHBox/ResetDefaultsButton.pressed.connect(_on_reset_defaults_pressed)
	$SettingsPanel/Margin/VBox/FooterHBox/ApplyButton.pressed.connect(_on_apply_pressed)
	for input_node in _get_all_line_edits():
		input_node.text_submitted.connect(_on_field_submitted.bind(input_node))
func _input(event: InputEvent) -> void:
	if not visible or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var press_pos: Variant = null
	if event is InputEventScreenTouch and event.pressed:
		press_pos = event.position
	elif event is InputEventMouseButton and event.pressed:
		press_pos = event.position
	if press_pos != null:
		var focus_owner: Control = get_viewport().gui_get_focus_owner()
		if focus_owner is LineEdit and not focus_owner.get_global_rect().has_point(press_pos):
			focus_owner.release_focus()
func open_menu() -> void:
	_populate_fields()
	($SettingsPanel/Margin/VBox/FeedbackLabel as Label).text = ""
	visible = true
func close_menu() -> void:
	visible = false
	menu_closed.emit()
func _get_all_line_edits() -> Array[LineEdit]:
	var fields := $SettingsPanel/Margin/VBox/Scroll/FieldsVBox
	return [
		fields.get_node("ShuntRow/ShuntInput") as LineEdit,
		fields.get_node("ResistorRow/ResistorInput") as LineEdit,
		fields.get_node("MinValRow/MinValInput") as LineEdit,
		fields.get_node("MaxValRow/MaxValInput") as LineEdit,
		fields.get_node("TicksRow/TicksInput") as LineEdit,
		fields.get_node("MaxIterRow/MaxIterInput") as LineEdit,
		fields.get_node("TolRow/TolInput") as LineEdit,
		fields.get_node("EpsilonRow/EpsilonInput") as LineEdit,
		fields.get_node("SensitivityRow/SensitivityInput") as LineEdit,
		fields.get_node("SpeedRow/SpeedInput") as LineEdit
	]
func _populate_fields() -> void:
	var fields := $SettingsPanel/Margin/VBox/Scroll/FieldsVBox
	fields.get_node("VoltageOverlays").button_pressed = CircuitManager.show_voltage_overlays
	(fields.get_node("ShuntRow/ShuntInput") as LineEdit).text = str(CircuitManager.shunt_resistance)
	(fields.get_node("ResistorRow/ResistorInput") as LineEdit).text = str(CircuitManager.default_resistor_resistance)
	(fields.get_node("MinValRow/MinValInput") as LineEdit).text = str(CircuitManager.min_user_property_value)
	(fields.get_node("MaxValRow/MaxValInput") as LineEdit).text = str(CircuitManager.max_user_property_value)
	(fields.get_node("TicksRow/TicksInput") as LineEdit).text = str(Engine.physics_ticks_per_second)
	(fields.get_node("MaxIterRow/MaxIterInput") as LineEdit).text = str(CircuitManager.max_iterations)
	(fields.get_node("TolRow/TolInput") as LineEdit).text = str(CircuitManager.convergence_tolerance)
	(fields.get_node("EpsilonRow/EpsilonInput") as LineEdit).text = str(MatrixOps.pivot_epsilon)
	(fields.get_node("SensitivityRow/SensitivityInput") as LineEdit).text = str(CircuitManager.camera_sensitivity)
	(fields.get_node("SpeedRow/SpeedInput") as LineEdit).text = str(CircuitManager.camera_move_speed)
func _on_field_submitted(_submitted_text: String, line_edit: LineEdit) -> void:
	_apply_inputs()
	if is_instance_valid(line_edit):
		line_edit.release_focus()
func _on_apply_pressed() -> void:
	if _apply_inputs():
		close_menu()
func _on_reset_defaults_pressed() -> void:
	CircuitManager.reset_settings_to_defaults()
	_populate_fields()
	($SettingsPanel/Margin/VBox/FeedbackLabel as Label).text = "Restored default settings"
	settings_applied.emit()
func _apply_inputs() -> bool:
	var fields := $SettingsPanel/Margin/VBox/Scroll/FieldsVBox
	var feedback_label := $SettingsPanel/Margin/VBox/FeedbackLabel as Label
	var shunt_text: String = (fields.get_node("ShuntRow/ShuntInput") as LineEdit).text.strip_edges()
	var resistor_text: String = (fields.get_node("ResistorRow/ResistorInput") as LineEdit).text.strip_edges()
	var min_val_text: String = (fields.get_node("MinValRow/MinValInput") as LineEdit).text.strip_edges()
	var max_val_text: String = (fields.get_node("MaxValRow/MaxValInput") as LineEdit).text.strip_edges()
	var ticks_text: String = (fields.get_node("TicksRow/TicksInput") as LineEdit).text.strip_edges()
	var iter_text: String = (fields.get_node("MaxIterRow/MaxIterInput") as LineEdit).text.strip_edges()
	var tol_text: String = (fields.get_node("TolRow/TolInput") as LineEdit).text.strip_edges()
	var eps_text: String = (fields.get_node("EpsilonRow/EpsilonInput") as LineEdit).text.strip_edges()
	var sens_text: String = (fields.get_node("SensitivityRow/SensitivityInput") as LineEdit).text.strip_edges()
	var speed_text: String = (fields.get_node("SpeedRow/SpeedInput") as LineEdit).text.strip_edges()
	if not shunt_text.is_valid_float() or not resistor_text.is_valid_float() or not min_val_text.is_valid_float() or not max_val_text.is_valid_float() or not ticks_text.is_valid_int() or not iter_text.is_valid_int() or not tol_text.is_valid_float() or not eps_text.is_valid_float() or not sens_text.is_valid_float() or not speed_text.is_valid_float():
		feedback_label.text = "Invalid numeric value in settings"
		return false
	var raw_shunt: float = shunt_text.to_float()
	var raw_resistor: float = resistor_text.to_float()
	var raw_min_val: float = min_val_text.to_float()
	var raw_max_val: float = max_val_text.to_float()
	var raw_tol: float = tol_text.to_float()
	var raw_eps: float = eps_text.to_float()
	var raw_sens: float = sens_text.to_float()
	var raw_speed: float = speed_text.to_float()
	if not is_finite(raw_shunt) or not is_finite(raw_resistor) or not is_finite(raw_min_val) or not is_finite(raw_max_val) or not is_finite(raw_tol) or not is_finite(raw_eps) or not is_finite(raw_sens) or not is_finite(raw_speed):
		feedback_label.text = "Settings must be finite numbers"
		return false
	var clamped_min_val: float = clampf(raw_min_val, MIN_ALLOWED_USER_BOUND, MAX_ALLOWED_USER_BOUND)
	var clamped_max_val: float = clampf(raw_max_val, MIN_ALLOWED_USER_BOUND, MAX_ALLOWED_USER_BOUND)
	if clamped_min_val >= clamped_max_val:
		feedback_label.text = "Min User Value must be less than Max User Value"
		return false
	var clamped_shunt: float = clampf(raw_shunt, MIN_SHUNT_RESISTANCE, MAX_SHUNT_RESISTANCE)
	var clamped_resistor: float = clampf(raw_resistor, clamped_min_val, clamped_max_val)
	var raw_ticks: int = ticks_text.to_int()
	var clamped_ticks: int = clampi(raw_ticks, MIN_PHYSICS_TICKS, MAX_PHYSICS_TICKS)
	var raw_iter: int = iter_text.to_int()
	var clamped_iter: int = clampi(raw_iter, MIN_NR_ITERATIONS, MAX_NR_ITERATIONS)
	var clamped_tol: float = clampf(raw_tol, MIN_NR_TOLERANCE, MAX_NR_TOLERANCE)
	var clamped_eps: float = clampf(raw_eps, MIN_PIVOT_EPSILON, MAX_PIVOT_EPSILON)
	var clamped_sens: float = clampf(raw_sens, MIN_CAMERA_SENSITIVITY, MAX_CAMERA_SENSITIVITY)
	var clamped_speed: float = clampf(raw_speed, MIN_CAMERA_SPEED, MAX_CAMERA_SPEED)
	CircuitManager.shunt_resistance = clamped_shunt
	CircuitManager.default_resistor_resistance = clamped_resistor
	CircuitManager.min_user_property_value = clamped_min_val
	CircuitManager.max_user_property_value = clamped_max_val
	Engine.physics_ticks_per_second = clamped_ticks
	CircuitManager.max_iterations = clamped_iter
	CircuitManager.convergence_tolerance = clamped_tol
	CircuitManager.pivot_epsilon = clamped_eps
	MatrixOps.pivot_epsilon = clamped_eps
	CircuitManager.camera_sensitivity = clamped_sens
	CircuitManager.camera_move_speed = clamped_speed
	CircuitManager.show_voltage_overlays = fields.get_node("VoltageOverlays").button_pressed
	CircuitManager.save_settings()
	_populate_fields()
	var any_clamped: bool = (clamped_shunt != raw_shunt) or (clamped_resistor != raw_resistor) or (clamped_min_val != raw_min_val) or (clamped_max_val != raw_max_val) or (clamped_ticks != raw_ticks) or (clamped_iter != raw_iter) or (clamped_tol != raw_tol) or (clamped_eps != raw_eps) or (clamped_sens != raw_sens) or (clamped_speed != raw_speed)
	if any_clamped:
		feedback_label.text = "Settings applied (some values clamped to valid limits)"
	else:
		feedback_label.text = "Settings applied"
	settings_applied.emit()
	return true
