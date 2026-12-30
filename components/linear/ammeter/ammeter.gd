extends "res://components/linear/ideal_link.gd"

func get_component_name() -> String:
	return "Ammeter"

func apply_model() -> void:
	configure_meter()
