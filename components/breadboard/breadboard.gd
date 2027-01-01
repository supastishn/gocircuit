extends Component

const COLUMNS := 30
const ROWS := 10
const HOLE_SPACING := 0.19
const ROW_SPACING := 0.19

func get_component_name() -> String:
	return "Breadboard"

func apply_model() -> void:
	clear_model()
	var body := add_cuboid(Vector3(6.0, 0.16, 1.55), Vector3.ZERO, Color("#d8dce1"))
	body.name = "BreadboardBody"
	var pin_configs: Array = []
	for row in range(ROWS):
		for column in range(COLUMNS):
			var x := (float(column) - 14.5) * HOLE_SPACING
			var z := (float(row) - 4.5) * ROW_SPACING + (0.06 if row >= 5 else -0.06)
			pin_configs.append({"pos": Vector3(x, 0.11, z), "rot": Vector3.ZERO, "color": Color("#4e5661")})
	ensure_pins(pin_configs)
	update_hit_box(Vector3(6.1, 0.35, 1.65))
	call_deferred("_join_terminal_strips")

func _join_terminal_strips() -> void:
	if pins.size() < COLUMNS * ROWS:
		return
	# Each five-hole strip is one electrical node. The center gap separates strips.
	for column in range(COLUMNS):
		for side in range(2):
			var first := side * 5 * COLUMNS + column
			for offset in range(1, 5):
				CircuitManager.connect_pin(pins[first].id, pins[first + offset * COLUMNS].id)
