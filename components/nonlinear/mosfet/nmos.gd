extends Component

# Level 1 channel. Pins 0 and 1 retain the simulator's voltage readout order.
const DRAIN := 0
const SOURCE := 1
const GATE := 2
@export var threshold_magnitude: float = 2.0
@export var beta: float = 0.1
@export var channel_length_modulation: float = 0.0

func polarity() -> float:
	return 1.0

func get_component_name() -> String:
	return "NMOS"

func apply_model() -> void:
	clear_model()
	var pins_config := []
	for x in [0.0, 0.6, -0.6]:
		pins_config.append({"pos": Vector3(x, 0, 0.51), "rot": Vector3(90, 0, 0)})
	ensure_pins(pins_config)
	update_hit_box(Vector3(1.47, 0.32, 0.61))

# Work in forward NMOS coordinates. Swap the channel ends under reverse bias.
# Return signed drain current and its derivatives with respect to G, D and S.
func channel(vg: float, vd: float, vs: float) -> Dictionary:
	var p := polarity()
	var reverse := p * (vd - vs) < 0.0
	var v := absf(vd - vs)
	var u := p * (vg - (vd if reverse else vs)) - maxf(threshold_magnitude, 0.0)
	if u <= 0.0:
		return {"region": "Off", "current": 0.0, "gate": 0.0, "drain": 0.0, "source": 0.0}
	var k := maxf(beta, 0.0)
	var modulation := maxf(channel_length_modulation, 0.0)
	var factor := 1.0 + modulation * v
	# Clipping at pinch-off gives the square law with continuous slopes.
	var span := minf(v, u)
	var base := k * span * (u - 0.5 * span)
	var gm := k * span * factor
	var gd := k * (u - span) * factor + base * modulation
	return {
		"region": "Triode" if v < u else "Saturation",
		"current": p * (-1.0 if reverse else 1.0) * base * factor,
		"gate": -gm if reverse else gm,
		"drain": gm + gd if reverse else gd,
		"source": -gd if reverse else -gm - gd,
	}

func output(guess: PackedFloat64Array, residual: PackedFloat64Array, pin_map: Dictionary) -> void:
	var d := get_pin_node(DRAIN, pin_map)
	var s := get_pin_node(SOURCE, pin_map)
	var g := get_pin_node(GATE, pin_map)
	if mini(d, mini(s, g)) < 0 or maxi(d, maxi(s, g)) >= guess.size() or maxi(d, s) >= residual.size():
		return
	var current: float = channel(guess[g], guess[d], guess[s]).current
	residual[d] += current
	residual[s] -= current

func jacobian(guess: PackedFloat64Array, matrix: PackedFloat64Array, _residual, pin_map: Dictionary) -> void:
	var d := get_pin_node(DRAIN, pin_map)
	var s := get_pin_node(SOURCE, pin_map)
	var g := get_pin_node(GATE, pin_map)
	var n := guess.size()
	if mini(d, mini(s, g)) < 0 or maxi(d, maxi(s, g)) >= n:
		return
	var result := channel(guess[g], guess[d], guess[s])
	matrix[d*n + d] += result.drain
	matrix[d*n + s] += result.source
	matrix[d*n + g] += result.gate
	matrix[s*n + d] -= result.drain
	matrix[s*n + s] -= result.source
	matrix[s*n + g] -= result.gate
