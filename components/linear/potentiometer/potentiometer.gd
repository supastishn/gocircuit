extends Component
@export var resistance: float = 10000.0
@export_range(0.0, 1.0, 0.01) var wiper_position: float = 0.5:
	set(value):
		wiper_position = clampf(value, 0.0, 1.0)
		if is_node_ready():
			_update_knob()

func _update_knob() -> void:
	var knob := get_node_or_null("Model/Potentiometer/Knob") as Node3D
	if knob:
		knob.rotation.y = lerpf(0.75 * PI, -0.75 * PI, wiper_position)

func get_component_name() -> String: return "Potentiometer"
func apply_model() -> void:
	clear_model()
	add_cylinder(0.2, 0.58, Vector3.ZERO, Color("#3b4650"), Vector3(0, 0, 90))
	var configs := []
	for x in [-0.48, 0.0, 0.48]:
		configs.append({"pos": Vector3(x, 0, 0.69), "rot": Vector3(90, 0, 0)})
	ensure_pins(configs)
	for pin in $Pins.get_children():
		var target := pin.get_node("PinBody/CollisionShape3D") as CollisionShape3D
		target.shape = SphereShape3D.new()
		target.shape.radius = 0.232
	update_hit_box(Vector3(1.13,0.55,0.89))
	_update_knob.call_deferred()

func _stamp(a:int,b:int,r:float,g:PackedFloat64Array,res:PackedFloat64Array)->void:
	var c:=1.0/maxf(r,1e-9); res[a]+=(g[a]-g[b])*c; res[b]-=(g[a]-g[b])*c
func output(g:PackedFloat64Array,res:PackedFloat64Array,p:Dictionary)->void:
	var a:=get_pin_node(0,p); var w:=get_pin_node(1,p); var b:=get_pin_node(2,p); if a<0 or w<0 or b<0:return
	var t:=maxf(resistance,1e-9); var f:=clampf(wiper_position,0,1); _stamp(a,w,maxf(t*f,1e-9),g,res); _stamp(w,b,maxf(t*(1-f),1e-9),g,res)
func jacobian(g:PackedFloat64Array,m:PackedFloat64Array,_r,p:Dictionary)->void:
	var a:=get_pin_node(0,p); var w:=get_pin_node(1,p); var b:=get_pin_node(2,p); if a<0 or w<0 or b<0:return
	var n:=g.size(); var t:=maxf(resistance,1e-9); var f:=clampf(wiper_position,0,1)
	for pair in [[a,w,maxf(t*f,1e-9)],[w,b,maxf(t*(1-f),1e-9)]]:
		var x:int=pair[0]; var y:int=pair[1]; var c:float=1.0/pair[2]; m[x*n+x]+=c; m[y*n+y]+=c; m[x*n+y]-=c; m[y*n+x]-=c
