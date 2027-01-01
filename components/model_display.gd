extends Node3D
## Presentation only: replace generated primitives after the component configures its pins.
const MODELS: Dictionary = {
	"Resistor": preload("res://assets/components/resistor.glb"),
	"Battery": preload("res://assets/components/battery.glb"),
	"Capacitor": preload("res://assets/components/capacitor.glb"),
	"Current Source": preload("res://assets/components/current_source.glb"),
	"Switch": preload("res://assets/components/switch.glb"),
	"Ammeter": preload("res://assets/components/ammeter.tscn"),
	"Voltmeter": preload("res://assets/components/voltmeter.tscn"),
	"Breadboard": preload("res://assets/components/breadboard.tscn"),
	"Inductor": preload("res://assets/components/inductor.tscn"),
	"Potentiometer": preload("res://assets/components/potentiometer.tscn"),
	"NMOS": preload("res://assets/components/nmos.tscn"),
	"PMOS": preload("res://assets/components/pmos.tscn"),
	"Motor": preload("res://assets/components/motor.tscn"),
	"Diode": preload("res://assets/components/diode.glb"),
	"LED": preload("res://assets/components/led.tscn"),
}
const RESISTOR_DIGIT_COLORS: Array[Color] = [
	Color("#17191d"), Color("#8b3823"), Color("#d65331"), Color("#f39834"),
	Color("#f3d650"), Color("#55aa67"), Color("#478cbe"), Color("#8355a2"),
	Color("#858b91"), Color("#f1eee7"),
]
const RESISTOR_MULTIPLIER_COLORS: Dictionary = {
	-2: Color("#c5c9cf"),
	-1: Color("#cf9a38"),
	0: Color("#17191d"),
	1: Color("#8b3823"),
	2: Color("#d65331"),
	3: Color("#f39834"),
	4: Color("#f3d650"),
	5: Color("#55aa67"),
	6: Color("#478cbe"),
	7: Color("#8355a2"),
	8: Color("#858b91"),
	9: Color("#f1eee7"),
}
const RESISTOR_TOLERANCE_COLOR := Color("#cf9a38")
var _last_resistance: float = NAN

func _ready() -> void:
	_install_model.call_deferred()

func _install_model() -> void:
	var component := get_parent() as Component
	if component == null:
		return
	var model_scene := MODELS.get(component.get_component_name()) as PackedScene
	if model_scene == null:
		return
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var model := model_scene.instantiate()
	add_child(model)
	if component.get_component_name() in ["NMOS", "PMOS"]:
		# Use the actual stamped metal leads for selection and hover.
		for i in range(3):
			var lead := model.find_child(["D", "S", "G"][i], true, false) as MeshInstance3D
			var pin := component.pins[i]
			var contact := pin.get_node("MeshInstance3D") as MeshInstance3D
			contact.mesh = lead.mesh
			contact.global_transform = lead.global_transform
			pin.base_color = Color(0.84, 0.86, 0.89)
			pin.set_highlighted(false)
			lead.hide()
	_update_resistor_bands(true)

func _process(_delta: float) -> void:
	_update_resistor_bands()

func _update_resistor_bands(force: bool = false) -> void:
	var component := get_parent() as Component
	if component == null or component.get_component_name() != "Resistor":
		return
	var resistance: float = maxf(float(component.get("resistance")), 1e-9)
	if not force and resistance == _last_resistance:
		return
	_last_resistance = resistance
	var bands: Array[Color] = get_resistor_band_colors(resistance)
	var meshes := find_children("Value band*", "MeshInstance3D", true, false)
	meshes.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.position.x < b.position.x)
	for band_index in range(mini(meshes.size(), bands.size())):
		var band := meshes[band_index] as MeshInstance3D
		var source_material := band.get_active_material(0)
		if source_material is StandardMaterial3D:
			var material := (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
			material.albedo_color = bands[band_index]
			band.material_override = material

static func get_resistor_band_colors(resistance: float) -> Array[Color]:
	var safe_resistance: float = maxf(absf(resistance), 1e-9)
	var magnitude: int = int(floor(log(safe_resistance) / log(10.0)))
	var multiplier: int = clampi(magnitude - 1, -2, 9)
	var divisor: float = pow(10.0, multiplier)
	var significant_digits: int = int(round(safe_resistance / divisor))
	if significant_digits >= 100:
		significant_digits = 10
		multiplier += 1
	elif significant_digits < 10:
		significant_digits = 10
		multiplier -= 1
	multiplier = clampi(multiplier, -2, 9)
	var first_digit: int = clampi(int(significant_digits / 10), 0, 9)
	var second_digit: int = clampi(significant_digits % 10, 0, 9)
	return [
		RESISTOR_DIGIT_COLORS[first_digit],
		RESISTOR_DIGIT_COLORS[second_digit],
		RESISTOR_MULTIPLIER_COLORS[multiplier],
		RESISTOR_TOLERANCE_COLOR,
	]
