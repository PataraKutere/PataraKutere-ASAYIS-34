extends Node3D
const District = preload("res://scripts/district.gd")
const Bike = preload("res://scripts/bike.gd")
const Mission = preload("res://scripts/mission.gd")
const SAVE_FILE := "user://asayis34_save.json"
const SPEED := 5.2
var district: Node3D
var player: CharacterBody3D
var bike: CharacterBody3D
var camera: Camera3D
var player_visual: Node3D
var limbs: Array[Node3D] = []
var car: Node3D
var marker: Label3D
var mission = Mission.new()
var riding := false
var first_person := false
var cam_yaw := 0.0
var cam_pitch := -0.22
var touch_move_id := -1
var touch_look_id := -1
var move_origin := Vector2.ZERO
var movement := Vector2.ZERO
var root_ui: Control
var mission_label: Label
var info_label: Label
var speed_label: Label
var fps_label: Label
var action_button: Button
var siren_button: Button
var inspection: PanelContainer
var case_label: Label
var records_label: Label
var item_label: Label
var report_button: Button
var release_button: Button
var joystick: Control
var joystick_knob: Panel
var status := "Merkeze yaklaş ve vardiya al."
var camera_snap := true
var test_mode := false
var menu: PanelContainer
var camera_button: Button
var pause_button: Button
var touch_buttons: Array[Button] = []
var last_marker_distance := -1

func _ready() -> void:
	test_mode = OS.get_cmdline_user_args().has("--self-test")
	if not test_mode:
		_load()
	_register_keys()
	_build_world()
	_build_hud()
	_refresh_hud()
	menu.visible = not test_mode

func _register_keys() -> void:
	for entry in [["move_left",KEY_A,KEY_LEFT],["move_right",KEY_D,KEY_RIGHT],["move_up",KEY_W,KEY_UP],["move_down",KEY_S,KEY_DOWN]]:
		InputMap.add_action(entry[0])
		for key in [entry[1],entry[2]]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(entry[0],event)

func _build_world() -> void:
	district = District.new()
	add_child(district)
	district.build()
	district.batch_static_geometry()
	bike = Bike.new()
	add_child(bike)
	bike.position = Vector3(-9.5,0.2,7.8)
	bike.build(district)
	player = CharacterBody3D.new()
	add_child(player)
	player.position = District.STATION+Vector3(0,1.1,1.8)
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.75
	col.shape = shape
	player.add_child(col)
	player_visual = Node3D.new()
	player.add_child(player_visual)
	var uniform := Color("#293440")
	district.piece(player_visual,Vector3(0,0.21,0),Vector3(0.61,0.65,0.32),uniform)
	district.piece(player_visual,Vector3(0,0.40,0.02),Vector3(0.65,0.10,0.36),Color("#bc3b42"))
	district.piece(player_visual,Vector3(0,0.70,0),Vector3(0.43,0.46,0.43),Color("#d6dbe0"),"sphere")
	district.piece(player_visual,Vector3(0,0.70,-0.16),Vector3(0.37,0.16,0.14),Color("#222c35"))
	district.piece(player_visual,Vector3(0,-0.17,0),Vector3(0.61,0.12,0.34),Color("#181e23"))
	for x in [-0.4,0.4]:
		var arm := Node3D.new()
		player_visual.add_child(arm)
		arm.position = Vector3(x,0.30,0)
		district.piece(arm,Vector3(0,-0.24,0),Vector3(0.17,0.52,0.18),uniform)
		limbs.append(arm)
	for x in [-0.17,0.17]:
		var leg := Node3D.new()
		player_visual.add_child(leg)
		leg.position = Vector3(x,-0.20,0)
		district.piece(leg,Vector3(0,-0.27,0),Vector3(0.22,0.54,0.22),uniform)
		district.piece(leg,Vector3(0,-0.58,-0.05),Vector3(0.24,0.18,0.32),Color("#181c21"))
		limbs.append(leg)
	camera = Camera3D.new()
	camera.fov = 72.0
	camera.current = true
	add_child(camera)
	car = district.make_car(District.CHECKPOINT+Vector3(3.2,0,0),Color("#536d86"))
	for x in [-5.5,-3.2,0.8,5.7]:
		district.piece(district,District.CHECKPOINT+Vector3(x,0.25,3.5),Vector3(0.35,0.5,0.35),Color("#e78738"),"cylinder")
		district.piece(district,District.CHECKPOINT+Vector3(x,0.32,3.5),Vector3(0.37,0.1,0.37),Color.WHITE,"cylinder")
	marker = Label3D.new()
	marker.font_size = 48
	marker.pixel_size = 0.016
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true
	marker.modulate = Color("#f5ce76")
	add_child(marker)
	for p in [Vector3(-4.3,0,28),Vector3(4.4,0,-65),Vector3(39,0,4.5)]:
		district.make_car(p,Color("#8c8e8b"))

func _panel_style(color: Color, radius := 12) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(12)
	return box

func _button(label: String, callback: Callable, minimum := Vector2(126,58)) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = minimum
	b.add_theme_font_size_override("font_size",20)
	b.add_theme_stylebox_override("normal",_panel_style(Color("#263d4c"),10))
	b.add_theme_stylebox_override("pressed",_panel_style(Color("#4b7082"),10))
	b.add_theme_stylebox_override("hover",_panel_style(Color("#315364"),10))
	b.pressed.connect(callback)
	touch_buttons.append(b)
	return b

func _label(parent: Node, value: String, size := 20, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	root_ui = Control.new()
	canvas.add_child(root_ui)
	root_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := PanelContainer.new()
	root_ui.add_child(top)
	top.position = Vector2(16,14)
	top.custom_minimum_size = Vector2(460,116)
	top.add_theme_stylebox_override("panel",_panel_style(Color(0.05,0.09,0.13,0.92)))
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	top.add_child(column)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(column,"ASAYİŞ 34  /  MERKEZ",21,Color("#9dd4ec"))
	mission_label = _label(column,"",21)
	info_label = _label(column,"",17,Color("#d8e0ea"))
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.custom_minimum_size.x = 440
	var telemetry := VBoxContainer.new()
	root_ui.add_child(telemetry)
	telemetry.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	telemetry.offset_left = -188
	telemetry.offset_right = -16
	telemetry.offset_top = 16
	telemetry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_label = _label(telemetry,"",16)
	speed_label = _label(telemetry,"",24)
	var controls := VBoxContainer.new()
	root_ui.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	controls.offset_left = -300
	controls.offset_right = -16
	controls.offset_top = -154
	controls.offset_bottom = -16
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action_button = _button("ETKİLEŞİM",_interact,Vector2(280,65))
	controls.add_child(action_button)
	var secondary := HBoxContainer.new()
	controls.add_child(secondary)
	secondary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camera_button = _button("KAMERA",_toggle_camera)
	secondary.add_child(camera_button)
	siren_button = _button("İKAZ",_toggle_siren)
	secondary.add_child(siren_button)
	joystick = Control.new()
	root_ui.add_child(joystick)
	joystick.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 45
	joystick.offset_top = -184
	joystick.offset_right = 209
	joystick.offset_bottom = -20
	joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var outer := Panel.new()
	joystick.add_child(outer)
	outer.size = Vector2(164,164)
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_theme_stylebox_override("panel",_panel_style(Color(0.05,0.1,0.16,0.58),82))
	joystick_knob = Panel.new()
	joystick.add_child(joystick_knob)
	joystick_knob.size = Vector2(64,64)
	joystick_knob.position = Vector2(50,50)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_knob.add_theme_stylebox_override("panel",_panel_style(Color(0.6,0.76,0.86,0.74),32))
	inspection = PanelContainer.new()
	root_ui.add_child(inspection)
	inspection.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	inspection.offset_left = -260
	inspection.offset_top = -218
	inspection.offset_right = 260
	inspection.offset_bottom = 218
	inspection.add_theme_stylebox_override("panel",_panel_style(Color("#172731"),17))
	var details := VBoxContainer.new()
	inspection.add_child(details)
	details.add_theme_constant_override("separation",10)
	_label(details,"KONTROL RAPORU",25,Color("#9dd4ec"))
	case_label = _label(details,"",22)
	details.add_child(_button("Kayıt sorgula",_query_record,Vector2(480,54)))
	records_label = _label(details,"",19)
	details.add_child(_button("Eşyayı incele",_query_item,Vector2(480,54)))
	item_label = _label(details,"",19)
	item_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_label.custom_minimum_size.x = 480
	var choices := HBoxContainer.new()
	details.add_child(choices)
	release_button = _button("Kontrolü bitir",func(): _decision(false),Vector2(232,64))
	report_button = _button("Merkeze bildir",func(): _decision(true),Vector2(232,64))
	choices.add_child(release_button)
	choices.add_child(report_button)
	details.add_child(_button("Kapat",_close_inspection,Vector2(480,48)))
	inspection.hide()
	pause_button = _button("MENÜ",_show_menu,Vector2(120,48))
	root_ui.add_child(pause_button)
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause_button.offset_left = -145
	pause_button.offset_right = -15
	pause_button.offset_top = 89
	pause_button.offset_bottom = 141
	menu = PanelContainer.new()
	root_ui.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	menu.offset_left = 70
	menu.offset_right = 565
	menu.offset_top = -218
	menu.offset_bottom = 218
	menu.add_theme_stylebox_override("panel",_panel_style(Color(0.04,0.08,0.12,0.97),18))
	var menu_col := VBoxContainer.new()
	menu.add_child(menu_col)
	menu_col.add_theme_constant_override("separation",16)
	_label(menu_col,"ASAYİŞ 34",48,Color("#eef5fa"))
	_label(menu_col,"MOTORİZE DEVRİYE  /  0.2.0",20,Color("#9dd4ec"))
	_label(menu_col,"Tek oyunculu • Çevrimdışı",19)
	menu_col.add_child(_button("VARDİYAYA DEVAM ET",_hide_menu,Vector2(470,68)))
	menu_col.add_child(_button("KAMERA: FPS / TPS",_toggle_camera,Vector2(470,52)))
	menu_col.add_child(_button("FPS GÖSTERGESİ",_toggle_fps,Vector2(470,52)))
	var legal := _label(menu_col,"Kurgusal simülasyon. Kamu kurumlarıyla resmî bağlantısı yoktur.",17,Color("#b1bec8"))
	legal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legal.custom_minimum_size.x = 450

func _show_menu() -> void:
	movement = Vector2.ZERO
	touch_move_id = -1
	touch_look_id = -1
	menu.show()

func _hide_menu() -> void:
	menu.hide()

func _toggle_fps() -> void:
	fps_label.visible = not fps_label.visible

func _physics_process(delta: float) -> void:
	if player == null:
		return
	var keys := Input.get_vector("move_left","move_right","move_up","move_down")
	var stick := movement if movement.length()>0.07 else keys
	if inspection.visible or menu.visible:
		stick = Vector2.ZERO
	if riding:
		bike.drive(stick,delta)
		player.global_position = bike.global_position+Vector3(0,1.1,0.25)
		player_visual.rotation.y = bike.rotation.y
		player_visual.rotation.z = bike.lean
		for limb in limbs:
			limb.rotation.x = -0.65
	else:
		bike.park(delta)
		var move_dir := Vector3(stick.x,0,stick.y).rotated(Vector3.UP,cam_yaw)
		player.velocity.x = move_toward(player.velocity.x,move_dir.x*SPEED,delta*28)
		player.velocity.z = move_toward(player.velocity.z,move_dir.z*SPEED,delta*28)
		player.velocity.y -= 18.0*delta
		player.move_and_slide()
		player_visual.rotation.z = 0
		if move_dir.length_squared()>0.02:
			player_visual.rotation.y = lerp_angle(player_visual.rotation.y,atan2(-move_dir.x,-move_dir.z),minf(1,delta*12))
		for i in range(limbs.size()):
			var amplitude := 0.6*minf(1,Vector2(player.velocity.x,player.velocity.z).length()/SPEED)
			limbs[i].rotation.x = sin(Time.get_ticks_msec()*0.014)*amplitude*(-1 if i%2==0 else 1)
	_update_camera(delta)
	_update_telemetry()
	joystick_knob.position = Vector2(50,50)+stick*48

func _update_camera(delta: float) -> void:
	var yaw: float = cam_yaw
	if riding:
		yaw = bike.rotation.y+cam_yaw
	var center := player.global_position+Vector3(0,0.6,0)
	var forward := Vector3(-sin(yaw)*cos(cam_pitch),sin(cam_pitch),-cos(yaw)*cos(cam_pitch))
	var desired := center-forward*(6.3 if riding else 4.5)+Vector3(0,0.9,0)
	if first_person:
		desired = center+forward*0.22
	else:
		var query := PhysicsRayQueryParameters3D.create(center,desired,1,[player.get_rid(),bike.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			desired = hit.position+hit.normal*0.25
	camera.global_position = desired if camera_snap else camera.global_position.lerp(desired,minf(1,delta*12))
	camera_snap = false
	camera.look_at(camera.global_position+forward if first_person else center,Vector3.UP)
	player_visual.visible = not first_person

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed:
			if event.index == touch_move_id:
				touch_move_id = -1
				movement = Vector2.ZERO
			if event.index == touch_look_id:
				touch_look_id = -1
			return
		# Direct touch routing permits a second finger to tap controls while steering.
		for b in touch_buttons:
			if not b.is_visible_in_tree() or b.disabled:
				continue
			if menu.visible and not menu.is_ancestor_of(b):
				continue
			if inspection.visible and not inspection.is_ancestor_of(b):
				continue
			if b.get_global_rect().has_point(event.position):
				b.pressed.emit()
				get_viewport().set_input_as_handled()
				return
		if inspection.visible or menu.visible:
			return
		var screen := get_viewport().get_visible_rect().size
		if event.position.x>screen.x-310 and event.position.y>screen.y-170:
			return
		if event.position.x<screen.x*0.44 and event.position.y>screen.y*0.36 and touch_move_id<0:
			touch_move_id = event.index
			move_origin = event.position
		elif event.position.y>150 and touch_look_id<0:
			touch_look_id = event.index
	elif event is InputEventScreenDrag:
		if event.index == touch_move_id:
			movement = (event.position-move_origin).limit_length(90)/90.0
		elif event.index == touch_look_id:
			_look(event.relative)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_look(event.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			if menu.visible:
				_hide_menu()
			else:
				_show_menu()
			return
		if menu.visible:
			return
		if event.physical_keycode == KEY_E:
			_interact()
		elif event.physical_keycode == KEY_C:
			_toggle_camera()
		elif event.physical_keycode == KEY_H:
			_toggle_siren()

func _look(relative: Vector2) -> void:
	cam_yaw -= relative.x*0.004
	cam_pitch = clampf(cam_pitch-relative.y*0.004,-0.53,0.45)

func _toggle_camera() -> void:
	first_person = not first_person
	camera_snap = true

func _toggle_siren() -> void:
	bike.siren_on = not bike.siren_on
	siren_button.text = "İKAZ AÇIK" if bike.siren_on else "İKAZ"

func _near(p: Vector3, radius: float) -> bool:
	var d := player.global_position-p
	return Vector2(d.x,d.z).length()<radius

func _interact() -> void:
	if inspection.visible or menu.visible:
		return
	if riding:
		if absf(bike.speed)>1.2:
			status = "İnmek için motosikleti durdur."
		else:
			riding = false
			player.collision_layer = 1
			player.collision_mask = 1
			player.velocity = Vector3.ZERO
			player.global_position = bike.global_position+bike.global_basis.x*1.35+Vector3(0,1.0,0)
			cam_yaw = bike.rotation.y
			camera_snap = true
			status = "Yaya devriye."
	elif _near(District.STATION,4.2) and mission.phase in [Mission.Phase.STATION,Mission.Phase.DONE,Mission.Phase.RETURN]:
		if mission.phase == Mission.Phase.RETURN:
			mission.finish()
			status = "Vardiya tamamlandı! Rapor: %d puan. +100 XP" % mission.shift_score
			_save()
		else:
			mission.start()
			_save()
			status = "Merkez: Kuzey yolundaki kontrol noktasına git."
	elif _near(District.CHECKPOINT,6.8) and mission.phase in [Mission.Phase.TRAVEL,Mission.Phase.INSPECT]:
		if mission.phase == Mission.Phase.TRAVEL:
			mission.arrive()
			_save()
		_open_inspection()
	elif _near(bike.global_position,2.5):
		riding = true
		player.collision_layer = 0
		player.collision_mask = 0
		cam_yaw = 0
		camera_snap = true
		status = "Motorize devriye. İleri: gaz, geri: fren."
	else:
		status = "Merkeze, kontrol noktasına veya motosiklete yaklaş."
	_refresh_hud()

func _open_inspection() -> void:
	inspection.show()
	movement = Vector2.ZERO
	touch_move_id = -1
	touch_look_id = -1
	_update_case()

func _close_inspection() -> void:
	inspection.hide()

func _query_record() -> void:
	mission.checked_id = true
	_update_case()

func _query_item() -> void:
	mission.checked_item = true
	_update_case()

func _decision(report: bool) -> void:
	var result: Dictionary = mission.assess(report)
	status = result.message
	if result.ok:
		_save()
		if mission.phase == Mission.Phase.RETURN:
			inspection.hide()
			status += " Merkeze dön ve vardiyanı tamamla."
		else:
			_update_case()
	_refresh_hud()

func _update_case() -> void:
	var c: Dictionary = mission.current_case()
	var paints := [Color("#536d86"),Color("#8c3b36"),Color("#737c85"),Color("#d3d2cb"),Color("#334b43")]
	car.get_node("BodyPaint").material_override = district.mat(paints[(mission.case_index+mission.shifts)%paints.size()])
	case_label.text = "Araç %d/%d  •  %s  •  %s" % [mission.case_index+1,Mission.CASES.size(),c.plate,c.name]
	records_label.text = c.record if mission.checked_id else "Kayıt henüz sorgulanmadı."
	item_label.text = c.item if mission.checked_item else "Eşya henüz incelenmedi."
	report_button.disabled = not (mission.checked_id and mission.checked_item)
	release_button.disabled = report_button.disabled

func _refresh_hud() -> void:
	var tasks := ["VARDİYA AL","KONTROL NOKTASINA GİT","ARAÇLARI DEĞERLENDİR","MERKEZE DÖN","VARDİYA TAMAMLANDI"]
	mission_label.text = tasks[mission.phase]
	info_label.text = status
	var dest := District.CHECKPOINT if mission.phase in [Mission.Phase.TRAVEL,Mission.Phase.INSPECT] else District.STATION
	marker.position = dest+Vector3(0,3.5,0)
	last_marker_distance = -1

func _update_telemetry() -> void:
	var distance := int(Vector2(player.global_position.x-marker.position.x,player.global_position.z-marker.position.z).length())
	if last_marker_distance != distance:
		marker.text = "%s  %d m" % ["KONTROL" if mission.phase in [Mission.Phase.TRAVEL,Mission.Phase.INSPECT] else "MERKEZ",distance]
		last_marker_distance = distance
	fps_label.text = "%d FPS  |  XP %d" % [Engine.get_frames_per_second(),mission.xp]
	speed_label.text = "%03d km/sa" % int(absf(bike.speed)*3.6) if riding else "YAYA"
	if riding:
		action_button.text = "MOTORDAN İN"
	elif _near(District.STATION,4.2) and mission.phase in [Mission.Phase.STATION,Mission.Phase.DONE,Mission.Phase.RETURN]:
		action_button.text = "VARDİYA RAPORU" if mission.phase == Mission.Phase.RETURN else "VARDİYA AL"
	elif _near(District.CHECKPOINT,6.8) and mission.phase in [Mission.Phase.TRAVEL,Mission.Phase.INSPECT]:
		action_button.text = "ARAÇ KONTROLÜ"
	elif _near(bike.global_position,2.5):
		action_button.text = "MOTORA BİN"
	else:
		action_button.text = "ETKİLEŞİM"

func _save() -> void:
	if test_mode:
		return
	var f := FileAccess.open(SAVE_FILE,FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(mission.snapshot()))

func _load() -> void:
	if FileAccess.file_exists(SAVE_FILE):
		var f := FileAccess.open(SAVE_FILE,FileAccess.READ)
		if f:
			var data = JSON.parse_string(f.get_as_text())
			if data is Dictionary:
				mission.xp = maxi(0,int(data.get("xp",0)))
				mission.shifts = maxi(0,int(data.get("shifts",0)))
				mission.phase = clampi(int(data.get("phase",0)),0,Mission.Phase.DONE)
				mission.case_index = clampi(int(data.get("case_index",0)),0,Mission.CASES.size())
				mission.shift_score = int(data.get("shift_score",0))
				if mission.phase == Mission.Phase.INSPECT and mission.case_index >= Mission.CASES.size():
					mission.phase = Mission.Phase.RETURN
