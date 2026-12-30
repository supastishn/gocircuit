extends Node3D
class_name Wire
var pin_a: Pin
var pin_b: Pin
var _mesh_instance: MeshInstance3D
var _cylinder_mesh: CylinderMesh
var _material: StandardMaterial3D
var _last_start: Vector3 = Vector3(INF, INF, INF)
var _last_end: Vector3 = Vector3(INF, INF, INF)
var _has_manual_endpoints: bool = false
func _ready() -> void:
	_ensure_visual()
	if not _has_manual_endpoints:
		_refresh_from_pins()
func setup(first_pin: Pin, second_pin: Pin, color: Color = Color(0.2, 0.85, 0.45)) -> void:
	pin_a = first_pin
	pin_b = second_pin
	_has_manual_endpoints = false
	_ensure_visual()
	set_wire_color(color)
	_refresh_from_pins()
func set_wire_color(color: Color) -> void:
	_ensure_visual()
	if _material != null:
		_material.albedo_color = color
func update_endpoints(start_pos: Vector3, end_pos: Vector3) -> void:
	_has_manual_endpoints = true
	_ensure_visual()
	_apply_endpoints(start_pos, end_pos)
func _process(_delta: float) -> void:
	if _has_manual_endpoints:
		return
	if not is_instance_valid(pin_a) or not is_instance_valid(pin_b):
		queue_free()
		return
	_refresh_from_pins()
func _refresh_from_pins() -> void:
	if not is_instance_valid(pin_a) or not is_instance_valid(pin_b):
		return
	var start_pos: Vector3 = pin_a.get_wire_anchor_position()
	var end_pos: Vector3 = pin_b.get_wire_anchor_position()
	if start_pos.is_equal_approx(_last_start) and end_pos.is_equal_approx(_last_end):
		return
	_apply_endpoints(start_pos, end_pos)
func _ensure_visual() -> void:
	if _mesh_instance != null:
		return
	_cylinder_mesh = CylinderMesh.new()
	_cylinder_mesh.top_radius = 0.025
	_cylinder_mesh.bottom_radius = 0.025
	_cylinder_mesh.height = 1.0
	_cylinder_mesh.radial_segments = 8
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.2, 0.85, 0.45)
	_material.roughness = 0.4
	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.mesh = _cylinder_mesh
	_mesh_instance.material_override = _material
	add_child(_mesh_instance)
func _apply_endpoints(start_pos: Vector3, end_pos: Vector3) -> void:
	if not is_inside_tree():
		return
	_last_start = start_pos
	_last_end = end_pos
	var delta: Vector3 = end_pos - start_pos
	var length: float = delta.length()
	if length < 0.001:
		_mesh_instance.visible = false
		return
	_mesh_instance.visible = true
	_cylinder_mesh.height = length
	var dir: Vector3 = delta / length
	var up_ref: Vector3 = Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.FORWARD
	var right: Vector3 = up_ref.cross(dir).normalized()
	var forward: Vector3 = right.cross(dir).normalized()
	_mesh_instance.global_transform = Transform3D(Basis(right, dir, forward), (start_pos + end_pos) * 0.5)