extends Component
## An ideal ammeter or closed switch enforces equal voltage at its terminals.
var current_index: int = -1
var _conducting := false

func is_closed() -> bool:
	return true

func prepare_constraint(closed_nodes, pin_map: Dictionary) -> void:
	# A wire or another closed path already enforces equal voltage. Choose zero
	# current in the redundant branch so its equation stays independent.
	_conducting = is_closed() and closed_nodes.union(get_pin_node(0, pin_map), get_pin_node(1, pin_map))
func assign_mna_index(start_index: int) -> int:
	current_index = start_index
	return 1
func output(guess: PackedFloat64Array, residual: PackedFloat64Array, pin_map: Dictionary) -> void:
	if current_index < 0 or current_index >= guess.size() or current_index >= residual.size():
		return
	var pos_node: int = get_pin_node(0, pin_map)
	var neg_node: int = get_pin_node(1, pin_map)
	if pos_node < 0 or neg_node < 0 or pos_node >= guess.size() or neg_node >= guess.size() or pos_node >= residual.size() or neg_node >= residual.size():
		return
	var branch_current: float = guess[current_index]
	residual[pos_node] += branch_current
	residual[neg_node] -= branch_current
	if _conducting:
		residual[current_index] += guess[pos_node] - guess[neg_node]
	else:
		residual[current_index] += branch_current
func jacobian(guess: PackedFloat64Array, jacobian_matrix: PackedFloat64Array, residual, pin_map: Dictionary) -> void:
	if current_index < 0 or current_index >= guess.size():
		return
	var pos_node: int = get_pin_node(0, pin_map)
	var neg_node: int = get_pin_node(1, pin_map)
	if pos_node < 0 or neg_node < 0 or pos_node >= guess.size() or neg_node >= guess.size():
		return
	var shared: int = guess.size()
	jacobian_matrix[pos_node * shared + current_index] += 1.0
	jacobian_matrix[neg_node * shared + current_index] -= 1.0
	if _conducting:
		jacobian_matrix[current_index * shared + pos_node] += 1.0
		jacobian_matrix[current_index * shared + neg_node] -= 1.0
	else:
		jacobian_matrix[current_index * shared + current_index] += 1.0
