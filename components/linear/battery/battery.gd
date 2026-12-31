extends Component
@export var voltage: float = 5.0
@export_enum("Ideal", "Non-ideal") var model_type: String = "Ideal"
@export_range(0.0, 1.0e9, 0.01, "or_greater") var internal_resistance: float = 0.1
var current_index: int = -1
func get_component_name() -> String:
	return "Battery"
func get_floor_offset() -> float:
	return 0.25
func apply_model() -> void:
	clear_model()
	add_cuboid(Vector3(0.64, 0.38, 0.48), Vector3(0.1, 0.0, 0.0), Color(0.16, 0.18, 0.22))
	add_cuboid(Vector3(0.22, 0.38, 0.48), Vector3(-0.33, 0.0, 0.0), Color(0.85, 0.42, 0.14))
	add_cylinder(0.08, 0.1, Vector3(-0.46, 0.0, 0.0), Color(0.9, 0.72, 0.25), Vector3(0.0, 0.0, 90.0))
	ensure_pins([
		{"pos": Vector3(-0.66, 0.0, 0.0), "rot": Vector3(0.0, 0.0, 90.0), "color": Color(0.95, 0.35, 0.25)},
		{"pos": Vector3(0.64, 0.0, 0.0), "rot": Vector3(0.0, 0.0, -90.0), "color": Color(0.65, 0.68, 0.75)}
	])
	update_hit_box(Vector3(0.86, 0.42, 0.52))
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
	var series_resistance: float = internal_resistance if model_type == "Non-ideal" else 0.0
	residual[current_index] += guess[pos_node] - guess[neg_node] - voltage - series_resistance * branch_current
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
	jacobian_matrix[current_index * shared + pos_node] += 1.0
	jacobian_matrix[current_index * shared + neg_node] -= 1.0
	if model_type == "Non-ideal":
		jacobian_matrix[current_index * shared + current_index] -= internal_resistance
