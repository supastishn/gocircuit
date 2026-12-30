extends Node3D
class_name Pin
var id: int = -1
var base_color: Color = Color(0.78, 0.8, 0.85)
var _mesh_material: StandardMaterial3D
func _ready() -> void:
	if id < 0:
		id = CircuitManager.allocate_pin_id()
	add_to_group("Pin")
	_setup_material()
func _exit_tree() -> void:
	if id >= 0 and is_instance_valid(CircuitManager):
		CircuitManager.clear_pin_connections(id)
func _setup_material() -> void:
	var mesh_node := get_node_or_null("MeshInstance3D") as MeshInstance3D
	if mesh_node == null:
		return
	_mesh_material = StandardMaterial3D.new()
	_mesh_material.albedo_color = base_color
	_mesh_material.metallic = 0.45
	_mesh_material.roughness = 0.35
	mesh_node.material_override = _mesh_material
func set_highlighted(active: bool, highlight_color: Color = Color(1.0, 0.85, 0.2)) -> void:
	if _mesh_material == null:
		_setup_material()
	if _mesh_material == null:
		return
	if active:
		_mesh_material.albedo_color = highlight_color
		_mesh_material.emission_enabled = true
		_mesh_material.emission = highlight_color
		_mesh_material.emission_energy_multiplier = 0.75
	else:
		_mesh_material.albedo_color = base_color
		_mesh_material.emission_enabled = false
func get_wire_anchor_position() -> Vector3:
	var anchor := get_node_or_null("WireAnchor") as Node3D
	if anchor != null:
		return anchor.global_position
	return global_position