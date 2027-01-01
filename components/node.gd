extends Node3D
class_name Component
const PIN_SCENE: PackedScene = preload("res://components/Pin.tscn")
var pins: Array[Pin] = []
signal pin_connected(pin1: Pin, pin2: Pin)
signal pin_disconnected(pin1: Pin, pin2: Pin)
func _ready() -> void:
	add_to_group("Node")
	pin_connected.connect(on_connect)
	pin_disconnected.connect(on_disconnect)
	apply_model()
	_ensure_label()
	_collect_pins()
	reset_state()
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
func jacobian(guess: PackedFloat64Array, jacobian_matrix: PackedFloat64Array, residual, pin_map: Dictionary) -> void:
	pass
func step_state(guess: PackedFloat64Array, pin_map: Dictionary) -> void:
	pass
func reset_state() -> void:
	pass
func get_component_name() -> String:
	var script_res := get_script() as Script
	if script_res != null and not script_res.resource_path.is_empty():
		var base_name: String = script_res.resource_path.get_file().get_basename()
		if base_name != "node":
			return base_name.capitalize()
	return "Component"
func get_floor_offset() -> float:
	return 0.22
func apply_model() -> void:
	clear_model()
	add_cuboid(Vector3(0.8, 0.3, 0.5), Vector3.ZERO, Color(0.65, 0.68, 0.72))
	ensure_two_horizontal_pins(0.62)
	update_hit_box(Vector3(0.85, 0.4, 0.6))
func clear_model() -> void:
	var model_root := _get_or_create_model_root()
	for child in model_root.get_children():
		model_root.remove_child(child)
		child.queue_free()
func add_cuboid(size: Vector3, local_pos: Vector3, color: Color, rot_degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	return _add_primitive_mesh(box_mesh, local_pos, color, rot_degrees)
func add_cylinder(radius: float, height: float, local_pos: Vector3, color: Color, rot_degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var cyl_mesh := CylinderMesh.new()
	cyl_mesh.top_radius = radius
	cyl_mesh.bottom_radius = radius
	cyl_mesh.height = height
	cyl_mesh.radial_segments = 16
	return _add_primitive_mesh(cyl_mesh, local_pos, color, rot_degrees)
func ensure_two_horizontal_pins(offset_x: float, offset_y: float = 0.0) -> void:
	ensure_pins([
		{"pos": Vector3(-offset_x, offset_y, 0.0), "rot": Vector3(0.0, 0.0, 90.0)},
		{"pos": Vector3(offset_x, offset_y, 0.0), "rot": Vector3(0.0, 0.0, -90.0)}
	])
func configure_meter() -> void:
	clear_model()
	ensure_pins([
		{"pos": Vector3(-0.66, 0, 0), "rot": Vector3(0, 0, 90), "color": Color(0.95, 0.25, 0.16)},
		{"pos": Vector3(0.66, 0, 0), "rot": Vector3(0, 0, -90), "color": Color(0.14, 0.16, 0.20)}
	])
	update_hit_box(Vector3(0.9, 0.5, 0.6))
func ensure_pins(configs: Array) -> void:
	var pins_container := _get_or_create_pins_container()
	var existing: Array[Pin] = []
	for child in pins_container.get_children():
		if child is Pin:
			existing.append(child as Pin)
	while existing.size() < configs.size():
		var pin_instance := PIN_SCENE.instantiate() as Pin
		pins_container.add_child(pin_instance)
		existing.append(pin_instance)
	for i in range(configs.size()):
		var pin_node: Pin = existing[i]
		var cfg: Dictionary = configs[i]
		pin_node.position = cfg.get("pos", Vector3.ZERO)
		pin_node.rotation_degrees = cfg.get("rot", Vector3.ZERO)
		if cfg.has("color"):
			pin_node.base_color = cfg["color"]
			pin_node.set_highlighted(false)
func update_hit_box(size: Vector3, center: Vector3 = Vector3.ZERO) -> void:
	var hit_body := get_node_or_null("HitBody") as StaticBody3D
	if hit_body == null:
		hit_body = StaticBody3D.new()
		hit_body.name = "HitBody"
		hit_body.collision_layer = 2
		hit_body.collision_mask = 0
		add_child(hit_body)
	var col_shape := hit_body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col_shape == null:
		col_shape = CollisionShape3D.new()
		col_shape.name = "CollisionShape3D"
		hit_body.add_child(col_shape)
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	col_shape.shape = box_shape
	col_shape.position = center
func _add_primitive_mesh(primitive_mesh: Mesh, local_pos: Vector3, color: Color, rot_degrees: Vector3) -> MeshInstance3D:
	var model_root := _get_or_create_model_root()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = primitive_mesh
	mesh_instance.position = local_pos
	mesh_instance.rotation_degrees = rot_degrees
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.45
	mesh_instance.material_override = mat
	model_root.add_child(mesh_instance)
	return mesh_instance
func _get_or_create_model_root() -> Node3D:
	var model_root := get_node_or_null("Model") as Node3D
	if model_root == null:
		model_root = Node3D.new()
		model_root.name = "Model"
		add_child(model_root)
	return model_root
func _get_or_create_pins_container() -> Node3D:
	var pins_container := get_node_or_null("Pins") as Node3D
	if pins_container == null:
		pins_container = Node3D.new()
		pins_container.name = "Pins"
		add_child(pins_container)
	return pins_container
func _ensure_label() -> void:
	var label := get_node_or_null("Label") as Label3D
	if label == null:
		label = Label3D.new()
		label.name = "Label"
		add_child(label)
	label.text = get_component_name()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var hit := $HitBody/CollisionShape3D as CollisionShape3D
	var box := hit.shape as BoxShape3D
	label.position = Vector3(0.0, 0.26, hit.position.z - box.size.z * 0.5 - 0.26)
	label.pixel_size = 0.0035
	label.font_size = 36
	label.outline_size = 10

func update_label_readout(voltage_text: String = "") -> void:
	var label := get_node_or_null("Label") as Label3D
	if label == null:
		return
	if voltage_text.is_empty():
		label.text = get_component_name()
	else:
		label.text = "%s\n%s" % [get_component_name(), voltage_text]
func _collect_pins() -> void:
	pins.clear()
	var pins_container := find_child("Pins", false, false)
	if pins_container != null:
		for child in pins_container.get_children():
			if child is Pin:
				pins.append(child as Pin)
	else:
		for child in get_children():
			if child is Pin:
				pins.append(child as Pin)
