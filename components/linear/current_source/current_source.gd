extends Component
@export var current: float = 1.0
func get_component_name() -> String:
	return "Current Source"
func get_floor_offset() -> float:
	return 0.24
func apply_model() -> void:
	clear_model()
	add_cylinder(0.32, 0.34, Vector3.ZERO, Color(0.16, 0.65, 0.68))
	add_cuboid(Vector3(0.36, 0.06, 0.08), Vector3(-0.04, 0.19, 0.0), Color(0.95, 0.95, 0.95))
	add_cuboid(Vector3(0.16, 0.06, 0.16), Vector3(0.12, 0.19, 0.0), Color(0.95, 0.95, 0.95), Vector3(0.0, 45.0, 0.0))
	ensure_two_horizontal_pins(0.54)
	update_hit_box(Vector3(0.7, 0.42, 0.68))
func output(guess: PackedFloat64Array, residual: PackedFloat64Array, pin_map: Dictionary) -> void:
	var pos_node: int = get_pin_node(0, pin_map)
	var neg_node: int = get_pin_node(1, pin_map)
	if pos_node < 0 or neg_node < 0 or pos_node >= residual.size() or neg_node >= residual.size():
		return
	residual[pos_node] += current
	residual[neg_node] -= current
func jacobian(guess: PackedFloat64Array, jacobian_matrix: PackedFloat64Array, residual, pin_map: Dictionary) -> void:
	pass