extends SceneTree
## godot --path . --script res://tests/placement_smoke.gd
var simulator: Node3D
var failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		push_error(message)
		failures += 1

func touch(pos: Vector2, pressed: bool, canceled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = root.get_final_transform() * pos
	event.pressed = pressed
	event.canceled = canceled
	Input.parse_input_event(event)
	await process_frame
	await process_frame

func drag(from: Vector2, to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = 0
	event.position = root.get_final_transform() * to
	event.relative = root.get_final_transform().basis_xform(to - from)
	Input.parse_input_event(event)
	await process_frame
	await process_frame

func _run() -> void:
	root.size = Vector2i(1280, 720)
	simulator = load("res://simulator.tscn").instantiate()
	root.add_child(simulator)
	current_scene = simulator
	await process_frame
	await process_frame
	var palette := simulator.get_node("CanvasLayer/Control/ComponentPalette/Body/PaletteScroll/Items")
	var components := simulator.get_node("Components")
	var sidebar := simulator.get_node("CanvasLayer/Control/ComponentPalette")
	var toggle := simulator.get_node("CanvasLayer/Control/HBox/ComponentsButton") as Button
	await touch(toggle.get_global_rect().get_center(), true)
	await touch(toggle.get_global_rect().get_center(), false)
	check(not sidebar.visible, "Touch collapses component sidebar")
	await touch(toggle.get_global_rect().get_center(), true)
	await touch(toggle.get_global_rect().get_center(), false)
	check(sidebar.visible, "Touch reopens component sidebar")
	for i in range(5):
		var button := palette.get_child(i) as Button
		palette.get_parent().ensure_control_visible(button)
		await process_frame
		await process_frame
		var point := button.get_global_rect().get_center()
		var caption := String(button.name).trim_suffix("Button")
		await touch(point, true)
		check(simulator.get("dragging_component") != null, "Touch starts %s preview" % caption)
		await touch(point, false)
		check(components.get_child_count() == i + 1, "Touch places %s" % caption)
		check(simulator.get("dragging_component") == null, "Release completes %s placement" % caption)
		if components.get_child_count() > i:
			var component := components.get_child(i) as Node3D
			check(component.visible and component.global_position.y > 0.138, "%s visible above floor" % caption)
			check(component.get_node("Model").get_child_count() == 1, "%s imported model installed" % caption)
			check(component.get("pins").size() == 2, "%s retains two pins" % caption)
			if i == 0:
				var display_script = component.get_node("Model").get_script()
				var default_colors: Array[Color] = display_script.get_resistor_band_colors(1.0)
				check(default_colors[0] == Color("#8b3823") and default_colors[1] == Color("#17191d") and default_colors[2] == Color("#cf9a38"), "1 Ohm maps to brown-black-gold bands")
				component.set("resistance", 4700.0)
				await process_frame
				var bands := component.get_node("Model").find_children("Value band*", "MeshInstance3D", true, false)
				bands.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.position.x < b.position.x)
				check(bands.size() == 4, "Resistor exposes four visual bands")
				if bands.size() == 4:
					check(bands[0].material_override.albedo_color == Color("#f3d650") and bands[1].material_override.albedo_color == Color("#8355a2") and bands[2].material_override.albedo_color == Color("#d65331"), "4.7 kOhm updates to yellow-violet-red bands")
			component.position.x = float(i - 2) * 1.6
	palette.get_parent().ensure_control_visible(palette.get_child(0))
	await process_frame
	await process_frame
	var point := (palette.get_child(0) as Button).get_global_rect().get_center()
	await touch(point, true)
	await touch(point, false, true)
	check(components.get_child_count() == 5, "OS cancellation removes preview")
	await touch(point, true)
	var target := Vector2(700, 300)
	await drag(point, target)
	await touch(target, false)
	check(components.get_child_count() == 6, "Touch drag places component on floor")
	check(simulator.get("dragging_component") == null, "Touch drag finishes")
	if components.get_child_count() == 6:
		var dropped := components.get_child(5) as Node3D
		check(dropped.position.distance_to(Vector3.ZERO) > 0.3, "Drag resolves world position")
		components.remove_child(dropped)
		dropped.queue_free()
	await touch(point, true)
	await drag(point, point + Vector2(35, 0))
	await touch(point + Vector2(35, 0), false)
	check(components.get_child_count() == 5, "Toolbar swipe does not place component")
	var battery_button := palette.get_child(1) as Button
	palette.get_parent().ensure_control_visible(battery_button)
	await process_frame
	var battery_touch := battery_button.get_global_rect().get_center()
	await touch(battery_touch, true)
	await touch(battery_touch, false)
	var resistor_button := palette.get_child(0) as Button
	palette.get_parent().ensure_control_visible(resistor_button)
	await process_frame
	var resistor_touch := resistor_button.get_global_rect().get_center()
	await touch(resistor_touch, true)
	await touch(resistor_touch, false)
	check(components.get_child_count() == 7, "Palette creates battery and resistor for simulation")
	var battery = components.get_child(5)
	var resistor = components.get_child(6)
	resistor.set("resistance", 1.0)
	await process_frame
	await process_frame
	simulator._create_wire(battery.pins[0], resistor.pins[0])
	simulator._create_wire(battery.pins[1], resistor.pins[1])
	var run_button := simulator.get_node("CanvasLayer/Control/HBox/RunButton") as Button
	var circuit_manager: Node = root.get_node("CircuitManager")
	run_button.pressed.emit()
	check(simulator.get("is_running") and run_button.text == "Stop", "Run button starts the simulation")
	for _frame in range(4):
		await physics_frame
	check(circuit_manager.get("last_solve_succeeded"), "Battery-resistor circuit converges")
	var solved_guess: PackedFloat64Array = circuit_manager.get("guess")
	var source_current: float = solved_guess[battery.current_index]
	check(is_equal_approx(source_current, -5.0), "1 Ohm load draws 5 A from 5 V source")
	check(simulator._format_value(5.0) == "5.0000", "Voltage readout formats ordinary values")
	check(simulator._format_value(1e-6).to_lower().contains("e"), "Voltage readout formats small values scientifically")
	check(simulator._format_value(1e6).to_lower().contains("e"), "Voltage readout formats large values scientifically")
	run_button.pressed.emit()
	check(not simulator.get("is_running") and run_button.text == "Run", "Run button stops the simulation")
	await process_frame
	await physics_frame
	var switch_button := palette.get_node("SwitchButton") as Button
	palette.get_parent().ensure_control_visible(switch_button)
	await process_frame
	await process_frame
	var switch_touch := switch_button.get_global_rect().get_center()
	await touch(switch_touch, true)
	await touch(switch_touch, false)
	await process_frame
	var contact = components.get_child(7)
	check(contact.get_component_name() == "Switch" and contact.pins.size() == 2, "Palette places a two-pin switch")
	var slider := contact.get_node("Model").find_child("Slider", true, false) as Node3D
	check(not contact.closed and slider != null and slider.position.x < 0.0, "Switch starts open with slider on the left")
	battery.position.x = -2.0
	resistor.position.x = 2.0
	contact.position = Vector3(0.0, contact.position.y, 1.0)
	# Insert the switch between the source and the load.
	var wire := simulator.get_node("Wires").get_child(0)
	circuit_manager.disconnect_pin(battery.pins[0].id, resistor.pins[0].id)
	wire.queue_free()
	simulator._create_wire(battery.pins[0], contact.pins[0])
	simulator._create_wire(contact.pins[1], resistor.pins[0])
	await physics_frame
	await physics_frame
	var screen_pos: Vector2 = simulator.get_node("Camera").unproject_position(contact.global_position)
	await touch(screen_pos, true)
	await touch(screen_pos, false)
	check(simulator.get("inspected_component") == contact and not contact.closed, "Stopped tap inspects without closing the switch")
	run_button.pressed.emit()
	for _frame in range(3):
		await physics_frame
	var branch: int = contact.current_index
	var size: int = circuit_manager.guess.size()
	check(circuit_manager.last_solve_succeeded and is_zero_approx(circuit_manager.guess[branch]), "Open switch carries zero current")
	var v0: float = circuit_manager.get_pin_voltage(contact.pins[0].id)
	var v1: float = circuit_manager.get_pin_voltage(contact.pins[1].id)
	check(is_equal_approx(v0 - v1, 5.0), "Open switch supports the source voltage")
	await touch(screen_pos, true)
	await touch(screen_pos, false)
	await physics_frame
	await physics_frame
	check(contact.closed and slider.position.x > 0.0 and simulator.is_running, "Running tap closes switch and moves the slider")
	check(circuit_manager.last_solve_succeeded and is_equal_approx(circuit_manager.guess[branch], 5.0), "Closed switch conducts 5 A from pin 0 to pin 1")
	v0 = circuit_manager.get_pin_voltage(contact.pins[0].id)
	v1 = circuit_manager.get_pin_voltage(contact.pins[1].id)
	check(is_zero_approx(v0 - v1), "Closed switch has zero voltage drop")
	var checkbox := simulator.inspector_field_bindings[0].control as CheckBox
	check(checkbox.button_pressed, "Inspector reflects the switch state")
	checkbox.button_pressed = false
	await physics_frame
	await physics_frame
	check(not contact.closed and is_zero_approx(circuit_manager.guess[branch]), "Inspector reopens the live circuit")
	check(contact.current_index == branch and circuit_manager.guess.size() == size, "Switching preserves the MNA index and size")
	simulator._close_inspector()
	await touch(switch_touch, true)
	await touch(switch_touch, false)
	var parallel = components.get_child(8)
	parallel.position.x = 3.0
	simulator._create_wire(contact.pins[0], parallel.pins[0])
	simulator._create_wire(contact.pins[1], parallel.pins[1])
	contact.closed = true
	parallel.closed = true
	await physics_frame
	await physics_frame
	check(circuit_manager.last_solve_succeeded and is_equal_approx(circuit_manager.guess[contact.current_index] + circuit_manager.guess[parallel.current_index], 5.0), "Parallel ideal switches carry 5 A in total")
	contact.closed = false
	await physics_frame
	await physics_frame
	check(is_zero_approx(circuit_manager.guess[contact.current_index]) and is_equal_approx(circuit_manager.guess[parallel.current_index], 5.0), "Opening one path transfers current to the other")
	run_button.pressed.emit()
	var led_button := palette.get_node("LEDButton") as Button
	palette.get_parent().ensure_control_visible(led_button)
	await process_frame
	await process_frame
	var led_touch := led_button.get_global_rect().get_center()
	await touch(led_touch, true)
	await touch(led_touch, false)
	var led = components.get_child(-1)
	check(led.get_component_name() == "LED" and led.pins.size() == 2, "Palette places a two-pin LED")
	led.position.z = -1.5
	var lens := led.get_node("Model/LED/Epoxy package").material_override as StandardMaterial3D
	var preview := led_button.find_child("Epoxy package", true, false) as MeshInstance3D
	check(lens != preview.material_override and lens.albedo_color.r > lens.albedo_color.g, "LED has an independent red material")
	simulator._inspect_component(led)
	var fields := {}
	var picker: ColorPickerButton
	for binding in simulator.inspector_field_bindings:
		if binding.prop == "color":
			picker = binding.control as ColorPickerButton
		else:
			fields[binding.prop] = binding.control.text.to_float()
	check(fields.size() == 3 and fields.get("reverse_saturation") == 1e-15, "LED inspector shows the inherited diode settings and saturation current")
	check(picker != null and picker.color == led.color and not picker.edit_alpha, "LED inspector has a color picker")
	await process_frame
	await process_frame
	var swatch := picker.get_global_rect().get_center()
	await touch(swatch, true)
	await touch(swatch, false)
	check(picker.get_popup().visible, "Tapping the LED swatch opens the color picker")
	picker.get_picker().color_changed.emit(Color.BLUE)
	picker.get_popup().hide()
	check(led.color == Color.BLUE and lens.albedo_color.b > lens.albedo_color.r and lens.emission_energy_multiplier == 0, "Changing color while stopped tints the unlit LED")
	# An open 1 A source across the solver shunts would dominate its relative tolerance.
	components.get_child(3).current = 0.0
	# Use the unconnected battery and resistor from the initial placement test.
	var supply = components.get_child(1)
	var limit = components.get_child(0)
	limit.resistance = 150.0
	simulator._create_wire(supply.pins[0], limit.pins[0])
	simulator._create_wire(limit.pins[1], led.pins[0])
	simulator._create_wire(led.pins[1], supply.pins[1])
	run_button.pressed.emit()
	await physics_frame
	await physics_frame
	var drop: float = circuit_manager.get_pin_voltage(led.pins[0].id) - circuit_manager.get_pin_voltage(led.pins[1].id)
	check(circuit_manager.last_solve_succeeded and absf(drop - 1.91) < 0.02 and lens.emission_energy_multiplier > 0, "Forward LED lights at about 1.91 V")
	var brightness := lens.emission_energy_multiplier
	picker.get_picker().color_changed.emit(Color.GREEN)
	await physics_frame
	check(lens.emission == Color.GREEN and is_equal_approx(lens.emission_energy_multiplier, brightness), "Changing LED color live preserves brightness")
	check(preview.material_override.albedo_color.r > preview.material_override.albedo_color.g, "Changing a placed LED leaves the palette red")
	simulator._close_inspector()
	run_button.pressed.emit()
	check(lens.emission_energy_multiplier == 0, "Stopping turns off the LED")
	simulator._inspect_component(led)
	var color_field: Array = simulator.inspector_field_bindings.filter(func(field): return field.prop == "color")
	check(color_field.size() == 1 and color_field[0].control.color == Color.GREEN and lens.albedo_color.g > lens.albedo_color.r, "LED and inspector retain the selected color after stopping")
	simulator._close_inspector()
	supply.voltage = -5.0
	run_button.pressed.emit()
	await physics_frame
	await physics_frame
	check(circuit_manager.last_solve_succeeded and is_zero_approx(circuit_manager.guess[supply.current_index]) and lens.emission_energy_multiplier == 0, "Reverse LED blocks current and stays dark")
	var led_label := led.get_node("Label") as Label3D
	check(not led_label.text.contains("Overcurrent"), "Reverse LED has no overcurrent warning")
	run_button.pressed.emit()
	# Capture a clean in-engine overview of every component.
	simulator.get_node("Camera").position = Vector3(0, 7.5, 6)
	simulator.get_node("Camera").look_at(Vector3.ZERO)
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		check(image.save_png("/tmp/opencode/go-circuit-placement.png") == OK, "Saved Godot placement screenshot")
	# Bypass the current-limiting resistor and connect the LED directly to 5 V.
	simulator._create_wire(supply.pins[0], led.pins[0])
	supply.voltage = 5.0
	simulator._inspect_component(led)
	var readout := simulator.get_node("CanvasLayer/Control/InspectorPanel/Margin/VBox/ReadoutLabel") as Label
	run_button.pressed.emit()
	await physics_frame
	await physics_frame
	check(simulator.is_running and circuit_manager.last_solve_succeeded and is_equal_approx(circuit_manager.get_pin_voltage(led.pins[0].id), 5.0), "Direct 5 V LED circuit solves without stopping")
	check(led_label.text.contains("Overcurrent") and readout.text.contains("20 mA"), "Overcurrent appears on the LED and in its inspector")
	supply.voltage = 1.91
	await physics_frame
	await physics_frame
	check(not led_label.text.contains("Overcurrent") and not readout.text.contains("Overcurrent") and lens.emission_energy_multiplier > 0, "Dropping below 20 mA clears the warning while the LED stays lit")
	# A switch can join two independently grounded circuits without rebuilding the node map.
	var bridge = load("res://components/linear/switch/switch.gd").new()
	components.add_child(bridge)
	simulator._create_wire(battery.pins[0], bridge.pins[0])
	simulator._create_wire(bridge.pins[1], supply.pins[1])
	await physics_frame
	await physics_frame
	var first_neg: int = battery.pins[1].id
	var second_neg: int = supply.pins[1].id
	check(is_zero_approx(circuit_manager.get_pin_voltage(first_neg)) and is_zero_approx(circuit_manager.get_pin_voltage(second_neg)), "Independent circuits ground both battery negatives")
	bridge.closed = true
	await physics_frame
	await physics_frame
	var first_v: float = circuit_manager.get_pin_voltage(first_neg)
	var second_v: float = circuit_manager.get_pin_voltage(second_neg)
	check(circuit_manager.last_solve_succeeded and is_equal_approx(second_v - first_v, 5.0) and (is_zero_approx(first_v) or is_zero_approx(second_v)), "Joined circuits ground one battery negative and preserve the source voltage")
	bridge.closed = false
	supply.voltage = 5.0
	await physics_frame
	await physics_frame
	check(circuit_manager.last_solve_succeeded and is_zero_approx(circuit_manager.get_pin_voltage(first_neg)) and is_zero_approx(circuit_manager.get_pin_voltage(second_neg)), "Reopening the switch restores both grounds")
	check(led_label.text.contains("Overcurrent"), "Overcurrent warning returns when current rises")
	run_button.pressed.emit()
	check(not led_label.text.contains("Overcurrent") and not readout.text.contains("Overcurrent"), "Stopping clears the overcurrent warning")
	simulator._close_inspector()
	for part in ["Ammeter", "Voltmeter", "Voltmeter", "Resistor"]:
		var button := palette.get_node(part + "Button") as Button
		palette.get_parent().ensure_control_visible(button)
		await process_frame
		await process_frame
		var pos := button.get_global_rect().get_center()
		await touch(pos, true)
		await touch(pos, false)
	var ammeter = components.get_child(-4)
	var voltmeter = components.get_child(-3)
	var probe = components.get_child(-2)
	var load_resistor = components.get_child(-1)
	check(ammeter.get_node("Model/Ammeter/Dial/Unit").text == "A" and voltmeter.get_node("Model/Voltmeter/Dial/Unit").text == "V", "Palette places distinct meter models")
	load_resistor.resistance = 100.0
	simulator._create_wire(battery.pins[0], ammeter.pins[0])
	simulator._create_wire(ammeter.pins[1], load_resistor.pins[0])
	simulator._create_wire(load_resistor.pins[1], battery.pins[1])
	for i in range(2):
		simulator._create_wire(voltmeter.pins[i], load_resistor.pins[i])
		simulator._create_wire(probe.pins[i], bridge.pins[i])
	var amps := ammeter.get_node("Label") as Label3D
	var volts := voltmeter.get_node("Label") as Label3D
	var load_label := load_resistor.get_node("Label") as Label3D
	simulator._inspect_component(probe)
	run_button.pressed.emit()
	await physics_frame
	await physics_frame
	check(amps.text.ends_with("0.0500 A") and volts.text.ends_with("5.0000 V") and is_equal_approx(circuit_manager.guess[ammeter.current_index], 0.05), "Series ammeter and parallel voltmeter measure the 100 Ohm load without loading it")
	check(is_equal_approx(circuit_manager.get_pin_voltage(ammeter.pins[0].id), circuit_manager.get_pin_voltage(ammeter.pins[1].id)), "Ammeter has zero voltage drop")
	check(probe.get_node("Label").text.ends_with("— V") and readout.text == "No common reference" and is_zero_approx(circuit_manager.get_pin_voltage(second_neg)), "Voltmeter across independent circuits leaves grounds separate")
	var settings := simulator.get_node("CanvasLayer/Control/SettingsMenu")
	# Exercise Apply & Close without leaving changes to the user's preferences.
	var settings_path: String = circuit_manager.SETTINGS_FILE_PATH
	var had_settings := FileAccess.file_exists(settings_path)
	var original_settings := FileAccess.get_file_as_bytes(settings_path) if had_settings else PackedByteArray()
	if had_settings:
		circuit_manager.show_voltage_overlays = true
		await physics_frame
		await physics_frame
	simulator._open_settings_page()
	var overlays := settings.get_node("SettingsPanel/Margin/VBox/Scroll/FieldsVBox/VoltageOverlays") as CheckBox
	check(overlays.button_pressed and load_label.text.contains("dV:"), "Voltage overlays start enabled")
	overlays.button_pressed = false
	settings.get_node("SettingsPanel/Margin/VBox/FooterHBox/ApplyButton").pressed.emit()
	circuit_manager.show_voltage_overlays = true
	circuit_manager.load_settings()
	await physics_frame
	await physics_frame
	check(not settings.visible and not circuit_manager.show_voltage_overlays and load_label.text == "Resistor", "Settings persist the hidden voltage overlays")
	check(amps.text.ends_with("0.0500 A") and volts.text.ends_with("5.0000 V") and led_label.text.contains("Overcurrent") and not led_label.text.contains("dV:"), "Hiding overlays preserves meters and LED warnings")
	supply.voltage = 1.91
	battery.voltage = -5.0
	bridge.closed = true
	await physics_frame
	await physics_frame
	check(amps.text.ends_with("-0.0500 A") and volts.text.ends_with("-5.0000 V"), "Both meters show reversed polarity")
	check(probe.has_common_reference and readout.text.contains("dV (0-1)"), "Closing the bridge restores the probe reading and inspector voltages")
	simulator._open_settings_page()
	overlays.button_pressed = true
	settings.get_node("SettingsPanel/Margin/VBox/FooterHBox/ApplyButton").pressed.emit()
	await physics_frame
	await physics_frame
	check(load_label.text.contains("dV:"), "Voltage overlays can be restored live")
	run_button.pressed.emit()
	check(amps.text == "Ammeter" and volts.text == "Voltmeter", "Stopping clears meter readings")
	if had_settings:
		var file := FileAccess.open(settings_path, FileAccess.WRITE)
		file.store_buffer(original_settings)
		file.close()
	else:
		DirAccess.remove_absolute(settings_path)
	print("PLACEMENT_SMOKE_FAILURES=", failures)
	quit(0 if failures == 0 else 1)
