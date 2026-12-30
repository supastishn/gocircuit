extends "res://components/nonlinear/diode/diode.gd"

const FULL_BRIGHTNESS_CURRENT := 0.02

@export_color_no_alpha var color := Color(1.0, 0.05, 0.075):
	set(value):
		color = value
		_update_color()

var _lens: StandardMaterial3D
var is_overcurrent := false

func _init() -> void:
	# Red LED, about 1.91 V at 20 mA with the diode's 26 mV thermal voltage.
	reverse_saturation = 1e-15
	ideality_factor = 2.4

func get_component_name() -> String:
	return "LED"

func apply_model() -> void:
	super.apply_model()
	# ModelDisplay installs the imported mesh after the pins are configured.
	_setup_lens.call_deferred()

func _setup_lens() -> void:
	var body := get_node_or_null("Model/LED/Epoxy package") as MeshInstance3D
	if body != null:
		_lens = body.material_override as StandardMaterial3D
		_update_color()

func _update_color() -> void:
	if _lens != null:
		_lens.albedo_color = color.darkened(0.28)
		_lens.emission = color

func update_brightness(voltage: float) -> void:
	var current := current_at_voltage(voltage)
	is_overcurrent = current > FULL_BRIGHTNESS_CURRENT
	$Label.modulate = Color.ORANGE_RED if is_overcurrent else Color.WHITE
	if _lens == null:
		return
	var intensity := clampf(current / FULL_BRIGHTNESS_CURRENT, 0.0, 1.0)
	_lens.emission_energy_multiplier = 2.0 * sqrt(intensity)

func overcurrent_warning() -> String:
	return "Overcurrent (> %.0f mA)" % (FULL_BRIGHTNESS_CURRENT * 1000.0)
