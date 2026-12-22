extends Node3D
## Original lightweight procedural district, shared meshes and materials.
var materials: Dictionary = {}
var box_mesh := BoxMesh.new()
var sphere_mesh := SphereMesh.new()
var cylinder_mesh := CylinderMesh.new()
const STATION := Vector3(-12, 0, 8)
const CHECKPOINT := Vector3(0, 0, -42)

func _ready() -> void:
	box_mesh.size = Vector3.ONE
	sphere_mesh.radial_segments = 12
	sphere_mesh.rings = 6
	cylinder_mesh.radial_segments = 12
	cylinder_mesh.rings = 1

func mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.83
		materials[key] = m
	return materials[key]

func piece(parent: Node3D, p: Vector3, size: Vector3, color: Color, kind := "box") -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = box_mesh if kind == "box" else (cylinder_mesh if kind == "cylinder" else sphere_mesh)
	mesh.material_override = mat(color)
	parent.add_child(mesh)
	mesh.position = p
	mesh.scale = size
	return mesh

func solid(p: Vector3, size: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	add_child(body)
	body.position = p
	piece(body, Vector3.ZERO, size, color)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	return body

func sign_at(p: Vector3, value: String, color := Color.WHITE) -> void:
	var sign := Label3D.new()
	sign.text = value
	sign.font_size = 42
	sign.pixel_size = 0.012
	sign.modulate = color
	sign.outline_size = 6
	add_child(sign)
	sign.position = p
	sign.rotation.y = PI

func build() -> void:
	var sunlight := DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-53, -28, 0)
	sunlight.light_energy = 1.15
	sunlight.shadow_enabled = true
	sunlight.directional_shadow_max_distance = 75.0
	add_child(sunlight)
	var env := WorldEnvironment.new()
	var resource := Environment.new()
	resource.background_mode = Environment.BG_COLOR
	resource.background_color = Color("#a1c6dd")
	resource.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	resource.ambient_light_color = Color("#cad6e2")
	resource.ambient_light_energy = 0.7
	env.environment = resource
	add_child(env)
	solid(Vector3(0,-0.3,0), Vector3(164,0.6,164), Color("#839078"))
	for side in [-1,1]:
		piece(self, Vector3(side*8,0.055,0), Vector3(2.1,0.11,155), Color("#b9b7ad"))
		piece(self, Vector3(0,0.055,side*8), Vector3(155,0.11,2.1), Color("#b9b7ad"))
	piece(self, Vector3(0,0.008,0), Vector3(13.8,0.016,156), Color("#42474b"))
	piece(self, Vector3(0,0.012,0), Vector3(156,0.016,13.8), Color("#42474b"))
	for i in range(-12,13):
		if abs(i) > 1:
			piece(self, Vector3(0,0.025,i*6), Vector3(0.14,0.018,2.8), Color("#eadfc7"))
			piece(self, Vector3(i*6,0.025,0), Vector3(2.8,0.018,0.14), Color("#eadfc7"))
	for ix in range(-3,4):
		for iz in range(-3,4):
			if ix == 0 or iz == 0 or (ix == -1 and iz == 1):
				continue
			var height := 6.0 + float((abs(ix*3+iz*7)%4)*2)
			var center := Vector3(ix*20.0,height/2.0,iz*20.0)
			var shade := Color("#a9a293") if (ix+iz)%2==0 else Color("#bdada0")
			solid(center,Vector3(11,height,11),shade)
			piece(self,center+Vector3(0,height/2.0+0.18,0),Vector3(11.4,0.36,11.4),Color("#4e5153"))
			# Road-facing facade: window bands, balcony rail and shop fronts.
			var face := -signf(float(ix))
			for floor_index in range(int(height/2.0)):
				piece(self,Vector3(center.x+face*5.52,1.4+floor_index*2.0,center.z),Vector3(0.07,0.9,8.4),Color("#3d5867"))
				piece(self,Vector3(center.x+face*5.57,0.9+floor_index*2.0,center.z),Vector3(0.35,0.12,9.1),Color("#d1cbc0"))
	# Station building with service bay and an accessible forecourt.
	solid(Vector3(-21,3.4,15),Vector3(16,6.8,12),Color("#637581"))
	piece(self,Vector3(-21,6.98,15),Vector3(16.4,0.36,12.4),Color("#323f46"))
	piece(self,Vector3(-21,2.0,8.95),Vector3(7,2.8,0.07),Color("#243746"))
	piece(self,Vector3(-21,4.8,8.83),Vector3(15,0.9,0.16),Color("#263942"))
	sign_at(Vector3(-21,4.8,8.72),"ASAYİŞ 34 | MERKEZ")
	piece(self,Vector3(-13,0.035,9.8),Vector3(10,0.07,10),Color("#aaa9a2"))
	for i in range(4):
		piece(self,Vector3(-16+i*2.2,0.08,12.5),Vector3(0.12,0.03,4.2),Color.WHITE)
	for z in [-62,-34,-7,24,51]:
		for side in [-1,1]:
			piece(self,Vector3(side*10,1.2,z),Vector3(0.24,2.4,0.24),Color("#795b47"),"cylinder")
			piece(self,Vector3(side*10,3.9,z),Vector3(3.1,3.1,3.1),Color("#60805b"),"sphere")
			piece(self,Vector3(side*7.9,2.9,z+4),Vector3(0.14,5.8,0.14),Color("#717477"),"cylinder")
			piece(self,Vector3(side*7.5,5.7,z+4),Vector3(0.85,0.17,0.35),Color("#e5ded0"))
	for side in [-1,1]:
		for k in range(7):
			piece(self,Vector3(-5.4+k*1.8,0.027,side*10.5),Vector3(0.9,0.02,2.2),Color("#d9d9d0"))
		for z in [-49,-18,18,49]:
			piece(self,Vector3(side*8.5,0.4,z),Vector3(0.55,0.8,0.65),Color("#536d66"))
	for side in [-1,1]:
		solid(Vector3(side*82,1,0),Vector3(0.4,2,164),Color("#929b91"))
		solid(Vector3(0,1,side*82),Vector3(164,2,0.4),Color("#929b91"))

func batch_static_geometry() -> void:
	# One instanced draw per material/shape group for the fixed district.
	var groups: Dictionary = {}
	var fixed: Array[MeshInstance3D] = []
	for child in get_children():
		if child is MeshInstance3D:
			fixed.append(child)
		elif child is StaticBody3D:
			for part in child.get_children():
				if part is MeshInstance3D:
					fixed.append(part)
	for part in fixed:
		var key := "%s:%s" % [part.mesh.get_instance_id(),part.material_override.get_instance_id()]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(part)
	for group in groups.values():
		if group.size()<2:
			continue
		var first: MeshInstance3D = group[0]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = first.mesh
		mm.instance_count = group.size()
		for index in range(group.size()):
			mm.set_instance_transform(index,global_transform.affine_inverse()*group[index].global_transform)
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = mm
		batch.material_override = first.material_override
		add_child(batch)
		for part in group:
			part.hide()
			part.queue_free()

func make_car(pos: Vector3, shade: Color) -> Node3D:
	var car := Node3D.new()
	add_child(car)
	car.position = pos
	piece(car,Vector3(0,0.62,0),Vector3(1.85,0.72,4.15),shade).name = "BodyPaint"
	piece(car,Vector3(0,1.17,-0.25),Vector3(1.65,0.58,2.15),Color("#33444e"))
	piece(car,Vector3(0,1.48,-0.25),Vector3(1.7,0.10,2.1),shade)
	for z in [-1.35,1.35]:
		for x in [-0.91,0.91]:
			var wheel := piece(car,Vector3(x,0.36,z),Vector3(0.72,0.27,0.72),Color("#202326"),"cylinder")
			wheel.rotation.z = PI/2
	for x in [-0.66,0.66]:
		piece(car,Vector3(x,0.72,-2.08),Vector3(0.45,0.18,0.04),Color("#f2e6ca"))
		piece(car,Vector3(x,0.72,2.08),Vector3(0.45,0.18,0.04),Color("#dd4942"))
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	car.add_child(body)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.85,1.50,4.15)
	col.shape = shape
	col.position.y = 0.76
	body.add_child(col)
	# Additional original vehicle trim: grille, mirrors, bumpers, plates and wheel hubs.
	piece(car,Vector3(0,0.46,-2.08),Vector3(1.65,0.20,0.10),Color("#273139"))
	piece(car,Vector3(0,0.46,2.08),Vector3(1.65,0.20,0.10),Color("#273139"))
	piece(car,Vector3(0,0.61,2.15),Vector3(0.52,0.16,0.04),Color("#e5e7e3"))
	for x in [-1.01,1.01]:
		piece(car,Vector3(x,1.14,-0.75),Vector3(0.23,0.17,0.32),shade)
	return car

func add_trunk(car: Node3D) -> Dictionary:
	var tray := Node3D.new()
	car.add_child(tray)
	tray.position = Vector3(0,1.0,1.35)
	piece(tray,Vector3(0,0,0),Vector3(1.52,0.07,1.0),Color("#242b31"))
	for x in [-0.75,0.75]:
		piece(tray,Vector3(x,0.11,0),Vector3(0.09,0.22,1.0),Color("#39444a"))
	var lid := Node3D.new()
	tray.add_child(lid)
	lid.position = Vector3(0,0.23,-0.5)
	piece(lid,Vector3(0,0,0.50),Vector3(1.62,0.10,1.04),Color("#465d70"))
	var cargo := piece(tray,Vector3(0,0.18,0.12),Vector3(0.64,0.28,0.62),Color("#92775e"))
	cargo.hide()
	return {"lid":lid,"cargo":cargo}


func add_cabin(car: Node3D) -> Dictionary:
	var cabin := Node3D.new()
	car.add_child(cabin)
	cabin.position = Vector3(0.75,0.97,-0.25)
	var door := Node3D.new()
	cabin.add_child(door)
	door.position = Vector3(0.25,-0.25,-0.78)
	piece(door,Vector3(0,0,0.63),Vector3(0.10,0.58,1.28),Color("#404d59"))
	piece(door,Vector3(0,0.04,0.85),Vector3(0.12,0.09,0.28),Color("#b3b3b3"))
	var dash := piece(cabin,Vector3(0.20,0.18,-0.75),Vector3(0.51,0.19,0.41),Color("#725c52"))
	var seat := piece(cabin,Vector3(0.24,0.13,0.37),Vector3(0.43,0.25,0.43),Color("#897969"))
	dash.hide()
	seat.hide()
	return {"door":door,"dash":dash,"seat":seat}

func make_incident_props(parent: Node3D) -> Dictionary:
	var site := Node3D.new()
	parent.add_child(site)
	piece(site,Vector3(0,0.05,0),Vector3(6,0.1,5),Color("#65777b"))
	piece(site,Vector3(0,1.4,2.4),Vector3(6,2.8,0.35),Color("#63747e"))
	piece(site,Vector3(0,2.9,0),Vector3(6.3,0.30,5.2),Color("#34444d"))
	var evidence: Array[Node3D] = []
	for i in range(3):
		var n := Node3D.new()
		site.add_child(n)
		n.position = Vector3(-1.8+1.8*i,0.6,0.4)
		piece(n,Vector3.ZERO,Vector3(0.8,0.7,0.65),Color("#aa8454"))
		var tag := Label3D.new()
		n.add_child(tag)
		tag.text = "DELİL %d"%(i+1)
		tag.position.y = 0.75
		tag.font_size = 38
		tag.pixel_size = 0.012
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.modulate = Color("#f9d686")
		evidence.append(n)
	site.hide()
	return {"site":site,"evidence":evidence}
