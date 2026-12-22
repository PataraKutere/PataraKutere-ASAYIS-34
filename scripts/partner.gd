extends CharacterBody3D
## Lightweight companion with obstacle-aware walking and pillion position.
var visual: Node3D
var limbs: Array[Node3D] = []
var phase := 0.0

func build(d: Node3D) -> void:
	collision_layer = 0
	collision_mask = 1
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.31
	shape.height = 1.7
	collision.shape = shape
	add_child(collision)
	visual = Node3D.new()
	add_child(visual)
	d.piece(visual,Vector3(0,0.2,0),Vector3(0.59,0.63,0.32),Color("#303b47"))
	d.piece(visual,Vector3(0,0.46,0),Vector3(0.62,0.12,0.35),Color("#b34348"))
	d.piece(visual,Vector3(0,0.68,0),Vector3(0.43,0.45,0.43),Color("#d2d9df"),"sphere")
	d.piece(visual,Vector3(0,0.69,-0.19),Vector3(0.34,0.13,0.09),Color("#26313a"))
	for x in [-0.38,0.38,-0.16,0.16]:
		var arm: bool = absf(x)>0.2
		var pivot := Node3D.new()
		visual.add_child(pivot)
		pivot.position = Vector3(x,0.33 if arm else -0.18,0)
		d.piece(pivot,Vector3(0,-0.22 if arm else -0.3,0),Vector3(0.18 if arm else 0.23,0.48 if arm else 0.62,0.21),Color("#29333e"))
		limbs.append(pivot)

func follow(player: CharacterBody3D,bike: CharacterBody3D,riding: bool,delta: float) -> void:
	if riding:
		collision_mask = 0
		velocity = Vector3.ZERO
		global_position = bike.global_position+bike.global_basis.z*0.92+Vector3.UP*1.03
		visual.rotation.y = bike.rotation.y
		visual.rotation.z = bike.lean
		for i in range(limbs.size()):
			limbs[i].rotation.x = 0.8 if i<2 else 0.65
		return
	collision_mask = 1
	visual.rotation.z = 0
	var offset := player.global_position-global_position
	offset.y = 0
	var distance := offset.length()
	if distance>28:
		global_position = player.global_position+Vector3(1.9,0,1.1)
		velocity = Vector3.ZERO
		return
	var target := offset.normalized()*minf(6.0,distance*1.45) if distance>2.25 else Vector3.ZERO
	velocity.x = move_toward(velocity.x,target.x,delta*20)
	velocity.z = move_toward(velocity.z,target.z,delta*20)
	velocity.y -= 18*delta
	move_and_slide()
	if target.length_squared()>0.1:
		visual.rotation.y = lerp_angle(visual.rotation.y,atan2(-target.x,-target.z),minf(1,delta*10))
	phase += delta*7.0
	for i in range(limbs.size()):
		limbs[i].rotation.x = sin(phase)*minf(0.7,target.length()*0.13)*(-1 if i%2==0 else 1)
