extends Node3D
## ASAYIS 34: native 3D mobile-first first playable sandbox.
## Touch: left region drag = virtual joystick, right region drag = look.
## Action button interacts with motorcycle and checkpoint.

const SPEED := 6.0
const BIKE_SPEED := 17.0
const LOOK_SENSITIVITY := 0.004
const SAVE_FILE := "user://asayis34_save.json"
var player: CharacterBody3D
var camera: Camera3D
var bike: Node3D
var checkpoint: Node3D
var player_visual: Node3D
var hud: CanvasLayer
var task_label: Label
var info_label: Label
var fps_label: Label
var action_button: Button
var mission_state := 0
var xp := 0
var riding := false
var cam_yaw := 0.0
var cam_pitch := -0.16
var touch_move_id := -1
var touch_look_id := -1
var move_origin := Vector2.ZERO
var movement := Vector2.ZERO

func _ready() -> void:
	_load()
	_build_world()
	_build_hud()
	_update_task()

func _make_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, collision := false) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	parent.add_child(holder)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material_override = mat
	holder.add_child(mesh)
	if collision:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		holder.add_child(body)
		body.add_child(col)
	return holder

func _build_world() -> void:
	var sunlight := DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-55, -25, 0)
	sunlight.light_energy = 1.3
	add_child(sunlight)
	var env := WorldEnvironment.new()
	var resource := Environment.new()
	resource.background_mode = Environment.BG_COLOR
	resource.background_color = Color("#8cb8d4")
	resource.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	resource.ambient_light_color = Color("#b5c8d4")
	resource.ambient_light_energy = 0.7
	env.environment = resource
	add_child(env)
	_make_box(self, Vector3(0, -0.16, 0), Vector3(160, 0.3, 160), Color("#7c9177"), true)
	_make_box(self, Vector3(0, 0.005, 0), Vector3(14, 0.05, 150), Color("#343944"))
	_make_box(self, Vector3(0, 0.01, 0), Vector3(150, 0.05, 13), Color("#343944"))
	for i in range(-6, 7):
		if i != 0:
			_make_box(self, Vector3(0, 0.04, i * 10), Vector3(0.2, 0.02, 4), Color("#e5d6aa"))
			_make_box(self, Vector3(i * 10, 0.04, 0), Vector3(4, 0.02, 0.2), Color("#e5d6aa"))
	for ix in range(-3, 4):
		for iz in range(-3, 4):
			if ix == 0 or iz == 0:
				continue
			var height := 7.0 + float((abs(ix * 3 + iz * 7) % 5) * 2)
			var x := ix * 19.0
			var z := iz * 19.0
			_make_box(self, Vector3(x, height / 2.0, z), Vector3(12, height, 12), Color("#8b8e91") if (ix+iz)%2==0 else Color("#bea990"), true)
			_make_box(self, Vector3(x, height + 0.3, z), Vector3(12.6, 0.6, 12.6), Color("#4d4e55"))
	_make_box(self, Vector3(-21, 4, -20), Vector3(16, 8, 12), Color("#586b76"), true)
	_make_box(self, Vector3(-21, 8.4, -20), Vector3(17, 0.8, 13), Color("#ad3a38"))
	player = CharacterBody3D.new()
	player.position = Vector3(1, 1.3, 5)
	add_child(player)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.75
	var col := CollisionShape3D.new()
	col.shape = shape
	player.add_child(col)
	player_visual = _make_box(player, Vector3(0, 0, 0), Vector3(0.65, 1.65, 0.4), Color("#202b39"))
	_make_box(player_visual, Vector3(0, 1.05, 0), Vector3(0.48, 0.45, 0.48), Color("#e4e4e4"))
	camera = Camera3D.new()
	camera.current = true
	add_child(camera)
	bike = Node3D.new()
	bike.position = Vector3(5, 0.8, -2)
	add_child(bike)
	_make_box(bike, Vector3(0, 0.15, 0), Vector3(0.85, 0.55, 2.3), Color("#18212d"))
	_make_box(bike, Vector3(0, 0.65, -0.35), Vector3(0.7, 0.15, 0.9), Color("#9b282d"))
	for z in [-0.85, 0.85]:
		_make_box(bike, Vector3(0, -0.18, z), Vector3(0.22, 0.9, 0.9), Color("#11131a"))
	checkpoint = _make_box(self, Vector3(0, 0.7, -22), Vector3(2.7, 1.4, 1.0), Color("#ca6f33"))
	_make_box(self, Vector3(3.5, 0.5, -21), Vector3(4.0, 1.0, 1.8), Color("#4a5966"))

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var ui := Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(ui)
	var top := PanelContainer.new()
	top.position = Vector2(12, 12)
	top.custom_minimum_size = Vector2(390, 94)
	ui.add_child(top)
	var top_col := VBoxContainer.new()
	top.add_child(top_col)
	var heading := Label.new()
	heading.text = "ASAYİŞ 34 | MOTORİZE EKİP"
	top_col.add_child(heading)
	task_label = Label.new()
	top_col.add_child(task_label)
	info_label = Label.new()
	top_col.add_child(info_label)
	var foot := HBoxContainer.new()
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	foot.position = Vector2(-285, -85)
	foot.custom_minimum_size = Vector2(270, 70)
	ui.add_child(foot)
	action_button = Button.new()
	action_button.text = "ETKİLEŞİM"
	action_button.custom_minimum_size = Vector2(145, 68)
	action_button.pressed.connect(_interact)
	foot.add_child(action_button)
	var reset := Button.new()
	reset.text = "GÖREV"
	reset.custom_minimum_size = Vector2(100, 68)
	reset.pressed.connect(_new_mission)
	foot.add_child(reset)
	fps_label = Label.new()
	fps_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	fps_label.position = Vector2(-120, 14)
	ui.add_child(fps_label)

func _physics_process(delta: float) -> void:
	if player == null:
		return
	var keys := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var stick := movement
	if stick.length() < 0.08:
		stick = keys
	var move_dir := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, cam_yaw)
	if riding:
		bike.position += move_dir * BIKE_SPEED * delta
		player.position = bike.position + Vector3(0, 1.0, 0)
		if move_dir.length_squared() > 0.01:
			bike.rotation.y = atan2(-move_dir.x, -move_dir.z)
	else:
		player.velocity.x = move_dir.x * SPEED
		player.velocity.z = move_dir.z * SPEED
		player.velocity.y -= 18.0 * delta
		player.move_and_slide()
		if move_dir.length_squared() > 0.01:
			player_visual.rotation.y = atan2(-move_dir.x, -move_dir.z) - player.rotation.y
	var target := player.global_position + Vector3(0, 1.3, 0)
	var distance := 7.2 if riding else 5.2
	var offset := Vector3(sin(cam_yaw)*cos(cam_pitch), -sin(cam_pitch)+0.22, cos(cam_yaw)*cos(cam_pitch)) * distance
	camera.global_position = camera.global_position.lerp(target + offset, minf(1.0, delta * 9.0))
	camera.look_at(target, Vector3.UP)
	if fps_label:
		fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.44 and touch_move_id < 0:
				touch_move_id = event.index
				move_origin = event.position
			elif touch_look_id < 0:
				touch_look_id = event.index
		else:
			if event.index == touch_move_id:
				touch_move_id = -1
				movement = Vector2.ZERO
			if event.index == touch_look_id:
				touch_look_id = -1
	elif event is InputEventScreenDrag:
		if event.index == touch_move_id:
			movement = (event.position - move_origin).limit_length(95.0) / 95.0
		elif event.index == touch_look_id:
			cam_yaw -= event.relative.x * LOOK_SENSITIVITY
			cam_pitch = clampf(cam_pitch + event.relative.y * LOOK_SENSITIVITY, -0.48, 0.46)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		cam_yaw -= event.relative.x * LOOK_SENSITIVITY
		cam_pitch = clampf(cam_pitch + event.relative.y * LOOK_SENSITIVITY, -0.48, 0.46)
	elif event.is_action_pressed("ui_accept"):
		_interact()

func _interact() -> void:
	if riding:
		riding = false
		player.position = bike.position + Vector3(1.5, 1.3, 0)
		info_label.text = "Motosikletten indin."
	elif player.global_position.distance_to(bike.global_position) < 4.0:
		riding = true
		info_label.text = "Motorize devriye aktif."
	elif player.global_position.distance_to(checkpoint.global_position) < 5.0:
		if mission_state == 0:
			mission_state = 1
			xp += 150
			info_label.text = "Kontrol noktası kuruldu. +150 XP"
		elif mission_state == 1:
			mission_state = 2
			xp += 200
			info_label.text = "Devriye tamamlandı. +200 XP"
		_save()
		_update_task()
	else:
		info_label.text = "Etkileşim için motosiklete veya kontrol noktasına yaklaş."

func _new_mission() -> void:
	mission_state = 0
	_update_task()
	_save()

func _update_task() -> void:
	if task_label:
		var tasks := ["GÖREV: Kontrol noktasına git (-22 m)", "GÖREV: Kontrolü tamamla", "GÖREV TAMAMLANDI!"]
		task_label.text = tasks[mini(mission_state, tasks.size()-1)]
	if info_label:
		info_label.text = "Deneyim: %d XP | W/A/S/D veya sol dokunmatik alan" % xp

func _save() -> void:
	var file := FileAccess.open(SAVE_FILE, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"xp": xp, "mission": mission_state}))

func _load() -> void:
	if not FileAccess.file_exists(SAVE_FILE):
		return
	var file := FileAccess.open(SAVE_FILE, FileAccess.READ)
	if not file:
		return
	var data = JSON.parse_string(file.get_as_text())
	if data is Dictionary:
		xp = int(data.get("xp", 0))
		mission_state = int(data.get("mission", 0))
