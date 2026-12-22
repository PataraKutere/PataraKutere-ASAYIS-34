extends Node3D
## Small deterministic city population, with capped actors and route-based traffic.
var cars: Array[Dictionary] = []
var pedestrians: Array[Dictionary] = []
var district: Node3D
var player: Node3D
var bike: Node3D
var elapsed := 0.0
var active := true

func build(d: Node3D, p: Node3D, b: Node3D) -> void:
	district = d
	player = p
	bike = b
	for i in range(6):
		var horizontal := i >= 3
		var lane := 3.2 if horizontal else -3.2
		var axis := Vector3.RIGHT if horizontal else Vector3.BACK
		var offset := Vector3(0,0,lane) if horizontal else Vector3(lane,0,0)
		var pos := offset + axis * (-65.0 + (i % 3)*43.0)
		var car: Node3D = d.make_car(pos, [Color("#d3d2ca"),Color("#6a829b"),Color("#824d4c")][i%3])
		car.rotation.y = -PI/2 if horizontal else PI
		cars.append({"node":car,"axis":axis,"offset":offset,"speed":5.5+float(i%3),"travel":-65.0+float(i%3)*43})
	for i in range(8):
		var pnode := Node3D.new()
		add_child(pnode)
		var side := -1.0 if i%2==0 else 1.0
		var z := -65.0+float(i/2)*31.0
		pnode.position = Vector3(side*8.45,0,z)
		var torso_color: Color = [Color("#72504d"),Color("#526878"),Color("#b6a185"),Color("#506f64")][i%4]
		d.piece(pnode,Vector3(0,1.15,0),Vector3(0.48,0.64,0.29),torso_color)
		d.piece(pnode,Vector3(0,1.63,0),Vector3(0.32,0.34,0.32),Color("#c19b7e"),"sphere")
		var legs: Array[Node3D] = []
		for x in [-0.13,0.13]:
			var pivot := Node3D.new()
			pnode.add_child(pivot)
			pivot.position = Vector3(x,0.84,0)
			d.piece(pivot,Vector3(0,-0.36,0),Vector3(0.18,0.72,0.20),Color("#333d46"))
			legs.append(pivot)
		pedestrians.append({"node":pnode,"legs":legs,"z":z,"dir":side,"speed":1.2+0.12*(i%3)})

func tick(delta: float) -> void:
	if not active:
		return
	elapsed += delta
	# Alternate intersection priority. Cars stop for the player and nearby traffic.
	for entry in cars:
		var car: Node3D = entry.node
		var axis: Vector3 = entry.axis
		var travel: float = entry.travel
		var blocked := false
		for actor in [player,bike]:
			var diff: Vector3 = actor.global_position-car.global_position
			diff.y = 0
			var ahead := diff.dot(axis)
			if ahead > -1.8 and ahead < 6.0 and (diff-axis*ahead).length()<1.8:
				blocked = true
		for other in cars:
			if other.node == car:
				continue
			var diff: Vector3 = other.node.global_position-car.global_position
			var ahead := diff.dot(axis)
			if ahead > 0.0 and ahead < 6.5 and (diff-axis*ahead).length()<2.0:
				blocked = true
		var red: bool = (int(elapsed/9.0)%2==0) == (axis==Vector3.RIGHT)
		if red and travel>-10.0 and travel<-4.0:
			blocked = true
		if not blocked:
			travel += float(entry.speed)*delta
		if travel>73:
			travel = -73.0
		entry.travel = travel
		car.position = entry.offset+axis*travel
	for entry in pedestrians:
		var p: Node3D = entry.node
		var z: float = entry.z
		var direction: float = entry.dir
		z += direction*float(entry.speed)*delta
		if absf(z)>70:
			direction *= -1
			z = clampf(z,-70,70)
		entry.z = z
		entry.dir = direction
		p.position.z = z
		p.rotation.y = PI if direction>0 else 0.0
		for i in range(2):
			entry.legs[i].rotation.x = sin(elapsed*7.5)*0.55*(-1 if i==0 else 1)
