extends Component
@export var capacitance: float = 1.0
@export var initial_voltage: float = 0.0
var previous_voltage: float = 0.0
func get_component_name() -> String:
	return "Capacitor"
func get_floor_offset() -> float:
	return 0.25
func apply_model() -> void:
	clear_model()
	add_cuboid(Vector3(0.1, 0.42, 0.54), Vector3(-0.18, 0.0, 0.0), Color(0.24, 0.54, 0.9))
	add_cuboid(Vector3(0.1, 0.42, 0.54), Vector3(0.18, 0.0, 0.0), Color(0.24, 0.54, 0.9))
	add_cuboid(Vector3(0.22, 0.3, 0.42), Vector3.ZERO, Color(0.75, 0.85, 0.95))
	add_cylinder(0.05, 0.26, Vector3(-0.34, 0.0, 0.0), Color(0.72, 0.75, 0.8), Vector3(0.0, 0.0, 90.0))
	add_cylinder(0.05, 0.26, Vector3(0.34, 0.0, 0.0), Color(0.72, 0.75, 0.8), Vector3(0.0, 0.0, 90.0))
	ensure_two_horizontal_pins(0.62)
	update_hit_box(Vector3(0.84, 0.44, 0.56))
func get_time_step() -> float:
	return 1.0 / float(maxi(Engine.physics_ticks_per_second, 1))
func reset_state() -> void:
	previous_voltage = initial_voltage
func step_state(guess: PackedFloat64Array, pin_map: Dictionary) -> void:
	var pin1: int = get_pin_node(0, pin_map)
	var pin2: int = get_pin_node(1, pin_map)
	if pin1 < 0 or pin2 < 0 or pin1 >= guess.size() or pin2 >= guess.size():
		return
	previous_voltage = guess[pin1] - guess[pin2]
func output(guess: PackedFloat64Array, residual: PackedFloat64Array, pin_map: Dictionary) -> void:
	var pin1: int = get_pin_node(0, pin_map)
	var pin2: int = get_pin_node(1, pin_map)
	if pin1 < 0 or pin2 < 0 or pin1 >= guess.size() or pin2 >= guess.size() or pin1 >= residual.size() or pin2 >= residual.size():
		return
	var dt: float = get_time_step()
	var current_voltage: float = guess[pin1] - guess[pin2]
	var delta_voltage: float = current_voltage - previous_voltage
	var branch_current: float = capacitance * delta_voltage / dt
	residual[pin1] += branch_current
	residual[pin2] -= branch_current
func jacobian(guess: PackedFloat64Array, jacobian_matrix: PackedFloat64Array, residual, pin_map: Dictionary) -> void:
	var pin1: int = get_pin_node(0, pin_map)
	var pin2: int = get_pin_node(1, pin_map)
	if pin1 < 0 or pin2 < 0 or pin1 >= guess.size() or pin2 >= guess.size():
		return
	var shared: int = guess.size()
	var equiv_conductance: float = capacitance / get_time_step()
	jacobian_matrix[pin1 * shared + pin1] += equiv_conductance
	jacobian_matrix[pin2 * shared + pin2] += equiv_conductance
	jacobian_matrix[pin2 * shared + pin1] -= equiv_conductance
	jacobian_matrix[pin1 * shared + pin2] -= equiv_conductance