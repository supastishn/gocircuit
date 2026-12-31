extends Component

@export var inductance: float = 1.0
@export var initial_current: float = 0.0
var previous_current: float = 0.0

func get_component_name() -> String:
	return "Inductor"

func get_floor_offset() -> float:
	return 0.25

func apply_model() -> void:
	clear_model()
	for index in range(5):
		add_cylinder(0.13, 0.11, Vector3((float(index) - 2.0) * 0.16, 0.0, 0.0), Color("#b86b35"), Vector3(0.0, 0.0, 90.0))
	add_cuboid(Vector3(0.95, 0.18, 0.32), Vector3.ZERO, Color("#d69a55"))
	ensure_two_horizontal_pins(0.62)
	update_hit_box(Vector3(0.9, 0.38, 0.5))

func get_time_step() -> float:
	return 1.0 / float(maxi(Engine.physics_ticks_per_second, 1))

func reset_state() -> void:
	previous_current = initial_current

func step_state(guess: PackedFloat64Array, pin_map: Dictionary) -> void:
	var pin1 := get_pin_node(0, pin_map)
	var pin2 := get_pin_node(1, pin_map)
	if pin1 < 0 or pin2 < 0 or pin1 >= guess.size() or pin2 >= guess.size():
		return
	var conductance := get_time_step() / maxf(inductance, 1e-12)
	previous_current += conductance * (guess[pin1] - guess[pin2])

func output(guess: PackedFloat64Array, residual: PackedFloat64Array, pin_map: Dictionary) -> void:
	var pin1 := get_pin_node(0, pin_map)
	var pin2 := get_pin_node(1, pin_map)
	if pin1 < 0 or pin2 < 0 or pin1 >= guess.size() or pin2 >= guess.size() or pin1 >= residual.size() or pin2 >= residual.size():
		return
	var conductance := get_time_step() / maxf(inductance, 1e-12)
	var branch_current := previous_current + conductance * (guess[pin1] - guess[pin2])
	residual[pin1] += branch_current
	residual[pin2] -= branch_current

func jacobian(_guess: PackedFloat64Array, jacobian_matrix: PackedFloat64Array, _residual, pin_map: Dictionary) -> void:
	var pin1 := get_pin_node(0, pin_map)
	var pin2 := get_pin_node(1, pin_map)
	if pin1 < 0 or pin2 < 0:
		return
	var shared := int(sqrt(jacobian_matrix.size()))
	var conductance := get_time_step() / maxf(inductance, 1e-12)
	jacobian_matrix[pin1 * shared + pin1] += conductance
	jacobian_matrix[pin2 * shared + pin2] += conductance
	jacobian_matrix[pin1 * shared + pin2] -= conductance
	jacobian_matrix[pin2 * shared + pin1] -= conductance
