extends Node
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
var connections: Array = []
var global_dsu := DSU.new()
var jacobian: PackedFloat64Array = PackedFloat64Array()
var guess: PackedFloat64Array = PackedFloat64Array()
var residual: PackedFloat64Array = PackedFloat64Array()
var cache: Dictionary = {}
var pins: Dictionary = {}
func reset() -> void:
	jacobian.clear()
	guess.clear()
	residual.clear()
	pins.clear()
	connections.clear()
	cache.clear()
	global_dsu = DSU.new()
func connect_pin(pin1: int, pin2: int) -> void:
	var max_index: int = maxi(pin1, pin2)
	while connections.size() <= max_index:
		connections.append([])
	if not connections[pin1].has(pin2):
		connections[pin1].append(pin2)
	if not connections[pin2].has(pin1):
		connections[pin2].append(pin1)
func disconnect_pin(pin1: int, pin2: int) -> void:
	if pin1 < connections.size() and connections[pin1].has(pin2):
		connections[pin1].erase(pin2)
	if pin2 < connections.size() and connections[pin2].has(pin1):
		connections[pin2].erase(pin1)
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
		if pin == null:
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
	var node_count: int = 0
	for pin_id in pins:
		node_count = maxi(node_count, pins[pin_id] + 1)
	var total_unknowns: int = node_count
	var components := get_tree().get_nodes_in_group("Node")
	for component in components:
		if component.has_method("assign_mna_index"):
			total_unknowns += component.assign_mna_index(total_unknowns)
	jacobian.resize(total_unknowns * total_unknowns)
	jacobian.fill(0.0)
	guess.resize(total_unknowns)
	guess.fill(0.0)
func process_all_fx(curr_guess: PackedFloat64Array) -> void:
	residual.resize(curr_guess.size())
	residual.fill(0.0)
	var components := get_tree().get_nodes_in_group("Node")
	for component in components:
		component.output(curr_guess, residual, pins)
func process_all_jacobians(curr_guess: PackedFloat64Array) -> void:
	jacobian.fill(0.0)
	var components := get_tree().get_nodes_in_group("Node")
	for component in components:
		component.jacobian(curr_guess, jacobian, residual, pins)