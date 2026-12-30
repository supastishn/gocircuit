extends Component
@export var resistance: float = 1.0
func get_component_name() -> String:
	return "Resistor"
func apply_model() -> void:
	clear_model()
	add_cylinder(0.14, 0.68, Vector3.ZERO, Color(0.84, 0.72, 0.53), Vector3(0.0, 0.0, 90.0))
	add_cylinder(0.165, 0.14, Vector3(-0.28, 0.0, 0.0), Color(0.75, 0.62, 0.44), Vector3(0.0, 0.0, 90.0))
	add_cylinder(0.165, 0.14, Vector3(0.28, 0.0, 0.0), Color(0.75, 0.62, 0.44), Vector3(0.0, 0.0, 90.0))
	add_cylinder(0.145, 0.06, Vector3(-0.12, 0.0, 0.0), Color(0.55, 0.27, 0.07), Vector3(0.0, 0.0, 90.0))
	add_cylinder(0.145, 0.06, Vector3(0.0, 0.0, 0.0), Color(0.12, 0.12, 0.12), Vector3(0.0, 0.0, 90.0))
	add_cylinder(0.145, 0.06, Vector3(0.12, 0.0, 0.0), Color(0.8, 0.15, 0.15), Vector3(0.0, 0.0, 90.0))
	ensure_two_horizontal_pins(0.57)
	update_hit_box(Vector3(0.76, 0.36, 0.36))
func output(guess: PackedFloat64Array, residual: PackedFloat64Array, pin_map: Dictionary) -> void:
	var node1: int = get_pin_node(0, pin_map)
	var node2: int = get_pin_node(1, pin_map)
	if node1 < 0 or node2 < 0 or node1 >= guess.size() or node2 >= guess.size() or node1 >= residual.size() or node2 >= residual.size():
		return
	var safe_resistance: float = maxf(resistance, 1e-9)
	var v1: float = guess[node1]
	var v2: float = guess[node2]
	var current: float = (v1 - v2) / safe_resistance
	residual[node1] += current
	residual[node2] -= current
func jacobian(guess: PackedFloat64Array, jacobian_matrix: PackedFloat64Array, residual, pin_map: Dictionary) -> void:
	var node1: int = get_pin_node(0, pin_map)
	var node2: int = get_pin_node(1, pin_map)
	if node1 < 0 or node2 < 0 or node1 >= guess.size() or node2 >= guess.size():
		return
	var shared: int = guess.size()
	var conductance: float = 1.0 / maxf(resistance, 1e-9)
	jacobian_matrix[node1 * shared + node1] += conductance
	jacobian_matrix[node2 * shared + node2] += conductance
	jacobian_matrix[node2 * shared + node1] -= conductance
	jacobian_matrix[node1 * shared + node2] -= conductance