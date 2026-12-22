extends CharacterBody3D
## Lightweight arcade motorcycle handling with acceleration, braking, steering, lean and collision.
const MAX_SPEED := 24.0
const ACCEL := 10.5
const BRAKE := 22.0
var speed := 0.0
var lean := 0.0
var steering := 0.0
var throttle_input := 0.0
var wheel_pivots: Array[Node3D] = []
var visual: Node3D
var wheels: Array[MeshInstance3D] = []
var light: MeshInstance3D
var siren_on := false
var active := false

func build(district: Node3D) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.86,1.20,2.45)
	col.shape = shape
	col.position.y = 0.64
	add_child(col)
	visual = Node3D.new()
	add_child(visual)
	district.piece(visual,Vector3(0,0.75,-0.12),Vector3(0.61,0.56,1.13),Color("#af343c"))
	district.piece(visual,Vector3(0,0.50,0.18),Vector3(0.52,0.50,0.85),Color("#35393e"))
	district.piece(visual,Vector3(0,0.91,0.60),Vector3(0.52,0.16,0.85),Color("#171d21"))
	district.piece(visual,Vector3(0,1.05,-0.77),Vector3(0.72,0.32,0.32),Color("#b62e37"))
	district.piece(visual,Vector3(0,1.29,-0.82),Vector3(0.46,0.34,0.08),Color("#456373"))
	district.piece(visual,Vector3(0,1.12,-0.61),Vector3(0.98,0.12,0.12),Color("#272d31"))
	for z in [-0.87,0.88]:
		var pivot := Node3D.new()
		visual.add_child(pivot)
		pivot.position=Vector3(0,0.36,z)
		wheel_pivots.append(pivot)
		var w: MeshInstance3D = district.piece(pivot,Vector3.ZERO,Vector3(0.72,0.20,0.72),Color("#1c2024"),"cylinder")
		w.rotation.z = PI/2
		wheels.append(w)
		district.piece(pivot,Vector3.ZERO,Vector3(0.27,0.26,0.27),Color("#b4b5b7"),"sphere")
		for a in [0.0,PI/3,2*PI/3]:
			var spoke: MeshInstance3D = district.piece(pivot,Vector3(0.11,0,0),Vector3(0.035,0.52,0.035),Color("#929aa1"))
			spoke.rotation.x=a
	for x in [-0.48,0.48]:
		district.piece(visual,Vector3(x,0.81,0.83),Vector3(0.30,0.47,0.68),Color("#272e36"))
	light = district.piece(visual,Vector3(0,1.17,0.87),Vector3(0.38,0.12,0.18),Color("#3993d6"))
	light.hide()
	for x in [-0.30,0.30]:
		district.piece(visual,Vector3(x,0.67,-0.71),Vector3(0.08,0.71,0.08),Color("#a0a8ab"),"cylinder")
		district.piece(visual,Vector3(x*1.8,1.30,-0.66),Vector3(0.24,0.12,0.17),Color("#252c32"))
	district.piece(visual,Vector3(0,0.95,-1.0),Vector3(0.36,0.20,0.12),Color("#f0ead0"))
	district.piece(visual,Vector3(0,0.74,1.17),Vector3(0.26,0.15,0.10),Color("#a7202c"))
	district.piece(visual,Vector3(0.37,0.42,0.54),Vector3(0.13,0.12,1.06),Color("#898f92"))

func drive(stick: Vector2, delta: float) -> void:
	throttle_input = move_toward(throttle_input,-stick.y,delta*8.0)
	steering = move_toward(steering,stick.x,delta*6.5)
	var throttle := throttle_input
	if throttle > 0.04:
		speed = move_toward(speed, throttle*MAX_SPEED, ACCEL*delta)
	elif throttle < -0.04:
		speed = move_toward(speed, -2.0 if speed < 0.4 else 0.0, BRAKE*delta)
	else:
		speed = move_toward(speed,0,4.5*delta)
	var direction := 1.0 if speed >= 0.0 else -1.0
	var turn_rate := lerpf(1.9,0.65,clampf(absf(speed)/MAX_SPEED,0,1))
	if absf(speed)>0.2:
		rotation.y -= steering*turn_rate*delta*direction
	lean = lerpf(lean,-steering*clampf(absf(speed)/12.0,0,1)*0.33,minf(1,delta*9))
	visual.rotation.z = lean
	for pivot in wheel_pivots:
		pivot.rotate_object_local(Vector3.RIGHT,speed*delta/0.36)
	var forward := -global_basis.z
	velocity.x = forward.x*speed
	velocity.z = forward.z*speed
	velocity.y -= 18.0*delta
	move_and_slide()
	if is_on_wall():
		speed = move_toward(speed,0,30*delta)
	light.visible = siren_on and int(Time.get_ticks_msec()/210)%2==0

func park(delta: float) -> void:
	speed = 0.0
	steering = 0.0
	throttle_input = 0.0
	velocity = Vector3(0,velocity.y-18.0*delta,0)
	move_and_slide()
	visual.rotation.z = lerpf(visual.rotation.z,0,minf(1,delta*8))
	light.visible = siren_on and int(Time.get_ticks_msec()/210)%2==0
