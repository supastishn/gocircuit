extends Node
const BATTERY_SCRIPT := preload("res://components/linear/battery/battery.gd")
const SWITCH_SCRIPT := preload("res://components/linear/switch/switch.gd")
const IDEAL_LINK_SCRIPT := preload("res://components/linear/ideal_link.gd")
const VOLTMETER_SCRIPT := preload("res://components/linear/voltmeter/voltmeter.gd")
class DSU extends RefCounted:
	var parents: Dictionary = {}
	var rank: Dictionary = {}
	func find(x: Variant) -> Variant:
		if not parents.has(x):
			parents[x] = x
			rank[x] = 0
			return x
		if parents[x] != x:
			parents[x] = find(parents[x])
		return parents[x]
	func union(x: Variant, y: Variant) -> bool:
		var root_x: Variant = find(x)
		var root_y: Variant = find(y)
		if root_x == root_y:
			return false
		if rank[root_x] < rank[root_y]:
			var temp = root_y
			root_y = root_x
			root_x = temp
		parents[root_y] = root_x
		if rank[root_x] == rank[root_y]:
			rank[root_x] += 1
		return true
const SETTINGS_FILE_PATH: String = "user://settings.cfg"
const DEFAULT_SHUNT_RESISTANCE: float = 1e10
const DEFAULT_RESISTOR_RESISTANCE: float = 1.0
const DEFAULT_MIN_USER_PROPERTY_VALUE: float = 1e-9
const DEFAULT_MAX_USER_PROPERTY_VALUE: float = 1e9
const DEFAULT_PHYSICS_TICKS: int = 60
const DEFAULT_MAX_ITERATIONS: int = 100
const DEFAULT_CONVERGENCE_TOLERANCE: float = 1e-7
const DEFAULT_PIVOT_EPSILON: float = 1e-13
const DEFAULT_CAMERA_SENSITIVITY: float = 0.005
const DEFAULT_CAMERA_MOVE_SPEED: float = 5.0
var shunt_resistance: float = DEFAULT_SHUNT_RESISTANCE
var default_resistor_resistance: float = DEFAULT_RESISTOR_RESISTANCE
var min_user_property_value: float = DEFAULT_MIN_USER_PROPERTY_VALUE
var max_user_property_value: float = DEFAULT_MAX_USER_PROPERTY_VALUE
var max_iterations: int = DEFAULT_MAX_ITERATIONS
var convergence_tolerance: float = DEFAULT_CONVERGENCE_TOLERANCE
var pivot_epsilon: float = DEFAULT_PIVOT_EPSILON
var camera_sensitivity: float = DEFAULT_CAMERA_SENSITIVITY
var camera_move_speed: float = DEFAULT_CAMERA_MOVE_SPEED
var show_voltage_overlays := true
func _ready() -> void:
	load_settings()
func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("simulation", "shunt_resistance", shunt_resistance)
	config.set_value("simulation", "default_resistor_resistance", default_resistor_resistance)
	config.set_value("simulation", "min_user_property_value", min_user_property_value)
	config.set_value("simulation", "max_user_property_value", max_user_property_value)
	config.set_value("simulation", "physics_ticks_per_second", Engine.physics_ticks_per_second)
	config.set_value("simulation", "max_iterations", max_iterations)
	config.set_value("simulation", "convergence_tolerance", convergence_tolerance)
	config.set_value("simulation", "pivot_epsilon", pivot_epsilon)
	config.set_value("camera", "sensitivity", camera_sensitivity)
	config.set_value("camera", "move_speed", camera_move_speed)
	config.set_value("display", "show_voltage_overlays", show_voltage_overlays)
	config.save(SETTINGS_FILE_PATH)
func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_FILE_PATH) != OK:
		return
	min_user_property_value = clampf(float(config.get_value("simulation", "min_user_property_value", DEFAULT_MIN_USER_PROPERTY_VALUE)), 1e-15, 1e6)
	max_user_property_value = clampf(float(config.get_value("simulation", "max_user_property_value", DEFAULT_MAX_USER_PROPERTY_VALUE)), 1e-6, 1e15)
	if min_user_property_value >= max_user_property_value:
		min_user_property_value = DEFAULT_MIN_USER_PROPERTY_VALUE
		max_user_property_value = DEFAULT_MAX_USER_PROPERTY_VALUE
	shunt_resistance = clampf(float(config.get_value("simulation", "shunt_resistance", DEFAULT_SHUNT_RESISTANCE)), 1.0, 1e12)
	default_resistor_resistance = clampf(float(config.get_value("simulation", "default_resistor_resistance", DEFAULT_RESISTOR_RESISTANCE)), min_user_property_value, max_user_property_value)
	Engine.physics_ticks_per_second = clampi(int(config.get_value("simulation", "physics_ticks_per_second", DEFAULT_PHYSICS_TICKS)), 1, 1000)
	max_iterations = clampi(int(config.get_value("simulation", "max_iterations", DEFAULT_MAX_ITERATIONS)), 1, 1000)
	convergence_tolerance = clampf(float(config.get_value("simulation", "convergence_tolerance", DEFAULT_CONVERGENCE_TOLERANCE)), 1e-12, 1e-1)
	pivot_epsilon = clampf(float(config.get_value("simulation", "pivot_epsilon", DEFAULT_PIVOT_EPSILON)), 1e-15, 1e-3)
	camera_sensitivity = clampf(float(config.get_value("camera", "sensitivity", DEFAULT_CAMERA_SENSITIVITY)), 0.0005, 0.05)
	camera_move_speed = clampf(float(config.get_value("camera", "move_speed", DEFAULT_CAMERA_MOVE_SPEED)), 0.5, 50.0)
	show_voltage_overlays = config.get_value("display", "show_voltage_overlays", true)
	if is_instance_valid(MatrixOps):
		MatrixOps.pivot_epsilon = pivot_epsilon
func reset_settings_to_defaults() -> void:
	shunt_resistance = DEFAULT_SHUNT_RESISTANCE
	default_resistor_resistance = DEFAULT_RESISTOR_RESISTANCE
	min_user_property_value = DEFAULT_MIN_USER_PROPERTY_VALUE
	max_user_property_value = DEFAULT_MAX_USER_PROPERTY_VALUE
	Engine.physics_ticks_per_second = DEFAULT_PHYSICS_TICKS
	max_iterations = DEFAULT_MAX_ITERATIONS
	convergence_tolerance = DEFAULT_CONVERGENCE_TOLERANCE
	pivot_epsilon = DEFAULT_PIVOT_EPSILON
	camera_sensitivity = DEFAULT_CAMERA_SENSITIVITY
	camera_move_speed = DEFAULT_CAMERA_MOVE_SPEED
	show_voltage_overlays = true
	if is_instance_valid(MatrixOps):
		MatrixOps.pivot_epsilon = pivot_epsilon
	save_settings()
var connections: Array = []
var global_dsu := DSU.new()
var jacobian: PackedFloat64Array = PackedFloat64Array()
var guess: PackedFloat64Array = PackedFloat64Array()
var residual: PackedFloat64Array = PackedFloat64Array()
var cache: Dictionary = {}
var pins: Dictionary = {}
var _ground_nodes: Array[int] = []
var _battery_negatives: Array[int] = []
var _switch_states: Dictionary = {}
var node_count: int = 0
var next_pin_id: int = 0
var last_solve_succeeded: bool = false
var last_solve_error: String = ""
func allocate_pin_id() -> int:
	var allocated_id: int = next_pin_id
	next_pin_id += 1
	return allocated_id
func reset() -> void:
	jacobian.clear()
	guess.clear()
	residual.clear()
	pins.clear()
	_ground_nodes.clear()
	_battery_negatives.clear()
	_switch_states.clear()
	connections.clear()
	cache.clear()
	global_dsu = DSU.new()
	node_count = 0
	next_pin_id = 0
	last_solve_succeeded = false
	last_solve_error = ""
func connect_pin(pin1: int, pin2: int) -> void:
	if pin1 < 0 or pin2 < 0 or pin1 == pin2:
		return
	var max_index: int = maxi(pin1, pin2)
	while connections.size() <= max_index:
		connections.append([])
	if not connections[pin1].has(pin2):
		connections[pin1].append(pin2)
	if not connections[pin2].has(pin1):
		connections[pin2].append(pin1)
func disconnect_pin(pin1: int, pin2: int) -> void:
	if pin1 < 0 or pin2 < 0:
		return
	if pin1 < connections.size() and connections[pin1].has(pin2):
		connections[pin1].erase(pin2)
	if pin2 < connections.size() and connections[pin2].has(pin1):
		connections[pin2].erase(pin1)
func clear_pin_connections(pin_id: int) -> void:
	if pin_id < 0 or pin_id >= connections.size():
		return
	var neighbors: Array = connections[pin_id].duplicate()
	for neighbor_id in neighbors:
		disconnect_pin(pin_id, neighbor_id)
func has_connection(pin1: int, pin2: int) -> bool:
	if pin1 < 0 or pin2 < 0 or pin1 >= connections.size():
		return false
	return connections[pin1].has(pin2)
func prepare_nodes() -> void:
	global_dsu = DSU.new()
	for pin_a in range(connections.size()):
		var neighbor_list: Array = connections[pin_a]
		for pin_b in neighbor_list:
			global_dsu.union(pin_a, pin_b)
func find_pin_roots() -> void:
	pins.clear()
	var root_to_index: Dictionary = {}
	var next_node_index: int = 0
	var pins_arr := get_tree().get_nodes_in_group("Pin")
	for pin_node in pins_arr:
		var pin := pin_node as Pin
		if pin == null or pin.is_queued_for_deletion():
			continue
		var root: Variant = global_dsu.find(pin.id)
		if not root_to_index.has(root):
			root_to_index[root] = next_node_index
			next_node_index += 1
		pins[pin.id] = root_to_index[root]
func prepare_jacobian(clear_cache: bool = true) -> void:
	if clear_cache:
		cache.clear()
	find_pin_roots()
	node_count = 0
	for pin_id in pins:
		node_count = maxi(node_count, pins[pin_id] + 1)
	var total_unknowns: int = node_count
	var components := get_tree().get_nodes_in_group("Node")
	_battery_negatives.clear()
	for component in components:
		if component == null or component.is_queued_for_deletion():
			continue
		if component is BATTERY_SCRIPT:
			_battery_negatives.append(component.get_pin_node(1, pins))
		if component.has_method("assign_mna_index"):
			total_unknowns += component.assign_mna_index(total_unknowns)
	# Pick a random battery priority once, so voltages stay stable between ticks.
	_battery_negatives.shuffle()
	_select_grounds(components)
	jacobian.resize(total_unknowns * total_unknowns)
	jacobian.fill(0.0)
	guess.resize(total_unknowns)
	guess.fill(0.0)
	residual.resize(total_unknowns)
	residual.fill(0.0)
func _select_grounds(components: Array[Node]) -> void:
	# Group wire nodes into circuits without merging their voltage unknowns.
	var circuits := DSU.new()
	var voltmeters: Array[Node] = []
	_switch_states.clear()
	for component in components:
		if component.is_queued_for_deletion() or component.pins.size() < 2:
			continue
		if component is VOLTMETER_SCRIPT:
			voltmeters.append(component)
			continue
		if component is SWITCH_SCRIPT:
			_switch_states[component] = component.closed
			if not component.closed:
				continue
		circuits.union(component.get_pin_node(0, pins), component.get_pin_node(1, pins))
	# Probes on separate circuits have no meaningful voltage difference.
	for meter in voltmeters:
		meter.has_common_reference = circuits.find(meter.get_pin_node(0, pins)) == circuits.find(meter.get_pin_node(1, pins))
	var references := {}
	for node in range(node_count):
		references[circuits.find(node)] = node
	# Override the fallback node wherever the circuit contains a battery.
	for negative in _battery_negatives:
		references[circuits.find(negative)] = negative
	_ground_nodes.assign(references.values())
func get_shunt_conductance() -> float:
	return 1.0 / maxf(shunt_resistance, 1e-12)
func process_all_fx(curr_guess: PackedFloat64Array) -> void:
	residual.resize(curr_guess.size())
	residual.fill(0.0)
	var components := get_tree().get_nodes_in_group("Node")
	for component in components:
		if component == null or component.is_queued_for_deletion():
			continue
		component.output(curr_guess, residual, pins)
	var shunt_conductance: float = get_shunt_conductance()
	for node_idx in range(mini(node_count, curr_guess.size())):
		residual[node_idx] += shunt_conductance * curr_guess[node_idx]
	# Replace one redundant current balance per circuit with V_ground = 0.
	for ground in _ground_nodes:
		residual[ground] = curr_guess[ground]
func process_all_jacobians(curr_guess: PackedFloat64Array) -> void:
	jacobian.fill(0.0)
	var components := get_tree().get_nodes_in_group("Node")
	for component in components:
		if component == null or component.is_queued_for_deletion():
			continue
		component.jacobian(curr_guess, jacobian, residual, pins)
	var shared: int = curr_guess.size()
	var shunt_conductance: float = get_shunt_conductance()
	for node_idx in range(mini(node_count, shared)):
		jacobian[node_idx * shared + node_idx] += shunt_conductance
	for ground in _ground_nodes:
		var row := ground * shared
		for column in range(shared):
			jacobian[row + column] = 0.0
		jacobian[row + ground] = 1.0
func get_pin_voltage(pin_id: int) -> Variant:
	if not pins.has(pin_id):
		return null
	var node_idx: int = pins[pin_id]
	if node_idx < 0 or node_idx >= guess.size():
		return null
	return guess[node_idx]
func perform_newton_raphson(iteration_limit: int = -1, tolerance: float = -1.0) -> PackedFloat64Array:
	last_solve_succeeded = false
	last_solve_error = ""
	var effective_iterations: int = iteration_limit if iteration_limit > 0 else max_iterations
	var effective_tolerance: float = tolerance if tolerance > 0.0 else convergence_tolerance
	var n: int = guess.size()
	if n == 0:
		last_solve_succeeded = true
		return guess
	# Switches can change between solves without changing the node map or matrix size.
	var closed_nodes := DSU.new()
	var components := get_tree().get_nodes_in_group("Node")
	var switches_changed := false
	for component in components:
		if not component.is_queued_for_deletion() and component is IDEAL_LINK_SCRIPT:
			component.prepare_constraint(closed_nodes, pins)
			if component is SWITCH_SCRIPT and _switch_states.get(component) != component.closed:
				switches_changed = true
	if switches_changed:
		_select_grounds(components)
	var curr_guess: PackedFloat64Array = guess.duplicate()
	var rhs: PackedFloat64Array = PackedFloat64Array()
	rhs.resize(n)
	var delta: PackedFloat64Array = PackedFloat64Array()
	delta.resize(n)
	for iteration in range(effective_iterations):
		process_all_fx(curr_guess)
		var max_residual: float = 0.0
		for i in range(n):
			var abs_res: float = absf(residual[i])
			if not is_finite(abs_res):
				last_solve_error = "Non-finite residual encountered during simulation"
				return PackedFloat64Array()
			if abs_res > max_residual:
				max_residual = abs_res
		if max_residual < effective_tolerance:
			guess = curr_guess
			last_solve_succeeded = true
			return guess
		process_all_jacobians(curr_guess)
		for i in range(n):
			rhs[i] = -residual[i]
		var jacobian_copy: PackedFloat64Array = jacobian.duplicate()
		var solved: bool = MatrixOps.dense_GE(jacobian_copy, rhs, delta)
		if not solved:
			last_solve_error = "Singular circuit matrix: dense_GE failed"
			return PackedFloat64Array()
		var max_step: float = 0.0
		var max_guess_abs: float = 1.0
		for i in range(n):
			var step_abs: float = absf(delta[i])
			if not is_finite(step_abs):
				last_solve_error = "Non-finite solution step encountered"
				return PackedFloat64Array()
			if step_abs > max_step:
				max_step = step_abs
			curr_guess[i] += delta[i]
			max_guess_abs = maxf(max_guess_abs, absf(curr_guess[i]))
		if max_step <= effective_tolerance * max_guess_abs and max_residual <= maxf(effective_tolerance * 100.0, 1e-8 * max_guess_abs):
			guess = curr_guess
			last_solve_succeeded = true
			return guess
	process_all_fx(curr_guess)
	var final_residual: float = 0.0
	for i in range(n):
		var abs_res: float = absf(residual[i])
		if not is_finite(abs_res):
			last_solve_error = "Non-finite residual after Newton-Raphson iterations"
			return PackedFloat64Array()
		if abs_res > final_residual:
			final_residual = abs_res
	if final_residual < effective_tolerance * 1000.0:
		guess = curr_guess
		last_solve_succeeded = true
		return guess
	last_solve_error = "Newton-Raphson failed to converge (residual: %.3e)" % final_residual
	return PackedFloat64Array()
