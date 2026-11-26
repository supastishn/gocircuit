extends Component
@export var reverse_saturation: float = 1e-14
@export var ideality_factor: float = 1.0
@export var thermal_voltage: float = 0.026
func output(guess: PackedFloat64Array, residual: PackedFloat64Array, pin_map: Dictionary) -> void:
	var anode: int = get_pin_node(0, pin_map)
	var cathode: int = get_pin_node(1, pin_map)
	if anode < 0 or cathode < 0 or anode >= guess.size() or cathode >= guess.size():
		return
	var v_anode: float = guess[anode]
	var v_cathode: float = guess[cathode]
	var d_voltage: float = v_anode - v_cathode
	var exponent: float = clampf(d_voltage / (ideality_factor * thermal_voltage), -50.0, 50.0)
	var diode_current: float = reverse_saturation * (exp(exponent) - 1.0)
	residual[anode] += diode_current
	residual[cathode] -= diode_current
func jacobian(guess: PackedFloat64Array, jacobian: PackedFloat64Array, residual, pin_map: Dictionary) -> void:
	var anode: int = get_pin_node(0, pin_map)
	var cathode: int = get_pin_node(1, pin_map)
	if anode < 0 or cathode < 0 or anode >= guess.size() or cathode >= guess.size():
		return
	var v_anode: float = guess[anode]
	var v_cathode: float = guess[cathode]
	var d_voltage: float = v_anode - v_cathode
	var exponent: float = clampf(d_voltage / (ideality_factor * thermal_voltage), -50.0, 50.0)
	var grad: float = (reverse_saturation / (ideality_factor * thermal_voltage)) * exp(exponent)
	var shared: int = guess.size()
	jacobian[anode * shared + anode] += grad
	jacobian[cathode * shared + cathode] += grad
	jacobian[anode * shared + cathode] -= grad
	jacobian[cathode * shared + anode] -= grad