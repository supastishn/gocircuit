extends Component
## An ideal voltmeter draws no current and adds no equations to the solver.
var has_common_reference := false

func get_component_name() -> String:
	return "Voltmeter"

func apply_model() -> void:
	configure_meter()
