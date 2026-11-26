extends Node3D
class_name Component
var pins: Array[Pin] = []
signal pin_connected(pin1: Pin, pin2: Pin)
signal pin_disconnected(pin1: Pin, pin2: Pin)
func on_connect(pin1: Pin, pin2: Pin) -> void:
	CircuitManager.connect_pin(pin1.id, pin2.id)
func on_disconnect(pin1: Pin, pin2: Pin) -> void:
	CircuitManager.disconnect_pin(pin1.id, pin2.id)
func get_pin_node(pin_index: int, pin_map: Dictionary) -> int:
	if pin_index < pins.size() and pins[pin_index] != null:
		var pin_id: int = pins[pin_index].id
		if pin_map.has(pin_id):
			return pin_map[pin_id]
	if pin_map.has(pin_index):
		return pin_map[pin_index]
	return -1
func output(guess: PackedFloat64Array, residual: PackedFloat64Array, pin_map: Dictionary) -> void:
	pass
func jacobian(guess: PackedFloat64Array, jacobian: PackedFloat64Array, residual, pin_map: Dictionary) -> void:
	pass
func _ready() -> void:
	pin_connected.connect(on_connect)
	pin_disconnected.connect(on_disconnect)
	_collect_pins()
func _collect_pins() -> void:
	if pins.is_empty():
		var pins_container := find_child("Pins", false, false)
		if pins_container != null:
			for child in pins_container.get_children():
				if child is Pin:
					pins.append(child as Pin)
		else:
			for child in get_children():
				if child is Pin:
					pins.append(child as Pin)