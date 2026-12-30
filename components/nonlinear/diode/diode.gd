extends Component
@export var reverse_saturation: float = 1e-14
@export var ideality_factor: float = 1.0
@export var thermal_voltage: float = 0.026
const MAX_EXPONENT: float = 50.0
const MIN_EXPONENT: float = -50.0
func get_component_name() -> String:
	return "Diode"
func apply_model() -> void:
	clear_model()
	add_cylinder(0.16, 0.68, Vector3.ZERO, Color(0.13, 0.14, 0.16), Vector3(0.0, 0.0, 90.0))
	add_cylinder(0.168, 0.12, Vector3(0.2, 0.0, 0.0), Color(0.88, 0.9, 0.94), Vector3(0.0, 0.0, 90.0))
	ensure_two_horizontal_pins(0.56)
	update_hit_box(Vector3(0.74, 0.36, 0.36))
func output(guess: PackedFloat64Array, residual: PackedFloat64Array, pin_map: Dictionary) -> void:
	var anode: int = get_pin_node(0, pin_map)
	var cathode: int = get_pin_node(1, pin_map)
	if anode < 0 or cathode < 0 or anode >= guess.size() or cathode >= guess.size() or anode >= residual.size() or cathode >= residual.size():
		return
	var diode_current := current_at_voltage(guess[anode] - guess[cathode])
	residual[anode] += diode_current
	residual[cathode] -= diode_current
func current_at_voltage(d_voltage: float) -> float:
	var vt_eff: float = maxf(ideality_factor * thermal_voltage, 1e-6)
	var raw_exponent: float = d_voltage / vt_eff
	if raw_exponent > MAX_EXPONENT:
		var max_exp_val: float = exp(MAX_EXPONENT)
		var max_grad: float = (reverse_saturation / vt_eff) * max_exp_val
		return reverse_saturation * (max_exp_val - 1.0) + max_grad * (d_voltage - MAX_EXPONENT * vt_eff)
	return reverse_saturation * (exp(maxf(raw_exponent, MIN_EXPONENT)) - 1.0)
func jacobian(guess: PackedFloat64Array, jacobian_matrix: PackedFloat64Array, residual, pin_map: Dictionary) -> void:
	var anode: int = get_pin_node(0, pin_map)
	var cathode: int = get_pin_node(1, pin_map)
	if anode < 0 or cathode < 0 or anode >= guess.size() or cathode >= guess.size():
		return
	var d_voltage: float = guess[anode] - guess[cathode]
	var vt_eff: float = maxf(ideality_factor * thermal_voltage, 1e-6)
	var exponent: float = clampf(d_voltage / vt_eff, MIN_EXPONENT, MAX_EXPONENT)
	var grad: float = (reverse_saturation / vt_eff) * exp(exponent)
	var shared: int = guess.size()
	jacobian_matrix[anode * shared + anode] += grad
	jacobian_matrix[cathode * shared + cathode] += grad
	jacobian_matrix[anode * shared + cathode] -= grad
	jacobian_matrix[cathode * shared + anode] -= grad
