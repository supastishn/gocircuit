extends Component
@export var voltage: float = 5.0
var current_index: int = -1
func assign_mna_index(start_index: int) -> int:
	current_index = start_index
	return 1
func output(guess: PackedFloat64Array, residual: PackedFloat64Array, pin_map: Dictionary) -> void:
	if current_index < 0 or current_index >= guess.size():
		return
	var pos_node: int = get_pin_node(0, pin_map)
	var neg_node: int = get_pin_node(1, pin_map)
	if pos_node < 0 or neg_node < 0 or pos_node >= guess.size() or neg_node >= guess.size():
		return
	var branch_current: float = guess[current_index]
	residual[pos_node] += branch_current
	residual[neg_node] -= branch_current
	residual[current_index] += guess[pos_node] - guess[neg_node] - voltage
func jacobian(guess: PackedFloat64Array, jacobian: PackedFloat64Array, residual, pin_map: Dictionary) -> void:
	if current_index < 0 or current_index >= guess.size():
		return
	var pos_node: int = get_pin_node(0, pin_map)
	var neg_node: int = get_pin_node(1, pin_map)
	if pos_node < 0 or neg_node < 0:
		return
	var shared: int = guess.size()
	jacobian[pos_node * shared + current_index] += 1.0
	jacobian[neg_node * shared + current_index] -= 1.0
	jacobian[current_index * shared + pos_node] += 1.0
	jacobian[current_index * shared + neg_node] -= 1.0