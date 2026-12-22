extends Node3D
const Minimap = preload("res://scripts/minimap.gd")
const District = preload("res://scripts/district.gd")
const Bike = preload("res://scripts/bike.gd")
const Mission = preload("res://scripts/mission.gd")
const Traffic = preload("res://scripts/traffic.gd")
const Radio = preload("res://scripts/radio.gd")
const Incidents = preload("res://scripts/incidents.gd")
const Partner = preload("res://scripts/partner.gd")
const WorldAudio = preload("res://scripts/world_audio.gd")
const SAVE_FILE := "user://asayis34_save.json"
const SPEED := 5.2
const PURSUIT_SECONDS := 90.0
const FOLLOW_REQUIRED := 8.0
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
var status := "Yeşil işarete yaklaş, vardiya al. Sol alan hareket, sağ alan kamera."
var camera_snap := true
var test_mode := false
var menu: PanelContainer
var camera_button: Button
var pause_button: Button
var touch_buttons: Array[Button] = []
var last_marker_distance := -1
var traffic: Node3D
var radio: Node
var trunk: Dictionary
var trunk_open := false
var inspection_view := 0
var hood_open := false
var view_button: Button
var stop_requested := false
var car_ready := false
var trunk_button: Button
var item_button: Button
var pursuit_button: Button
var pursuit_car: Node3D
var pursuit_state := 0
var pursuit_time := 0.0
var follow_time := 0.0
var pursuit_direction := 1.0
var pursuit_marker: Label3D
var radio_button: Button
var telemetry_elapsed := 0.0
var cargo_label: Label3D
var graphics_button: Button
var low_graphics := false
var calls = Incidents.new()
var partner: CharacterBody3D
var world_audio: Node
var effects_button: Button
var incident_button: Button
var incident_panel: PanelContainer
var incident_title: Label
var incident_info: Label
var incident_report: Button
var incident_release: Button
var incident_search: Button
var incident_id: Button
var incident_person: Node3D
var incident_props: Dictionary
var hazard_props: Dictionary
var incident_marker: Label3D
var career_label: Label
var cabin: Dictionary
var cabin_open := false
var zone_mask := 0
var selected_zone := 0
var cabin_button: Button
var zone_button: Button
var pursuit_entry: Dictionary = {}
var minimap: Control
var plate_button: Button
var identity_button: Button
var delivery_buttons: Array[Button] = []
var support_car: Node3D
var support_light: Node3D
var handover_state := 0
var handover_elapsed := 0.0
var handover_arrived := false
var support_driver: Node3D
var checkpoint_driver: Node3D
var shift_summary: Label
var riding_arms: Array[Node3D] = []

func _ready() -> void:
	test_mode = OS.get_cmdline_user_args().has("--self-test")
	if not test_mode:
		_load()
	_register_keys()
	_build_world()
	_build_hud()
	_refresh_hud()
	radio = Radio.new()
	add_child(radio)
	world_audio = WorldAudio.new()
	add_child(world_audio)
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
		var mounted := Node3D.new()
		player_visual.add_child(mounted)
		district.piece(mounted,Vector3.ZERO,Vector3.ONE,uniform,"cylinder").name="Upper"
		district.piece(mounted,Vector3.ZERO,Vector3.ONE,uniform,"cylinder").name="Lower"
		district.piece(mounted,Vector3.ZERO,Vector3(0.19,0.15,0.20),Color("#141c23"),"sphere").name="Glove"
		mounted.hide()
		riding_arms.append(mounted)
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
	car = district.make_car(District.CHECKPOINT_CAR+Vector3(0,0,18),Color("#536d86"),true)
	car.rotation.y = 0.0
	checkpoint_driver = Node3D.new()
	car.add_child(checkpoint_driver)
	checkpoint_driver.position=Vector3(-0.38,1.08,-0.28)
	district.piece(checkpoint_driver,Vector3(0,0.20,0),Vector3(0.30,0.34,0.28),Color("#ab846a"),"sphere")
	district.piece(checkpoint_driver,Vector3.ZERO,Vector3(0.32,0.36,0.30),Color("#526776"))
	trunk = district.add_trunk(car)
	cabin = district.add_cabin(car)
	partner = Partner.new()
	add_child(partner)
	partner.position = player.position+Vector3(2.4,0,0)
	partner.build(district)
	incident_person = Node3D.new()
	add_child(incident_person)
	district.piece(incident_person,Vector3(0,1.15,0),Vector3(0.52,0.68,0.32),Color("#657d83"))
	district.piece(incident_person,Vector3(0,1.67,0),Vector3(0.35,0.38,0.35),Color("#be997f"),"sphere")
	for x in [-0.14,0.14]:
		district.piece(incident_person,Vector3(x,0.45,0),Vector3(0.22,0.84,0.23),Color("#3d4750"))
		district.piece(incident_person,Vector3(x*2.5,1.13,0),Vector3(0.18,0.65,0.19),Color("#657d83"))
	incident_person.hide()
	incident_props = district.make_incident_props(self)
	hazard_props=district.make_hazard_props(self)
	incident_marker = Label3D.new()
	add_child(incident_marker)
	incident_marker.text = "İHBAR"
	incident_marker.font_size = 48
	incident_marker.pixel_size = 0.015
	incident_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	incident_marker.modulate = Color("#8ce0de")
	incident_marker.hide()
	cargo_label = Label3D.new()
	car.add_child(cargo_label)
	cargo_label.position = Vector3(0,1.48,1.48)
	cargo_label.text = "EŞYAYI İNCELE"
	cargo_label.font_size = 42
	cargo_label.pixel_size = 0.007
	cargo_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cargo_label.modulate = Color("#f5ce76")
	cargo_label.hide()
	traffic = Traffic.new()
	add_child(traffic)
	traffic.build(district,player,bike)
	pursuit_car = district.make_car(Vector3(3.2,0,-24),Color("#593a52"))
	pursuit_car.rotation.y = PI
	pursuit_car.hide()
	_set_car_collision(pursuit_car,false)
	pursuit_marker = Label3D.new()
	pursuit_car.add_child(pursuit_marker)
	pursuit_marker.position = Vector3(0,2.8,0)
	pursuit_marker.text = "TAKİP"
	pursuit_marker.font_size = 56
	pursuit_marker.pixel_size = 0.012
	pursuit_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pursuit_marker.modulate = Color("#ffb76c")
	pursuit_marker.hide()
	marker = Label3D.new()
	marker.font_size = 48
	marker.pixel_size = 0.016
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true
	marker.modulate = Color("#f5ce76")
	add_child(marker)
	support_car=district.make_car(District.CHECKPOINT_CAR+Vector3(0,0,18),Color("#b7c6ce"))
	district.piece(support_car,Vector3(0,1.56,-0.25),Vector3(1.02,0.12,0.24),Color("#334d62"))
	support_light=district.piece(support_car,Vector3(-0.37,1.65,-0.25),Vector3(0.32,0.14,0.20),Color("#6bbbea"))
	support_driver=Node3D.new()
	support_car.add_child(support_driver)
	support_driver.position=Vector3(-0.38,1.08,-0.28)
	district.piece(support_driver,Vector3(0,0.20,0),Vector3(0.30,0.34,0.28),Color("#b58f75"),"sphere")
	support_car.hide()
	_set_car_collision(support_car,false)
	traffic.blockers.append(support_car)
	traffic.blockers.append(car)
	if mission.phase in [Mission.Phase.STATION,Mission.Phase.DONE,Mission.Phase.RETURN]:
		car.hide()
		_set_car_collision(car,false)
	traffic.blockers.append(pursuit_car)
	for p in [Vector3(-11,0,28),Vector3(11,0,-96),Vector3(39,0,11)]:
		traffic.blockers.append(district.make_car(p,Color("#8c8e8b")))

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
	career_label = _label(telemetry,"",15,Color("#b8d7dd"))
	minimap=Minimap.new()
	root_ui.add_child(minimap)
	minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	minimap.offset_left=-208
	minimap.offset_right=-16
	minimap.offset_top=180
	minimap.offset_bottom=372
	minimap.mouse_filter=Control.MOUSE_FILTER_IGNORE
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
	pursuit_button = _button("TAKİP İHBARI",_start_pursuit,Vector2(200,48))
	root_ui.add_child(pursuit_button)
	pursuit_button.position = Vector2(16,155)
	pursuit_button.hide()
	incident_button = _button("YENİ İHBAR",_accept_incident,Vector2(200,48))
	root_ui.add_child(incident_button)
	incident_button.position = Vector2(225,155)
	incident_button.hide()
	_build_incident_panel()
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
	inspection.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	inspection.offset_left = 16
	inspection.offset_top = -280
	inspection.offset_right = 536
	inspection.offset_bottom = 282
	inspection.add_theme_stylebox_override("panel",_panel_style(Color("#172731"),17))
	var details := VBoxContainer.new()
	inspection.add_child(details)
	details.add_theme_constant_override("separation",7)
	_label(details,"KONTROL RAPORU",25,Color("#9dd4ec"))
	case_label = _label(details,"",22)
	var query_row := HBoxContainer.new()
	details.add_child(query_row)
	identity_button=_button("Şahıs sorgula",_query_record,Vector2(230,48))
	query_row.add_child(identity_button)
	plate_button=_button("Plaka sorgula",_query_plate,Vector2(230,48))
	query_row.add_child(plate_button)
	records_label = _label(details,"",17)
	records_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	records_label.custom_minimum_size.x=478
	trunk_button = _button("Bagajı aç",_toggle_trunk,Vector2(480,46))
	var zones := HBoxContainer.new()
	details.add_child(zones)
	trunk_button.custom_minimum_size = Vector2(230,46)
	zones.add_child(trunk_button)
	cabin_button = _button("Kabini aç",_toggle_cabin,Vector2(230,46))
	zones.add_child(cabin_button)
	var views := HBoxContainer.new()
	details.add_child(views)
	zone_button = _button("Bölge: bagaj",_cycle_zone,Vector2(230,44))
	views.add_child(zone_button)
	view_button = _button("Görünüm: arka",_cycle_view,Vector2(230,44))
	views.add_child(view_button)
	item_button = _button("Eşyayı incele",_query_item,Vector2(480,46))
	details.add_child(item_button)
	item_label = _label(details,"",17)
	item_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_label.custom_minimum_size.x = 480
	var choices := HBoxContainer.new()
	details.add_child(choices)
	release_button = _button("Kontrolü bitir",func(): _decision(false),Vector2(232,64))
	report_button = _button("İşlem başlat",func(): _decision(true),Vector2(232,64))
	choices.add_child(release_button)
	choices.add_child(report_button)
	details.add_child(_button("Kapat",_close_inspection,Vector2(480,48)))
	inspection.hide()
	pause_button = _button("MENÜ",_show_menu,Vector2(120,48))
	root_ui.add_child(pause_button)
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause_button.offset_left = -145
	pause_button.offset_right = -15
	pause_button.offset_top = 112
	pause_button.offset_bottom = 164
	menu = PanelContainer.new()
	root_ui.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	menu.offset_left = 70
	menu.offset_right = 565
	menu.offset_top = -308
	menu.offset_bottom = 310
	menu.add_theme_stylebox_override("panel",_panel_style(Color(0.04,0.08,0.12,0.97),18))
	var menu_col := VBoxContainer.new()
	menu.add_child(menu_col)
	menu_col.add_theme_constant_override("separation",16)
	_label(menu_col,"ASAYİŞ 34",48,Color("#eef5fa"))
	_label(menu_col,"MOTORİZE DEVRİYE  /  0.6.1",20,Color("#9dd4ec"))
	_label(menu_col,"Tek oyunculu • Çevrimdışı",19)
	menu_col.add_child(_button("VARDİYAYA DEVAM ET",_hide_menu,Vector2(470,68)))
	menu_col.add_child(_button("KAMERA: FPS / TPS",_toggle_camera,Vector2(470,52)))
	menu_col.add_child(_button("FPS GÖSTERGESİ",_toggle_fps,Vector2(470,46)))
	var audio_row := HBoxContainer.new()
	menu_col.add_child(audio_row)
	radio_button = _button("TELSİZ: AÇIK",_toggle_radio,Vector2(230,44))
	audio_row.add_child(radio_button)
	effects_button = _button("EFEKT: AÇIK",_toggle_effects,Vector2(230,44))
	audio_row.add_child(effects_button)
	graphics_button = _button("GRAFİK: STANDART",_toggle_graphics,Vector2(470,44))
	menu_col.add_child(graphics_button)
	var legal := _label(menu_col,"Kurgusal simülasyon. Kamu kurumlarıyla resmî bağlantısı yoktur.",17,Color("#b1bec8"))
	legal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legal.custom_minimum_size.x = 450

func _build_incident_panel() -> void:
	incident_panel = PanelContainer.new()
	root_ui.add_child(incident_panel)
	incident_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	incident_panel.offset_left = 16
	incident_panel.offset_right = 535
	incident_panel.offset_top = -255
	incident_panel.offset_bottom = 250
	incident_panel.add_theme_stylebox_override("panel",_panel_style(Color("#172731"),17))
	var box := VBoxContainer.new()
	incident_panel.add_child(box)
	box.add_theme_constant_override("separation",10)
	incident_title = _label(box,"İHBAR",26,Color("#9dd4ec"))
	incident_info = _label(box,"",19)
	incident_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	incident_info.custom_minimum_size.x = 475
	incident_id = _button("Kayıt sorgula",_incident_query,Vector2(480,54))
	box.add_child(incident_id)
	incident_search = _button("Eşyayı incele",_incident_search,Vector2(480,54))
	box.add_child(incident_search)
	var delivery_row:=HBoxContainer.new()
	box.add_child(delivery_row)
	for i in range(Incidents.OPTIONS.size()):
		var choice := _button(Incidents.OPTIONS[i],_incident_choose.bind(i),Vector2(150,54))
		delivery_row.add_child(choice)
		delivery_buttons.append(choice)
	var row := HBoxContainer.new()
	box.add_child(row)
	incident_release = _button("İşlem yok",func(): _incident_decide(false),Vector2(230,60))
	incident_report = _button("Merkeze bildir",func(): _incident_decide(true),Vector2(230,60))
	row.add_child(incident_release)
	row.add_child(incident_report)
	box.add_child(_button("Kapat",_close_incident,Vector2(480,48)))
	incident_panel.hide()

func _dispatch_available() -> bool:
	return mission.phase in [Mission.Phase.TRAVEL,Mission.Phase.INSPECT,Mission.Phase.RETURN] and not stop_requested and handover_state==0

func _incident_choose(index: int) -> void:
	if not incident_panel.visible or not calls.active:
		return
	if not calls.choose_item(index):
		status="Eşya açıklaması eşleşmedi. XP ödülü azaldı."
	else:
		status="Eşya sahibiyle eşleşti."
	_update_incident()
	_refresh_hud()

func _accept_incident() -> void:
	if not _dispatch_available() or pursuit_state==1 or not calls.accept():
		return
	var c: Dictionary = calls.current()
	incident_marker.position = c.position+Vector3.UP*3.1
	incident_marker.show()
	if c.type=="operation":
		incident_props.site.position = c.position
		incident_props.site.show()
		for evidence in incident_props.evidence:
			evidence.show()
	elif c.type=="hazard":
		hazard_props.site.position=c.position
		hazard_props.site.show()
		for target in hazard_props.targets:
			target.show()
		for cone in hazard_props.cones:
			cone.hide()
	else:
		incident_person.position = c.position
		incident_person.show()
	_say("Merkez: %s. İşaretli bölgeye git."%c.title)
	_refresh_hud()

func _open_incident() -> void:
	if not calls.active:
		return
	incident_panel.show()
	movement=Vector2.ZERO
	touch_move_id=-1
	touch_look_id=-1
	_update_incident()

func _close_incident() -> void:
	incident_panel.hide()
	camera_snap=true

func _incident_query() -> void:
	if not calls.active or not incident_panel.visible:
		return
	calls.checked_id=true
	_update_incident()

func _incident_search() -> void:
	if not calls.active or not incident_panel.visible or not calls.checked_id:
		return
	if calls.current().type in ["operation","hazard"]:
		_close_incident()
		status="İşaretli noktalara yaklaş ve ETKİLEŞİM tuşunu kullan."
		_refresh_hud()
	elif calls.current().type=="person" and not calls.current().report:
		calls.checked_item=true
		_update_incident()

func _world_incident_interact() -> void:
	if calls.current().type not in ["operation","hazard"] or not calls.checked_id or calls.checked_item:
		_open_incident()
		return
	var nearest:=-1
	var best:=1.65
	var is_hazard: bool=calls.current().type=="hazard"
	var objects: Array=hazard_props.targets if is_hazard else incident_props.evidence
	for i in range(objects.size()):
		var e: Node3D=objects[i]
		var offset: Vector3=e.global_position-player.global_position
		var distance:=Vector2(offset.x,offset.z).length()
		if e.visible and distance<best:
			best=distance
			nearest=i
	if nearest>=0 and calls.collect(nearest):
		objects[nearest].hide()
		if is_hazard:
			hazard_props.cones[nearest].show()
		if calls.checked_item:
			_open_incident()
			status="Alan işaretlendi. Raporunu gönder." if is_hazard else "Üç delil doğrulandı. Raporunu gönder."
		else:
			status="İşaret yerleştirildi. Sonraki noktaya yaklaş." if is_hazard else "Delil kaydedildi. Sonraki etikete yaklaş."
	else:
		status="Henüz işaretlenen noktaya yeterince yakın değilsin."
	_refresh_hud()

func _incident_tap(pos: Vector2) -> bool:
	if not incident_panel.visible or not calls.active or not calls.checked_id or calls.current().type!="operation":
		return false
	for i in range(3):
		var e: Node3D = incident_props.evidence[i]
		if e.visible and _near(e.global_position,1.65) and not camera.is_position_behind(e.global_position) and pos.distance_to(camera.unproject_position(e.global_position))<72.0 and calls.collect(i):
			e.hide()
			_update_incident()
			return true
	return false

func _update_incident() -> void:
	var c: Dictionary = calls.current()
	incident_title.text=c.title.to_upper()
	incident_info.text=("KAYIT: "+c.record if calls.checked_id else "Kayıt sorgusu bekleniyor.")+"\n"+("EŞYA: "+c.item if calls.checked_item else "İnceleme bekleniyor.")
	if c.type=="operation":
		incident_search.text="Sahada delil topla (%d/3)"%(int(bool(calls.collected&1))+int(bool(calls.collected&2))+int(bool(calls.collected&4)))
	elif c.type=="hazard":
		incident_search.text="Sahada işaretle (%d/2)"%(int(bool(calls.collected&1))+int(bool(calls.collected&2)))
	else:
		incident_search.text="Eşyayı değerlendir"
	incident_search.visible=c.type!="delivery" and not(c.type=="person" and c.report)
	incident_search.disabled=calls.checked_item or not calls.checked_id
	for button in delivery_buttons:
		button.visible=c.type=="delivery"
		button.disabled=not calls.checked_id or calls.checked_item
	if c.type=="delivery":
		incident_info.text+="\n"+("Eşya eşleşti." if calls.checked_item else "Açıklamaya uyan eşyayı seç. Hata: %d"%calls.wrong_choices)
	elif c.type=="person" and c.report and calls.checked_id:
		incident_info.text+="\nKayıt eşleşti. Ek arama gerekmiyor."
	incident_report.disabled=not calls.can_decide()
	incident_release.disabled=incident_report.disabled

func _incident_decide(report: bool) -> void:
	var result: Dictionary = calls.decide(report)
	if not result.ok:
		return
	mission.record_result(result.correct,int(result.reward))
	_close_incident()
	incident_person.hide()
	incident_props.site.hide()
	hazard_props.site.hide()
	incident_marker.hide()
	_say("Merkez: İhbar sonuçlandı. %+d XP."%result.reward)
	_check_patrol_return()
	_save()
	_refresh_hud()

func _cycle_view() -> void:
	if not inspection.visible:
		return
	inspection_view=(inspection_view+1)%4
	hood_open=inspection_view==1
	if inspection_view!=0:
		trunk_open=false
		trunk.cargo.hide()
		cargo_label.hide()
	if inspection_view!=2:
		cabin_open=false
		cabin.dash.hide()
		cabin.seat.hide()
	# Optional visual views do not set any search or record flags.
	_update_case()

func _toggle_cabin() -> void:
	if not inspection.visible or not mission.search_needed():
		return
	cabin_open=not cabin_open
	if cabin_open:
		inspection_view=2
		hood_open=false
		trunk_open=false
		trunk.cargo.hide()
		cargo_label.hide()
		selected_zone=1
	else:
		selected_zone=0
	cabin.dash.visible=cabin_open
	cabin.seat.visible=cabin_open
	_update_case()

func _cycle_zone() -> void:
	if cabin_open:
		selected_zone=2 if selected_zone==1 else 1
	else:
		selected_zone=0
	_update_case()

func _show_menu() -> void:
	movement = Vector2.ZERO
	touch_move_id = -1
	touch_look_id = -1
	menu.show()

func _hide_menu() -> void:
	menu.hide()

func _toggle_fps() -> void:
	fps_label.visible = not fps_label.visible

func _say(message: String) -> void:
	status = message
	if radio != null and not test_mode:
		radio.announce(message)

func _toggle_graphics() -> void:
	low_graphics = not low_graphics
	for child in district.get_children():
		if child is DirectionalLight3D:
			child.shadow_enabled = not low_graphics
	graphics_button.text = "GRAFİK: PERFORMANS" if low_graphics else "GRAFİK: STANDART"

func _cargo_tap(pos: Vector2) -> bool:
	if not inspection.visible or not (trunk_open or cabin_open):
		return false
	var obj: Node3D = trunk.cargo if selected_zone==0 else (cabin.dash if selected_zone==1 else cabin.seat)
	if not obj.visible or camera.is_position_behind(obj.global_position):
		return false
	var target: Vector2 = camera.unproject_position(obj.global_position)
	if pos.distance_to(target)<90.0:
		_query_item()
		return true
	return false

func _toggle_radio() -> void:
	if radio != null:
		radio.set_enabled(not radio.enabled)
		radio_button.text = "TELSİZ: AÇIK" if radio.enabled else "TELSİZ: KAPALI"

func _set_car_collision(actor: Node3D, value: bool) -> void:
	for child in actor.get_children():
		if child is CollisionObject3D:
			child.collision_layer = 1 if value else 0
			child.collision_mask = 1 if value else 0

func _toggle_effects() -> void:
	world_audio.enabled=not world_audio.enabled
	effects_button.text="EFEKT: AÇIK" if world_audio.enabled else "EFEKT: KAPALI"

func _reset_stop() -> void:
	stop_requested = false
	car_ready = false
	trunk_open = false
	hood_open=false
	inspection_view=0
	cabin_open=false
	selected_zone=0
	zone_mask=0
	cabin.dash.hide()
	cabin.seat.hide()
	cabin.door.rotation.y=0
	trunk.lid.rotation.x = 0.0
	car.get_node("HoodPivot").rotation.x=0.0
	trunk.cargo.hide()
	cargo_label.hide()
	car.position = District.CHECKPOINT_CAR+Vector3(0,0,18)
	car.show()
	_set_car_collision(car,true)

func _tick_stop(delta: float) -> void:
	if not stop_requested or car_ready:
		return
	var goal := District.CHECKPOINT_CAR
	var next: Vector3 = car.position.move_toward(goal,delta*6.0)
	if traffic._safe(car,next):
		car.position = next
	if car.position.distance_to(goal)<0.05:
		car_ready = true
		_say("Merkez: Araç durdu. Kontrole başlayabilirsin.")
		_refresh_hud()

func _toggle_trunk() -> void:
	if not inspection.visible or not mission.search_needed():
		return
	trunk_open = not trunk_open
	if trunk_open:
		inspection_view=0
		hood_open=false
		cabin_open=false
		cabin.dash.hide()
		cabin.seat.hide()
		selected_zone=0
	trunk.cargo.visible = trunk_open
	cargo_label.visible = trunk_open
	_update_case()

func _start_pursuit() -> void:
	if not _dispatch_available() or pursuit_state != 0 or calls.active:
		return
	pursuit_state = 1
	pursuit_time = 0
	follow_time = 0
	var route = traffic.routes[mission.shifts%traffic.routes.size()]
	var start: float = route.nearest_distance(Vector3(3.2 if mission.shifts%2==0 else -3.2,0,-24))
	# Choose a free point before making the target visible.
	var placed := false
	for attempt in range(16):
		var pose: Transform3D = route.pose(start)
		if traffic.spawn_clear(pursuit_car,pose.origin):
			pursuit_car.transform=pose
			placed=true
			break
		start=fposmod(start+9.0,route.length)
	if not placed:
		pursuit_state=0
		_say("Takip ihbarı için yolun açılmasını bekle.")
		return
	pursuit_entry={"node":pursuit_car,"route":route,"progress":start,"speed":0.0}
	pursuit_car.show()
	pursuit_marker.show()
	_set_car_collision(pursuit_car,true)
	_say("Merkez: Aranan araç ihbarı. İkazı aç, güvenli mesafede takip et.")
	_refresh_hud()

func _tick_pursuit(delta: float) -> void:
	if pursuit_state != 1:
		return
	pursuit_time += delta
	traffic.tick_vehicle(pursuit_entry,delta,10.0+sin(pursuit_time*0.6)*1.6)
	var offset: Vector3=bike.global_position-pursuit_car.global_position
	var dist: float = offset.length()
	var behind: bool=offset.dot(pursuit_car.global_basis.z)>1.0
	# Game-defined tracking meter: a parked bike or front approach does not earn progress.
	if riding and bike.siren_on and behind and absf(bike.speed)>1.5 and dist>=5.0 and dist<=20.0:
		follow_time += delta
	else:
		follow_time = maxf(0.0,follow_time-delta*0.3)
	if follow_time>=FOLLOW_REQUIRED:
		pursuit_state = 2
		mission.record_result(true,200)
		_say("Merkez: Takip tamamlandı. Destek ekipleri devraldı. +200 XP.")
		_end_pursuit()
	elif pursuit_time>=PURSUIT_SECONDS:
		pursuit_state = 3
		_say("Merkez: Takip süresi doldu. Vardiya raporu için geri dön.")
		_end_pursuit()

func _end_pursuit() -> void:
	pursuit_car.hide()
	pursuit_marker.hide()
	_set_car_collision(pursuit_car,false)
	_check_patrol_return()
	_save()
	_refresh_hud()

func _physics_process(delta: float) -> void:
	if player == null:
		return
	var keys := Input.get_vector("move_left","move_right","move_up","move_down")
	var stick := movement if movement.length()>0.07 else keys
	if inspection.visible or incident_panel.visible or menu.visible:
		stick = Vector2.ZERO
	if riding:
		bike.drive(stick,delta)
		_pose_rider()
	else:
		bike.park(delta)
		var move_dir := Vector3(stick.x,0,stick.y).rotated(Vector3.UP,cam_yaw)
		player.velocity.x = move_toward(player.velocity.x,move_dir.x*SPEED,delta*28)
		player.velocity.z = move_toward(player.velocity.z,move_dir.z*SPEED,delta*28)
		player.velocity.y -= 18.0*delta
		player.move_and_slide()
		player_visual.rotation.z = 0
		for arm in riding_arms:
			arm.hide()
		for i in range(2):
			limbs[i].show()
		if move_dir.length_squared()>0.02:
			player_visual.rotation.y = lerp_angle(player_visual.rotation.y,atan2(-move_dir.x,-move_dir.z),minf(1,delta*12))
		for i in range(limbs.size()):
			var amplitude := 0.6*minf(1,Vector2(player.velocity.x,player.velocity.z).length()/SPEED)
			limbs[i].rotation.x = sin(Time.get_ticks_msec()*0.014)*amplitude*(-1 if i%2==0 else 1)
	if not menu.visible:
		traffic.tick(delta)
		_tick_stop(delta)
		_tick_pursuit(delta)
		_tick_handover(delta)
	partner.follow(player,bike,riding,delta)
	cabin.door.rotation.y=move_toward(cabin.door.rotation.y,-1.1 if cabin_open else 0.0,delta*4.5)
	trunk.lid.rotation.x = move_toward(trunk.lid.rotation.x,-1.1 if trunk_open else 0.0,delta*5.0)
	var hood: Node3D=car.get_node("HoodPivot")
	hood.rotation.x=move_toward(hood.rotation.x,1.05 if hood_open else 0.0,delta*5.0)
	_update_camera(delta)
	telemetry_elapsed += delta
	if telemetry_elapsed>=0.12:
		telemetry_elapsed = 0
		_update_telemetry()
		if world_audio != null and not test_mode:
			world_audio.update(riding,bike.speed,bike.siren_on,menu.visible)
	joystick_knob.position = Vector2(50,50)+stick*48

func _segment(mesh: MeshInstance3D,a: Vector3,b: Vector3,radius: float) -> void:
	var d := b-a
	mesh.position=(a+b)*0.5
	mesh.basis=Basis(Quaternion(Vector3.UP,d.normalized()))*Basis.from_scale(Vector3(radius,d.length(),radius))

func _pose_rider() -> void:
	# Grip positions are in the bike's leaning visual frame, not world axes.
	player.global_position=bike.visual.to_global(Vector3(0,1.05,0.14))
	player_visual.global_basis=bike.visual.global_basis
	for i in range(2):
		limbs[i].hide()
		var arm: Node3D = riding_arms[i]
		arm.show()
		var side := -1.0 if i==0 else 1.0
		var shoulder := Vector3(side*0.30,0.30,-0.10)
		var grip: Vector3 = player_visual.to_local(bike.visual.to_global(Vector3(side*0.54,1.30,-0.66)))
		var elbow := shoulder.lerp(grip,0.47)+Vector3(side*0.065,-0.18,0)
		_segment(arm.get_node("Upper"),shoulder,elbow,0.19)
		_segment(arm.get_node("Lower"),elbow,grip,0.16)
		arm.get_node("Glove").position=grip
	for i in range(2,4):
		limbs[i].rotation.x=0.75

func _update_camera(delta: float) -> void:
	if incident_panel.visible and calls.active:
		camera.h_offset=0.0
		camera.fov=72.0
		var focus: Vector3 = calls.current().position+Vector3.UP*1.1
		var desired: Vector3 = focus+Vector3(-2.0,1.8,-4.1)
		camera.global_position=camera.global_position.lerp(desired,minf(1,delta*10))
		camera.look_at(focus,Vector3.UP)
		return
	if inspection.visible:
		var focus: Vector3
		var desired: Vector3
		match inspection_view:
			0: # Rear, with the cargo opening visible from above.
				focus=Vector3(0,0.83,1.30)
				desired=Vector3(-1.55,2.95,4.65)
			1: # Front, hood lifted to show the engine compartment.
				focus=Vector3(0,0.79,-1.36)
				desired=Vector3(-1.65,3.10,-4.80)
			2: # Road-facing door; never put the camera through the adjacent building.
				focus=Vector3(-0.40,0.95,0.05)
				desired=Vector3(-3.90,2.25,0.45)
			_: # Ground-level view of wheels, clearance and underside.
				focus=Vector3(0,0.34,0.0)
				desired=Vector3(-3.65,0.35,-2.9)
		camera.fov=60.0
		camera.h_offset=-1.05
		camera.global_position=car.to_global(desired)
		camera.look_at(car.to_global(focus),Vector3.UP)
		return
	camera.h_offset=0.0
	camera.fov=72.0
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
			if incident_panel.visible and not incident_panel.is_ancestor_of(b):
				continue
			if inspection.visible and not inspection.is_ancestor_of(b):
				continue
			if b.get_global_rect().has_point(event.position):
				b.pressed.emit()
				get_viewport().set_input_as_handled()
				return
		if incident_panel.visible:
			_incident_tap(event.position)
			return
		if inspection.visible:
			_cargo_tap(event.position)
			return
		if menu.visible:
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
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if not _incident_tap(event.position):
			_cargo_tap(event.position)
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

func _at_checkpoint() -> bool:
	# Do not allow a control to begin while standing in a live lane.
	return player.global_position.x>=7.4 and player.global_position.x<=14.1 and absf(player.global_position.z-District.CHECKPOINT.z)<6.0

func _bike_clear_of_checkpoint_lane() -> bool:
	var p: Vector3=bike.global_position
	# A parked bike in a live lane is a genuine obstruction, not something traffic can ghost through.
	if absf(p.z-District.CHECKPOINT.z)>22.0:
		return true
	return absf(p.x)>=7.4

func _interact() -> void:
	if inspection.visible or incident_panel.visible or menu.visible or (handover_state!=0 and not riding):
		return
	if riding:
		if absf(bike.speed)>1.2:
			status = "İnmek için motosikleti durdur."
		else:
			riding = false
			player.collision_layer = 1
			player.collision_mask = 1
			player.velocity = Vector3.ZERO
			var exit_side: Vector3=bike.global_basis.x*1.35
			if bike.global_position.x>7.4 and absf(bike.global_position.z-District.CHECKPOINT.z)<20.0:
				exit_side=Vector3(-1.35 if bike.global_position.x>10.7 else 1.35,0,0)
			player.global_position = bike.global_position+exit_side+Vector3(0,1.0,0)
			cam_yaw = bike.rotation.y
			camera_snap = true
			status = "Yaya devriye. İşaretli noktaya yaklaş ve etkileşim tuşunu kullan."
	elif calls.active and _near(calls.current().position,4.6):
		_world_incident_interact()
	elif _near(District.STATION,4.2) and mission.phase in [Mission.Phase.STATION,Mission.Phase.DONE,Mission.Phase.RETURN]:
		if mission.phase == Mission.Phase.RETURN:
			if pursuit_state == 1 or calls.active:
				_say("Önce aktif ihbarı tamamla.")
				_refresh_hud()
				return
			mission.finish()
			status = "Vardiya raporu: %d doğru / %d hata · %d puan · +100 XP" % [mission.shift_correct,mission.shift_mistakes,mission.shift_score]
			_save()
		else:
			mission.start()
			calls.reset(mission.shifts)
			pursuit_state = 0
			_save()
			_reset_stop()
			_say("Merkez: Devriyeye başla. Kontrol noktası veya telsiz ihbarı seç.")
	elif _at_checkpoint() and not _near(bike.global_position,2.5) and mission.phase in [Mission.Phase.TRAVEL,Mission.Phase.INSPECT] and not calls.active and pursuit_state!=1 and handover_state==0:
		if not _bike_clear_of_checkpoint_lane():
			status="Trafiği açık tutmak için motosikleti MOTOR PARKI alanına al."
			_refresh_hud()
			return
		if mission.phase == Mission.Phase.TRAVEL:
			mission.arrive()
			_save()
		if not stop_requested:
			stop_requested = true
			_say("Merkez: Sıradaki araç kontrol noktasına yaklaşıyor.")
		elif not car_ready:
			_say("Araç tamamen durana kadar bekle.")
		else:
			_open_inspection()
	elif _near(bike.global_position,2.5):
		riding = true
		player.collision_layer = 0
		player.collision_mask = 0
		cam_yaw = 0
		camera_snap = true
		status = "Motorize devriye. İleri: gaz, geri: fren."
	elif _near(District.CHECKPOINT,18.0) and mission.phase in [Mission.Phase.TRAVEL,Mission.Phase.INSPECT]:
		status="Kontrol için yol dışındaki KONTROL CEBİ alanına yaklaş."
	else:
		status = "Merkeze, kontrol noktasına veya motosiklete yaklaş."
	_refresh_hud()

func _open_inspection() -> void:
	inspection.show()
	inspection_view=0
	hood_open=false
	movement = Vector2.ZERO
	touch_move_id = -1
	touch_look_id = -1
	_update_case()

func _close_inspection() -> void:
	inspection.hide()
	trunk_open = false
	hood_open=false
	inspection_view=0
	cabin_open=false
	cabin.dash.hide()
	cabin.seat.hide()
	trunk.cargo.hide()
	cargo_label.hide()
	camera_snap = true

func _query_record() -> void:
	if not inspection.visible:
		return
	mission.checked_id = true
	_update_case()

func _query_plate() -> void:
	if not inspection.visible:
		return
	mission.checked_plate = true
	_update_case()

func _query_item() -> void:
	if not inspection.visible or (selected_zone==0 and not trunk_open) or (selected_zone!=0 and not cabin_open):
		return
	if mission.accept_zone(selected_zone):
		zone_mask |= 1<<selected_zone
	_update_case()

func _decision(report: bool) -> void:
	if not inspection.visible or handover_state!=0:
		return
	var result: Dictionary = mission.assess(report)
	status = result.message
	if result.ok:
		_close_inspection()
		# Resolve game records exactly once. The scene then shows the handover/departure.
		handover_state=2 if result.support else 1
		handover_elapsed=0
		handover_arrived=false
		if handover_state==2:
			support_car.position=car.position+Vector3(0,0,18)
			support_car.rotation.y=0
			if traffic.spawn_clear(support_car,support_car.position):
				support_car.show()
				_set_car_collision(support_car,true)
			status += " Destek ekibi geliyor." if support_car.visible else " Merkez işlemi kayda aldı."
		else:
			status += " Araç ayrılıyor."
		_save()
	_refresh_hud()

func _tick_handover(delta: float) -> void:
	if handover_state==0:
		return
	handover_elapsed+=delta
	if handover_state==2 and support_car.visible:
		var target: Vector3=car.position+Vector3(0,0,5.2)
		var next: Vector3=support_car.position.move_toward(target,delta*7.5)
		if traffic._safe(support_car,next):
			support_car.position=next
		support_light.visible=int(handover_elapsed*5)%2==0
		if support_car.position.distance_to(target)<0.1 and not handover_arrived:
			handover_arrived=true
			status="Destek ekibi ulaştı. İşlem devrediliyor."
			_refresh_hud()
		if not (handover_arrived and handover_elapsed>3.0) and handover_elapsed<7.5:
			return
	elif handover_state==1:
		var next: Vector3=car.position+Vector3(0,0,-delta*6)
		if traffic._safe(car,next):
			car.position=next
		if handover_elapsed<2.0:
			return
	elif handover_elapsed<1.2:
		return
	var support_completed:=handover_state==2 and handover_arrived
	support_car.hide()
	_set_car_collision(support_car,false)
	handover_state=0
	stop_requested=false
	car_ready=false
	if mission.phase==Mission.Phase.RETURN:
		car.hide()
		_set_car_collision(car,false)
		status="Kontrol tamamlandı. Merkeze dön veya başka ihbar seç."
	else:
		_reset_stop()
		status=("Destek devraldı. " if support_completed else "")+"Sıradaki aracı durdur veya yeni ihbar seç."
	_refresh_hud()

func _check_patrol_return() -> void:
	# Alternative patrol: two completed calls and a completed pursuit, or all calls.
	if mission.phase in [Mission.Phase.TRAVEL,Mission.Phase.INSPECT] and not stop_requested:
		if calls.completed>=Incidents.SHIFT_CALLS or (calls.completed>=2 and pursuit_state==2):
			mission.phase=Mission.Phase.RETURN
			car.hide()
			_set_car_collision(car,false)

func _update_case() -> void:
	var c: Dictionary=mission.current_case()
	var paints := [Color("#536d86"),Color("#8c3b36"),Color("#737c85"),Color("#d3d2cb"),Color("#334b43")]
	district.paint_car(car,paints[(mission.case_index+mission.shifts)%paints.size()])
	view_button.text="Görünüm: "+["Arka","Motor","Yan","Alt"][inspection_view]
	case_label.text="Araç %d/%d  •  %s  •  %s"%[mission.case_index+1,Mission.CASES_PER_SHIFT,c.plate,c.name]
	identity_button.disabled=mission.checked_id
	plate_button.disabled=mission.checked_plate
	records_label.text="ŞAHIS: "+(("ARANIYOR" if c.wanted else "Temiz") if mission.checked_id else "Sorgulanmadı")+"\nPLAKA: "+(("ARANIYOR" if c.vehicle_wanted else "Temiz") if mission.checked_plate else "Sorgulanmadı")
	if mission.has_match():
		item_label.text="Kayıt eşleşti. Ek arama gerekmiyor."
	elif mission.search_needed():
		item_label.text=c.item if mission.checked_item else c.reason
	elif mission.can_decide():
		item_label.text="Arama gerekçesi yok. Kontrolü bitirebilirsin."
	else:
		item_label.text="Şahıs ve plaka kayıtlarını değerlendir."
	var search: bool=mission.search_needed() and not mission.checked_item
	trunk_button.disabled=not search or c.zone!=0
	cabin_button.disabled=not search or c.zone==0
	cabin_button.text="Kabini kapat" if cabin_open else "Kabini aç"
	zone_button.text="Bölge: "+["Bagaj","Torpido","Koltuk"][selected_zone]
	zone_button.disabled=not cabin_open or not search
	item_button.text="Eşyayı incele" if not mission.checked_item else "İncelendi"
	trunk_button.text="Bagajı kapat" if trunk_open else "Bagajı aç"
	item_button.disabled=not search or c.zone!=selected_zone or not (trunk_open or cabin_open)
	trunk.cargo.material_override=district.mat(Color("#92775e") if not c.evidence else Color("#717e88"))
	cargo_label.text="İNCELENDİ" if mission.checked_item else "EŞYAYI İNCELE"
	report_button.disabled=not mission.can_decide()
	release_button.disabled=report_button.disabled

func _refresh_hud() -> void:
	var tasks := ["VARDİYA AL","DEVRİYE / GÖREV SEÇ","ARAÇLARI DEĞERLENDİR","MERKEZE DÖN","VARDİYA TAMAMLANDI"]
	mission_label.text = tasks[mission.phase]
	info_label.text = status
	pursuit_button.visible = _dispatch_available() and pursuit_state == 0 and not calls.active
	incident_button.visible=_dispatch_available() and pursuit_state!=1 and calls.offer()
	incident_button.text="İHBAR %d/%d"%[calls.completed+1,Incidents.SHIFT_CALLS]
	if calls.active:
		mission_label.text=calls.current().title.to_upper()
		incident_marker.text="İHBAR"
	var dest := District.CHECKPOINT if mission.phase in [Mission.Phase.TRAVEL,Mission.Phase.INSPECT] else District.STATION
	marker.visible=not calls.active
	marker.position = dest+Vector3(0,3.5,0)
	last_marker_distance = -1

func _update_telemetry() -> void:
	var distance := int(Vector2(player.global_position.x-marker.position.x,player.global_position.z-marker.position.z).length())
	if last_marker_distance != distance:
		marker.text = "%s  %d m" % ["KONTROL" if mission.phase in [Mission.Phase.TRAVEL,Mission.Phase.INSPECT] else "MERKEZ",distance]
		last_marker_distance = distance
	fps_label.text = "%d FPS  |  XP %d" % [Engine.get_frames_per_second(),mission.xp]
	var level := 1+int(mission.xp/500)
	career_label.text="SV %d · %d/500 XP\nSeri: %d"%[level,mission.xp%500,mission.streak]
	speed_label.text = "%03d km/sa" % int(absf(bike.speed)*3.6) if riding else "YAYA"
	if handover_state!=0 and not riding:
		action_button.text="DEVİR BEKLENİYOR"
	elif riding:
		action_button.text = "MOTORDAN İN"
	elif calls.active and _near(calls.current().position,4.6):
		action_button.text=("İŞARET KOY" if calls.current().type=="hazard" else "DELİLİ KAYDET") if calls.current().type in ["operation","hazard"] and calls.checked_id and not calls.checked_item else "İHBARI İNCELE"
	elif _near(District.STATION,4.2) and mission.phase in [Mission.Phase.STATION,Mission.Phase.DONE,Mission.Phase.RETURN]:
		action_button.text = "VARDİYA RAPORU" if mission.phase == Mission.Phase.RETURN else "VARDİYA AL"
	elif _at_checkpoint() and not _near(bike.global_position,2.5) and mission.phase in [Mission.Phase.TRAVEL,Mission.Phase.INSPECT] and not calls.active and pursuit_state!=1 and handover_state==0:
		action_button.text = "MOTORU PARK ET" if not _bike_clear_of_checkpoint_lane() else ("ARACI DURDUR" if not stop_requested else ("ARAÇ KONTROLÜ" if car_ready else "ARAÇ BEKLENİYOR"))
	elif _near(bike.global_position,2.5):
		action_button.text = "MOTORA BİN"
	else:
		action_button.text = "ETKİLEŞİM"
	if calls.active:
		incident_marker.text="İHBAR  %d m"%int(player.position.distance_to(calls.current().position))
	if pursuit_state == 1:
		mission_label.text = "TAKİP  %d sn  |  %d%%" % [maxi(0,int(PURSUIT_SECONDS-pursuit_time)),int(clampf(follow_time/FOLLOW_REQUIRED,0,1)*100)]
		marker.position = pursuit_car.position+Vector3(0,3.5,0)
		marker.text = "ARANAN ARAÇ  %d m" % int(player.position.distance_to(pursuit_car.position))
	var target: Vector3=incident_marker.position if calls.active else marker.position
	minimap.visible=not menu.visible and not inspection.visible and not incident_panel.visible
	minimap.refresh(player.global_position,-(bike.global_basis.z if riding else player_visual.global_basis.z),target,true,traffic.cars)

func _save() -> void:
	if test_mode:
		return
	var f := FileAccess.open(SAVE_FILE,FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(mission.snapshot().merged({"pursuit_state":pursuit_state,"incidents":calls.snapshot()})))

func _load() -> void:
	if FileAccess.file_exists(SAVE_FILE):
		var f := FileAccess.open(SAVE_FILE,FileAccess.READ)
		if f:
			var data = JSON.parse_string(f.get_as_text())
			if data is Dictionary:
				mission.xp = maxi(0,int(data.get("xp",0)))
				mission.shifts = maxi(0,int(data.get("shifts",0)))
				mission.phase = clampi(int(data.get("phase",0)),0,Mission.Phase.DONE)
				mission.case_index = clampi(int(data.get("case_index",0)),0,Mission.CASES_PER_SHIFT)
				mission.shift_score = int(data.get("shift_score",0))
				mission.correct_count=maxi(0,int(data.get("correct_count",0)))
				mission.mistake_count=maxi(0,int(data.get("mistake_count",0)))
				mission.streak=maxi(0,int(data.get("streak",0)))
				mission.shift_correct=maxi(0,int(data.get("shift_correct",0)))
				mission.shift_mistakes=maxi(0,int(data.get("shift_mistakes",0)))
				pursuit_state = clampi(int(data.get("pursuit_state",0)),0,3)
				calls.restore(data.get("incidents",{}))
				if pursuit_state == 1:
					pursuit_state = 0
				if mission.phase == Mission.Phase.INSPECT and mission.case_index >= Mission.CASES_PER_SHIFT:
					mission.phase = Mission.Phase.RETURN
