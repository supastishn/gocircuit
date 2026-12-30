extends "res://components/linear/ideal_link.gd"
@export var closed: bool = false:
	set(value):
		closed = value
		if is_node_ready():
			_update_switch_display()
func get_component_name() -> String:
	return "Switch"
func get_floor_offset() -> float:
	return 0.22
func apply_model() -> void:
	clear_model()
	add_cuboid(Vector3(0.9, 0.24, 0.5), Vector3(0.0, -0.045, 0.0), Color(0.16, 0.18, 0.22))
	add_cuboid(Vector3(0.36, 0.04, 0.3), Vector3(-0.18, 0.09, 0.0), Color(0.15, 0.85, 0.35))
	add_cuboid(Vector3(0.36, 0.04, 0.3), Vector3(0.18, 0.09, 0.0), Color(0.85, 0.15, 0.1))
	add_cuboid(Vector3(0.38, 0.17, 0.33), Vector3(-0.18, 0.2, 0.0), Color.WHITE).name = "Slider"
	ensure_two_horizontal_pins(0.66)
	update_hit_box(Vector3(0.9, 0.46, 0.5), Vector3(0.0, 0.06, 0.0))
	_update_switch_display.call_deferred()
func _update_switch_display() -> void:
	var slider := $Model.find_child("Slider", true, false) as Node3D
	if slider != null:
		slider.position.x = 0.18 if closed else -0.18
	update_label_readout()
func update_label_readout(voltage_text: String = "") -> void:
	var state: String = "ON" if closed else "OFF"
	super.update_label_readout(state if voltage_text.is_empty() else state + " · " + voltage_text)
func is_closed() -> bool:
	return closed
