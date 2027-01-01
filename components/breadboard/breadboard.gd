extends Component

const COLUMNS := 30
const BANK_ROWS := 5
const RAIL_COLUMNS := 25
const HOLE_SPACING := 0.19
const MAIN_ROW_CENTERS := [-0.95, -0.76, -0.57, -0.38, -0.19, 0.19, 0.38, 0.57, 0.76, 0.95]
const RAIL_Z := [-1.30, -1.49, 1.49, 1.30]

func get_component_name() -> String:
	return "Breadboard"

func apply_model() -> void:
	clear_model()
	var body := add_cuboid(Vector3(6.0, 0.18, 3.55), Vector3.ZERO, Color("#e8e9e6"))
	body.name = "BreadboardBody"
	# Recessed-looking molded strips and the wide IC channel.
	for row in range(10):
		var z: float = MAIN_ROW_CENTERS[row]
		add_cuboid(Vector3(5.72, 0.012, 0.145), Vector3(0.0, 0.096, z), Color("#dedfdd"))
	add_cuboid(Vector3(5.76, 0.016, 0.34), Vector3(0.0, 0.097, 0.0), Color("#c9cbc9"))
	for rail in range(4):
		var z: float = RAIL_Z[rail]
		add_cuboid(Vector3(5.45, 0.009, 0.12), Vector3(0.0, 0.097, z), Color("#f0f0ed"))
		add_cuboid(Vector3(5.32, 0.006, 0.012), Vector3(0.0, 0.103, z + (0.045 if rail % 2 == 0 else -0.045)), Color("#d64b45" if rail % 2 == 0 else "#4b78bd"))
	var pin_configs: Array = []
	for row in range(10):
		for column in range(COLUMNS):
			var x := (float(column) - 14.5) * HOLE_SPACING
			var z: float = MAIN_ROW_CENTERS[row]
			pin_configs.append({"pos": Vector3(x, 0.11, z), "rot": Vector3.ZERO, "color": Color("#4e5661")})
	for rail in range(4):
		for column in range(RAIL_COLUMNS):
			var x := (float(column) - 12.0) * HOLE_SPACING
			pin_configs.append({"pos": Vector3(x, 0.11, RAIL_Z[rail]), "rot": Vector3.ZERO, "color": Color("#4e5661")})
	ensure_pins(pin_configs)
	update_hit_box(Vector3(6.1, 0.38, 3.65))
	call_deferred("_join_terminal_strips")

func _join_terminal_strips() -> void:
	if pins.size() < COLUMNS * 10 + RAIL_COLUMNS * 4:
		return
	# Each five-hole strip is one electrical node. The center gap separates strips.
	for side in range(2):
		for column in range(COLUMNS):
			var first := side * BANK_ROWS * COLUMNS + column
			for offset in range(1, BANK_ROWS):
				CircuitManager.connect_pin(pins[first].id, pins[first + offset * COLUMNS].id)
	for rail in range(4):
		var first := COLUMNS * 10 + rail * RAIL_COLUMNS
		for offset in range(1, RAIL_COLUMNS):
			CircuitManager.connect_pin(pins[first].id, pins[first + offset].id)
