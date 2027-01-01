extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var sim = load("res://simulator.tscn").instantiate()
	root.add_child(sim)
	sim.get_node("CanvasLayer").hide()
	await process_frame
	var cam = sim.get_node("Camera")
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var names = ["Resistor","Battery","Capacitor","CurrentSource","Diode","LED","Switch","Inductor","Ammeter","Voltmeter","Motor","Potentiometer","Breadboard","NMOS","PMOS"]
	for i in names.size():
		sim.find_child(names[i] + "Button", true, false).button_down.emit()
		var part = sim.dragging_component
		sim.dragging_component = null
		part.position = Vector3((i%4-1.5)*2.12 if i<12 else [-2.32,2.1,4.35][i-12],0.138+part.get_floor_offset(),(i/4-1)*1.65 if i<12 else 10)
		await process_frame
		if i==0: part.resistance=4700
		if i==11: part.wiper_position=.79
		if i==12: print("Pins ",part.pins.size())
		if i==5: print("LED ",part.get_node("Model/LED/Epoxy package").material_override)
	for i in 2:
		cam.position = Vector3(0,7,0.12 if i==0 else 10)
		cam.size = 5.85 if i==0 else 6.35
		for j in 4: await process_frame
		await RenderingServer.frame_post_draw
		var img = root.get_texture().get_image()
		img.save_png("user://components%d.png"%i)
	quit()
