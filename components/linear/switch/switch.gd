extends Component
@export var closed: bool = false:
	set(value):
		closed = value
		if is_node_ready():
			_update_switch_display()
var current_index: int = -1
var _bypassed: bool = false
func get_component_name() -> String:
	return "Switch"
func get_floor_offset() -> float:
	return 0.22
func apply_model() -> void:
	clear_model()
	add_cuboid(Vector3(0.9, 0.24, 0.5), Vector3(0.0, -0.045, 0.0), Color(0.16, 0.18, 0.22))
	add_cuboid(Vector3(0.36, 0.04, 0.3), Vector3(-0.18, 0.09, 0.0), Color(0.15, 0.85, 0.35))
	add_cuboid(Vector3(0.36, 0.04, 0.3), Vector3(0.18, 0.09, 0.0), Color(0.85, 0.15, 0.1))
	add_cuboid(Vector3(0.38, 0.17, 0.33), Vector3(-0.18, 0.2, 0.0), Color.WHITE).name = "Slider"
	ensure_two_horizontal_pins(0.66)
	update_hit_box(Vector3(0.9, 0.46, 0.5), Vector3(0.0, 0.06, 0.0))
	_update_switch_display.call_deferred()
func _update_switch_display() -> void:
	var slider := $Model.find_child("Slider", true, false) as Node3D
	if slider != null:
		slider.position.x = 0.18 if closed else -0.18
	update_label_readout()
func update_label_readout(voltage_text: String = "") -> void:
	var state: String = "ON" if closed else "OFF"
	super.update_label_readout(state if voltage_text.is_empty() else state + " · " + voltage_text)
func prepare_switch_constraint(closed_nodes, pin_map: Dictionary) -> void:
	# A wire or another closed path already enforces equal voltage. Choose zero
	# current in the redundant branch so its equation stays independent.
	_bypassed = closed and not closed_nodes.union(get_pin_node(0, pin_map), get_pin_node(1, pin_map))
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
	if closed and not _bypassed and pos_node != neg_node:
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
	if closed and not _bypassed and pos_node != neg_node:
		jacobian_matrix[current_index * shared + pos_node] += 1.0
		jacobian_matrix[current_index * shared + neg_node] -= 1.0
	else:
		jacobian_matrix[current_index * shared + current_index] += 1.0
