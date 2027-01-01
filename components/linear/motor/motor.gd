extends Component

@export_range(0.001, 1000.0, 0.001, "or_greater") var winding_resistance: float = 4.0
@export_range(0.000001, 10.0, 0.000001, "or_greater") var winding_inductance: float = 0.02
@export_range(0.000001, 100.0, 0.000001, "or_greater") var torque_constant: float = 0.02
@export_range(0.000001, 100.0, 0.000001, "or_greater") var back_emf_constant: float = 0.02
@export_range(0.000001, 1.0, 0.000001, "or_greater") var rotor_inertia: float = 0.0001
@export_range(0.0, 1.0, 0.000001, "or_greater") var viscous_friction: float = 0.00001
@export_range(0.0, 10.0, 0.0001, "or_greater") var load_torque: float = 0.0
@export var initial_speed: float = 0.0

var winding_current: float = 0.0
var angular_speed: float = 0.0
var shaft_angle: float = 0.0
var last_torque: float = 0.0

func get_component_name() -> String:
	return "Motor"

func get_floor_offset() -> float:
	return 0.25

func apply_model() -> void:
	clear_model()
	add_cuboid(Vector3(0.72, 0.5, 0.5), Vector3.ZERO, Color("#52616d"))
	ensure_two_horizontal_pins(0.62)
	update_hit_box(Vector3(0.91, 0.61, 0.85))

func get_time_step() -> float:
	return 1.0 / float(maxi(Engine.physics_ticks_per_second, 1))

func reset_state() -> void:
	winding_current = 0.0
	angular_speed = initial_speed
	shaft_angle = 0.0
	last_torque = 0.0
	_update_rotor_visual()

func output(guess: PackedFloat64Array, residual: PackedFloat64Array, pin_map: Dictionary) -> void:
	var positive := get_pin_node(0, pin_map)
	var negative := get_pin_node(1, pin_map)
	if not _valid_nodes(positive, negative, guess.size(), residual.size()):
		return
	var dt := get_time_step()
	var inductive_conductance := 1.0 / maxf(winding_resistance + winding_inductance / dt, 1e-12)
	var equivalent_current := (back_emf_constant * angular_speed - (winding_inductance / dt) * winding_current) * inductive_conductance
	var current := inductive_conductance * (guess[positive] - guess[negative]) + equivalent_current
	residual[positive] += current
	residual[negative] -= current

func jacobian(guess: PackedFloat64Array, matrix: PackedFloat64Array, _residual: PackedFloat64Array, pin_map: Dictionary) -> void:
	var positive := get_pin_node(0, pin_map)
	var negative := get_pin_node(1, pin_map)
	if positive < 0 or negative < 0 or positive >= guess.size() or negative >= guess.size():
		return
	var shared := guess.size()
	var conductance := 1.0 / maxf(winding_resistance + winding_inductance / get_time_step(), 1e-12)
	matrix[positive * shared + positive] += conductance
	matrix[negative * shared + negative] += conductance
	matrix[positive * shared + negative] -= conductance
	matrix[negative * shared + positive] -= conductance

func step_state(guess: PackedFloat64Array, pin_map: Dictionary) -> void:
	var positive := get_pin_node(0, pin_map)
	var negative := get_pin_node(1, pin_map)
	if positive < 0 or negative < 0 or positive >= guess.size() or negative >= guess.size():
		return
	var dt := get_time_step()
	var resistance := maxf(winding_resistance, 1e-12)
	var inductance := maxf(winding_inductance, 1e-12)
	var applied_voltage := guess[positive] - guess[negative]
	# Backward-Euler winding update matches the Norton companion stamped above.
	var winding_conductance := 1.0 / (resistance + inductance / dt)
	winding_current = winding_conductance * (applied_voltage - back_emf_constant * angular_speed + inductance / dt * winding_current)
	last_torque = torque_constant * winding_current
	var load_direction := signf(angular_speed)
	if is_zero_approx(load_direction):
		load_direction = signf(last_torque)
	var acceleration := (last_torque - viscous_friction * angular_speed - load_direction * load_torque) / maxf(rotor_inertia, 1e-12)
	angular_speed += acceleration * dt
	if absf(angular_speed) < 1e-8 and absf(last_torque) <= load_torque:
		angular_speed = 0.0
	shaft_angle = fposmod(shaft_angle + angular_speed * dt, TAU)
	_update_rotor_visual()

func _valid_nodes(a: int, b: int, guess_size: int, residual_size: int) -> bool:
	return a >= 0 and b >= 0 and a < guess_size and b < guess_size and a < residual_size and b < residual_size

func _update_rotor_visual() -> void:
	var rotor := get_node_or_null("Model/MotorVisual/Rotor") as Node3D
	if rotor != null:
		rotor.rotation.y = shaft_angle
