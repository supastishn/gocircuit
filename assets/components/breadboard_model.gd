extends Node3D

func _ready() -> void:
	var source := get_node_or_null("Hole0") as MeshInstance3D
	if source == null:
		return
	for child in get_children():
		if child is MeshInstance3D and child.name.begins_with("Hole") and child != source:
			child.queue_free()
	for row_index in range(10):
		var row := (float(row_index) - 4.5) * 0.19 + (0.06 if row_index >= 5 else -0.06)
		for column in range(30):
			if row_index == 0 and column == 0:
				continue
			var hole := source.duplicate() as MeshInstance3D
			hole.position = Vector3((float(column) - 14.5) * 0.19, 0.086, row)
			add_child(hole)
