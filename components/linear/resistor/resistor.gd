extends Component
@export var resistance: float = 1.0
func output(guess: PackedFloat64Array, residual: PackedFloat64Array, pin_map: Dictionary) -> void:
	var node1: int = get_pin_node(0, pin_map)
	var node2: int = get_pin_node(1, pin_map)
	if node1 < 0 or node2 < 0 or node1 >= guess.size() or node2 >= guess.size():
		return
	var v1: float = guess[node1]
	var v2: float = guess[node2]
	var current: float = (v1 - v2) / resistance
	residual[node1] += current
	residual[node2] -= current
func jacobian(guess: PackedFloat64Array, jacobian: PackedFloat64Array, residual, pin_map: Dictionary) -> void:
	var node1: int = get_pin_node(0, pin_map)
	var node2: int = get_pin_node(1, pin_map)
	if node1 < 0 or node2 < 0:
		return
	var shared: int = guess.size()
	var conductance: float = 1.0 / resistance
	jacobian[node1 * shared + node1] += conductance
	jacobian[node2 * shared + node2] += conductance
	jacobian[node2 * shared + node1] -= conductance
	jacobian[node1 * shared + node2] -= conductance