extends Node3D
const SPEED: float = 5.0
func _process(delta: float) -> void:
	var cam_movement: Vector3 = Vector3.ZERO
	if Input.is_action_pressed("left"):
		cam_movement.x -= 1.0
	if Input.is_action_pressed("right"):
		cam_movement.x += 1.0
	if Input.is_action_pressed("forward"):
		cam_movement.z -= 1.0
	if Input.is_action_pressed("backward"):
		cam_movement.z += 1.0
	if cam_movement != Vector3.ZERO:
		cam_movement = cam_movement.normalized()
		cam_movement = $Camera.basis * cam_movement
		cam_movement *= SPEED * delta
		$Camera.position += cam_movement