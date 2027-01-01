extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _run() -> void:
	var sim = load("res://simulator.tscn").instantiate()
	root.add_child(sim)
	await process_frame
	var manager = root.get_node("CircuitManager")
	for part in ["NMOS", "PMOS"]:
		var p := 1.0 if part == "NMOS" else -1.0
		var parts := []
		for caption in [part, "Battery", "Battery"]:
			sim.find_child(caption + "Button", true, false).button_down.emit()
			parts.append(sim.dragging_component)
			sim.dragging_component = null
		await process_frame
		var mos = parts[0]
		check(mos.pins.size() == 3 and mos.get_node("Model").get_child(0).name == part and mos.find_child("Marking", true, false) is MeshInstance3D, part + " model")
		for i in 3:
			var pin = mos.pins[i]
			var lead := pin.get_node("MeshInstance3D") as MeshInstance3D
			var bounds := lead.global_transform * lead.get_aabb()
			var anchor: Vector3 = pin.get_wire_anchor_position()
			check(bounds.has_point(anchor), part + " anchor on lead " + str(i))
			check(absf(bounds.get_center().x - anchor.x) < 0.002, part + " centered contact")
			check(bounds.size.z > 1.0, part + " stamped lead")
		for i in [1, 2]:
			sim._create_wire(parts[i].pins[1], mos.pins[1])
			sim._create_wire(parts[i].pins[0], mos.pins[0 if i == 1 else 2])
		sim._rebuild_circuit_system(true)
		for sample in [[2.0, 5.0, "Off", 0.0], [5.0, 1.0, "Triode", 0.25], [5.0, 3.0, "Saturation", 0.45], [5.0, 5.0, "Saturation", 0.45], [4.0, -1.0, "Triode", -0.25]]:
			parts[1].voltage = p * sample[1]
			parts[2].voltage = p * sample[0]
			var solution: PackedFloat64Array = manager.perform_newton_raphson()
			check(manager.last_solve_succeeded and absf(solution[parts[1].current_index] + p * sample[3]) < 0.00001, part + str(sample) + str(solution))
			check(mos.channel(parts[2].voltage, parts[1].voltage, 0.0).region == sample[2], part + " region")
		mos.channel_length_modulation = 0.02
		for voltage in [1.0, 5.0, -1.0]:
			var v := PackedFloat64Array([5.0*p, voltage*p, 0.0])
			var result: Dictionary = mos.channel(v[0], v[1], v[2])
			for j in range(3):
				var plus := v.duplicate()
				plus[j] += 1e-6
				var slope: float = (mos.channel(plus[0], plus[1], plus[2]).current - result.current) / 1e-6
				check(absf(slope - result[["gate","drain","source"][j]]) < 1e-5, part + " slope")
	print("MOSFET_FAILURES=", failures)
	quit(1 if failures else 0)
