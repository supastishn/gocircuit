extends Component

const COLUMNS := 10
const ROWS := 2
const HOLE_SPACING := 0.19

func get_component_name() -> String:
	return "Breadboard"

func apply_model() -> void:
	clear_model()
	var body := add_cuboid(Vector3(2.35, 0.16, 0.9), Vector3.ZERO, Color("#d8dce1"))
	body.name = "BreadboardBody"
	var pin_configs: Array = []
	for row in range(ROWS):
		for column in range(COLUMNS):
			var x := (float(column) - 4.5) * HOLE_SPACING
			var z := -0.25 if row == 0 else 0.25
			pin_configs.append({"pos": Vector3(x, 0.11, z), "rot": Vector3.ZERO, "color": Color("#4e5661")})
	ensure_pins(pin_configs)
	update_hit_box(Vector3(2.45, 0.35, 1.0))
	call_deferred("_join_terminal_strips")

func _join_terminal_strips() -> void:
	if pins.size() < COLUMNS * ROWS:
		return
	# Each five-hole strip is one electrical node. The center gap separates strips.
	for row in range(ROWS):
		for half in range(2):
			var first := row * COLUMNS + half * 5
			for offset in range(1, 5):
				CircuitManager.connect_pin(pins[first].id, pins[first + offset].id)
