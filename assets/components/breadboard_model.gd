extends Node3D

const PITCH := 0.19
const MAIN_ROWS := [-0.95, -0.76, -0.57, -0.38, -0.19, 0.19, 0.38, 0.57, 0.76, 0.95]
const RAILS := [-1.30, -1.49, 1.49, 1.30]

func _ready() -> void:
	var source := get_node_or_null("Hole0") as MeshInstance3D
	var body := get_node_or_null("Body") as MeshInstance3D
	if source == null or body == null:
		return
	var body_mesh := body.mesh as BoxMesh
	if body_mesh != null:
		body_mesh.size = Vector3(6.0, 0.18, 3.55)
	var body_material := body.get_active_material(0) as StandardMaterial3D
	if body_material != null:
		body_material.albedo_color = Color("#eeeeeb")
		body_material.roughness = 0.82
	for child in get_children():
		if child is MeshInstance3D and child.name.begins_with("Hole") and child != source:
			child.queue_free()
		elif child.name.begins_with("Generated"):
			child.queue_free()
	source.position = Vector3(-2.755, 0.096, MAIN_ROWS[0])
	for row in range(10):
		_add_strip(Vector3(5.72, 0.012, 0.145), Vector3(0, 0.096, MAIN_ROWS[row]), Color("#e3e4e1"))
		for column in range(30):
			if row == 0 and column == 0:
				continue
			_add_hole(source, Vector3((float(column) - 14.5) * PITCH, 0.096, MAIN_ROWS[row]))
	_add_strip(Vector3(5.78, 0.014, 0.36), Vector3(0, 0.095, 0), Color("#d3d5d2"))
	for rail in range(4):
		_add_strip(Vector3(5.48, 0.012, 0.14), Vector3(0, 0.095, RAILS[rail]), Color("#e6e7e4"))
		var stripe_z: float = RAILS[rail] + (0.052 if rail % 2 == 0 else -0.052)
		_add_strip(Vector3(5.26, 0.006, 0.012), Vector3(0, 0.103, stripe_z), Color("#d74f48" if rail % 2 == 0 else "#4d77b8"))
		for column in range(25):
			_add_hole(source, Vector3((float(column) - 12.0) * PITCH, 0.096, RAILS[rail]))
	_add_printed_labels()

func _add_hole(source: MeshInstance3D, hole_position: Vector3) -> void:
	var hole := source.duplicate() as MeshInstance3D
	hole.name = "GeneratedHole"
	hole.position = hole_position
	add_child(hole)

func _add_strip(size: Vector3, strip_position: Vector3, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "GeneratedMolding"
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	mesh_instance.material_override = material
	mesh_instance.position = strip_position
	add_child(mesh_instance)

func _add_printed_labels() -> void:
	for column in range(30):
		_add_label(str(column + 1), Vector3((float(column) - 14.5) * PITCH, 0.105, -1.105), 0.006)
	for row in range(10):
		var bank_letter := row if row < 5 else row - 5
		_add_label(String.chr(65 + bank_letter), Vector3(2.91, 0.105, MAIN_ROWS[row]), 0.009)
	for rail in range(4):
		var marker := "+" if rail % 2 == 0 else "−"
		var color := Color("#d04b44") if rail % 2 == 0 else Color("#426fae")
		_add_label(marker, Vector3(-2.82, 0.105, RAILS[rail]), 0.01, color)
		_add_label(marker, Vector3(2.82, 0.105, RAILS[rail]), 0.01, color)

func _add_label(value: String, label_position: Vector3, label_scale: float, color: Color = Color("#747773")) -> void:
	var label := Label3D.new()
	label.name = "GeneratedPrint"
	label.text = value
	label.font_size = 24
	label.pixel_size = 0.01
	label.modulate = color
	label.no_depth_test = true
	label.position = label_position
	label.rotation_degrees.x = 90.0
	label.scale = Vector3.ONE * label_scale / 0.01
	add_child(label)
