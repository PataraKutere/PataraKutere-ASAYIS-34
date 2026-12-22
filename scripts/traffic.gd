extends Node3D
## Small deterministic city population, with capped actors and route-based traffic.
const Route = preload("res://scripts/road_route.gd")
var blockers: Array[Node3D] = []
var routes: Array = []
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
	# Two independently circulating lanes; no wrapping world coordinates.
	for side in [1.0,-1.0]:
		var route = Route.new()
		var corners := [Vector3(side*3.2,0,-76.8),Vector3(side*3.2,0,76.8),Vector3(side*76.8,0,76.8),Vector3(side*76.8,0,-76.8)]
		if side>0:
			corners.reverse()
		route.build(corners)
		routes.append(route)
	for i in range(10):
		var route = routes[i%2]
		var progress: float = route.length*float(i/2)/5.0+18.0
		var car: Node3D = d.make_car(Vector3.ZERO,[Color("#d3d2ca"),Color("#6a829b"),Color("#824d4c"),Color("#b3a473")][i%4])
		car.transform=route.pose(progress)
		cars.append({"node":car,"route":route,"progress":progress,"speed":0.0,"cruise":6.0+float(i%3)})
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
	for entry in cars:
		tick_vehicle(entry,delta,float(entry.cruise))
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

func _clearance(actor: Node3D, position: Vector3, direction: Vector3) -> float:
	var best := 14.0
	for other in cars:
		var n: Node3D = other.node
		if n!=actor:
			best=minf(best,_gap(n,position,direction,4.6))
	for n in blockers:
		if n!=actor and n.visible:
			best=minf(best,_gap(n,position,direction,4.6))
	best=minf(best,_gap(player,position,direction,2.65,1.4))
	best=minf(best,_gap(bike,position,direction,3.45,1.6))
	return best

func _gap(other: Node3D, position: Vector3, direction: Vector3, minimum: float, lateral: float = 2.05) -> float:
	var offset := other.global_position-position
	offset.y=0
	var ahead := offset.dot(direction)
	if ahead< -0.4 or ahead>15.0:
		return 14.0
	var across := (offset-direction*ahead).length()
	if across<lateral:
		return maxf(0.0,ahead-minimum)
	return 14.0

func _safe(actor: Node3D, position: Vector3, proposed_basis: Basis = Basis.IDENTITY, use_proposed: bool = false) -> bool:
	var heading := proposed_basis if use_proposed else actor.global_basis
	for other in cars:
		var n: Node3D = other.node
		if n!=actor and not _vehicle_clear(actor,n,position,heading):
			return false
	for n in blockers:
		if n!=actor and n.visible and not _vehicle_clear(actor,n,position,heading):
			return false
	if not _actor_clear(actor,player,position,heading,0.43,0.43):
		return false
	if not _actor_clear(actor,bike,position,heading,0.49,1.28):
		return false
	return true

func _actor_clear(actor: Node3D, other: Node3D, position: Vector3, heading: Basis, half_width: float, half_length: float) -> bool:
	var offset:=Vector2(other.global_position.x-position.x,other.global_position.z-position.z)
	var ax:=Vector2(heading.x.x,heading.x.z).normalized()
	var az:=Vector2(heading.z.x,heading.z.z).normalized()
	var bx:=Vector2(other.global_basis.x.x,other.global_basis.x.z).normalized()
	var bz:=Vector2(other.global_basis.z.x,other.global_basis.z.z).normalized()
	for axis in [ax,az,bx,bz]:
		var extent: float=1.0*absf(axis.dot(ax))+2.15*absf(axis.dot(az))+half_width*absf(axis.dot(bx))+half_length*absf(axis.dot(bz))
		if absf(offset.dot(axis))>=extent:
			return true
	var old:=Vector2(other.global_position.x-actor.global_position.x,other.global_position.z-actor.global_position.z)
	return old.length()<offset.length() and old.length()<1.2

func tick_vehicle(entry: Dictionary, delta: float, cruise: float) -> void:
	var actor: Node3D = entry.node
	var route = entry.route
	var remaining := minf(delta,0.5)
	while remaining>0.0001:
		var dt := minf(remaining,0.05)
		remaining -= dt
		var current: float = entry.progress
		var pose: Transform3D = route.pose(current)
		var forward: Vector3 = -pose.basis.z
		var gap := _clearance(actor,pose.origin,forward)
		var desired := minf(cruise,sqrt(2.0*7.0*gap))
		var ahead: Transform3D = route.pose(current+5)
		if forward.dot(-ahead.basis.z)<0.94:
			desired=minf(desired,4.0)
		entry.speed=move_toward(float(entry.speed),desired,(3.0 if desired>entry.speed else 9.0)*dt)
		var step := minf(float(entry.speed)*dt,gap)
		var new_pose: Transform3D = route.pose(current+step)
		if step>0.0001 and _safe(actor,new_pose.origin,new_pose.basis,true):
			entry.progress=fposmod(current+step,route.length)
			actor.transform=new_pose
		elif step>0.0001:
			entry.speed=0.0

func spawn_clear(actor: Node3D,p: Vector3) -> bool:
	for other in cars:
		if other.node!=actor and other.node.position.distance_to(p)<4.7:
			return false
	for n in blockers:
		if n!=actor and n.visible and n.position.distance_to(p)<4.7:
			return false
	return player.position.distance_to(p)>3.5 and bike.position.distance_to(p)>3.5

# Oriented footprints prevent false blocks in the adjacent checkpoint bay.
# Use SAT for vehicle separation, with a small margin around the collision body.
func _vehicle_clear(actor: Node3D, other: Node3D, position: Vector3, heading: Basis) -> bool:
	var offset := Vector2(other.global_position.x-position.x,other.global_position.z-position.z)
	if offset.length_squared()>24.0:
		return true
	var ax := Vector2(heading.x.x,heading.x.z).normalized()
	var az := Vector2(heading.z.x,heading.z.z).normalized()
	var bx := Vector2(other.global_basis.x.x,other.global_basis.x.z).normalized()
	var bz := Vector2(other.global_basis.z.x,other.global_basis.z.z).normalized()
	for axis in [ax,az,bx,bz]:
		var r: float = 1.00*(absf(axis.dot(ax))+absf(axis.dot(bx)))+2.15*(absf(axis.dot(az))+absf(axis.dot(bz)))
		if absf(offset.dot(axis))>=r:
			return true
	# Do not move through an overlap; only permit escape from an existing overlap.
	var old := Vector2(other.global_position.x-actor.global_position.x,other.global_position.z-actor.global_position.z)
	return old.length()<offset.length() and old.length()<1.8
