extends Node3D

func _ready() -> void:
	var source := get_node_or_null("Hole0") as MeshInstance3D
	if source == null:
		return
	for child in get_children():
		if child is MeshInstance3D and child.name.begins_with("Hole") and child != source:
			child.queue_free()
	for row in [-0.25, 0.25]:
		for column in range(10):
			if row == -0.25 and column == 0:
				continue
			var hole := source.duplicate() as MeshInstance3D
			hole.position = Vector3((float(column) - 4.5) * 0.19, 0.086, row)
			add_child(hole)
