extends SceneTree
const M = preload("res://scripts/mission.gd")
const D = preload("res://scripts/district.gd")
var failures := 0
func check(condition: bool, label: String) -> void:
	if condition:
		print("PASS ",label)
	else:
		failures += 1
		push_error("FAIL "+label)

func _initialize() -> void:
	call_deferred("_test")

func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func _test() -> void:
	var m = M.new()
	check(not m.arrive(),"cannot arrive before accepting")
	check(m.start() and m.arrive(),"mission accepted and arrival")
	check(not m.assess(true).ok,"cannot decide without inspection")
	m.checked_id = true
	m.checked_item = true
	check(not m.assess(true).correct and m.xp==0,"unjustified report penalized")
	m.checked_id = true
	m.checked_item = true
	check(m.assess(true).correct and m.xp==100,"fictional wanted record reported")
	for i in range(3):
		m.checked_id = true
		m.checked_item = true
		var c: Dictionary = m.current_case()
		check(m.assess(c.wanted or c.evidence).correct,"case %d correct decision"%i)
	check(m.phase==M.Phase.RETURN and m.finish(),"return and finish")
	check(m.xp==500 and m.shifts==1 and not m.finish(),"score and no repeated reward")
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await _frames(8)
	game.test_mode = true
	game.mission = M.new()
	game._refresh_hud()
	check(game.player.is_inside_tree() and game.bike.is_inside_tree(),"3D actors spawned")
	game._interact()
	check(game.mission.phase==M.Phase.TRAVEL,"station interaction")
	game.player.position = game.bike.position+Vector3(1.6,1.0,0)
	await _frames(3)
	game._interact()
	check(game.riding,"mount interaction")
	await _frames(2)
	var grip_error := 0.0
	for i in range(2):
		var expected: Vector3 = game.bike.visual.to_global(Vector3(-0.54 if i==0 else 0.54,1.30,-0.66))
		grip_error=maxf(grip_error,game.riding_arms[i].get_node("Glove").global_position.distance_to(expected))
	check(grip_error<0.02,"both hands aligned with front handlebar")
	check(game.district.get_node("StationSign").global_basis.z.dot(Vector3.FORWARD)>0.99,"station sign faces forecourt")
	check(D.WORLD_HALF==164.0,"world dimensions doubled")
	check(game.radio.dispatch_text("Araç tamamen durana kadar bekle.").is_empty() and game.radio.dispatch_text("Merkez: Araç durdu. Kontrole başlayabilirsin.").is_empty(),"local prompts not spoken")
	check(game.radio.dispatch_text("Merkez: Aranan araç ihbarı. İkazı aç, güvenli mesafede takip et.")=="Dikkat, aranan araç ihbarı.","short radio dispatch")
	var start: Vector3 = game.bike.position
	Input.action_press("move_up")
	await _frames(65)
	Input.action_release("move_up")
	check(game.bike.position.distance_to(start)>3 and game.bike.speed>4,"bike accelerates and moves")
	Input.action_press("move_right")
	Input.action_press("move_up")
	var old_yaw: float = game.bike.rotation.y
	await _frames(25)
	Input.action_release("move_right")
	Input.action_release("move_up")
	check(absf(game.bike.rotation.y-old_yaw)>0.05,"bike steers")
	Input.action_press("move_down")
	await _frames(95)
	Input.action_release("move_down")
	check(absf(game.bike.speed)<2.1,"bike brakes")
	game.bike.speed = 0
	game._interact()
	check(not game.riding and game.player.collision_layer==1,"dismount collision restored")
	game.player.position = D.CHECKPOINT+Vector3(0,1,0)
	await _frames(5)
	var npc: Node3D = game.traffic.cars[0].node
	var npc_start: Vector3 = npc.position
	var ped: Node3D = game.traffic.pedestrians[0].node
	var ped_start: Vector3 = ped.position
	await _frames(45)
	check(npc.position.distance_to(npc_start)>0.1,"moving city traffic")
	check(ped.position.distance_to(ped_start)>0.1,"moving pedestrian")
	for i in range(M.CASES.size()):
		game._interact()
		check(game.stop_requested and not game.inspection.visible,"stop requested before opening %d"%i)
		game._tick_stop(4.0)
		check(game.car_ready,"car stopped %d"%i)
		game._interact()
		check(game.inspection.visible and game.mission.phase==M.Phase.INSPECT,"inspection opens after stop %d"%i)
		check(game.report_button.disabled,"inspection needs both checks")
		game._query_record()
		game._query_item()
		check(not game.mission.checked_item,"closed trunk blocks inspection")
		game._toggle_trunk()
		check(game.trunk_open and game.trunk.cargo.visible,"trunk and cargo visible")
		game._query_item()
		check(not game.mission.checked_item,"one zone never unlocks decision")
		game._toggle_cabin()
		game._query_item()
		check(not game.mission.checked_item,"two zones never unlock decision")
		game._cycle_zone()
		game._query_item()
		check(not game.report_button.disabled,"case %d action unlocked"%i)
		var c: Dictionary = game.mission.current_case()
		game._decision(c.wanted or c.evidence)
	check(not game.inspection.visible and game.mission.phase==M.Phase.RETURN,"all vehicles assessed")
	check(game.pursuit_button.visible,"pursuit offer")
	game._start_pursuit()
	check(game.pursuit_state==1 and game.pursuit_car.visible,"pursuit started")
	game.riding = true
	game.bike.siren_on = true
	for i in range(11):
		game.bike.position = game.pursuit_car.position+game.pursuit_car.basis.z*8.0
		game._tick_pursuit(0.5)
	check(game.pursuit_state==2 and not game.pursuit_car.visible and game.mission.xp==700,"pursuit completed with reward")
	game.riding = false
	game.bike.siren_on = false
	game.player.position = D.STATION+Vector3(0,1,1)
	await _frames(4)
	game._interact()
	check(game.mission.phase==M.Phase.DONE and game.mission.xp==800,"complete real scene shift")
	game._toggle_camera()
	check(game.first_person,"camera toggle")
	game._toggle_siren()
	check(game.bike.siren_on,"warning light toggle")
	game._toggle_graphics()
	check(game.low_graphics,"performance graphics setting")
	game._toggle_radio()
	check(not game.radio.enabled,"radio mute")
	game._toggle_effects()
	check(not game.world_audio.enabled,"independent effects mute")
	game.mission.phase = M.Phase.RETURN
	game.pursuit_state = 0
	game._start_pursuit()
	game._tick_pursuit(65.0)
	check(game.pursuit_state==3 and game.mission.xp==800,"timeout has no reward")
	game.calls.reset(0)
	check(game.partner.is_inside_tree() and game.world_audio.is_inside_tree(),"companion and ambient audio spawned")
	game.riding=true
	await _frames(3)
	check(game.partner.position.distance_to(game.bike.position)<2.0,"companion rides pillion")
	game.riding=false
	for i in range(3):
		game._accept_incident()
		check(game.calls.active and game.incident_marker.visible,"dynamic dispatch %d"%i)
		game.player.position=game.calls.current().position+Vector3.UP
		await _frames(4)
		game._interact()
		check(game.incident_panel.visible and game.incident_report.disabled,"incident interaction gated")
		game._incident_query()
		game._incident_search()
		if game.calls.current().type=="operation":
			check(not game.calls.collect(0) and game.incident_report.disabled,"unique evidence required")
			game._incident_search()
			game._incident_search()
		check(not game.incident_report.disabled,"incident decision unlocked")
		game._incident_decide(game.calls.current().report)
		check(not game.calls.active and not game.incident_panel.visible,"incident completed")
	check(game.calls.completed==3 and game.mission.xp==1340 and not game.calls.offer(),"incident chain rewards once")
	var seen: Dictionary={}
	var calls_script=preload("res://scripts/incidents.gd")
	for shift in range(7):
		var rotation_check=calls_script.new()
		rotation_check.reset(shift)
		for i in range(3):
			rotation_check.accept()
			var c: Dictionary=rotation_check.current()
			seen[c.title]=true
			rotation_check.checked_id=true
			rotation_check.checked_item=true
			rotation_check.decide(c.report)
	check(seen.size()==20,"20 unique incident scenarios across shifts")
	for route in game.traffic.routes:
		var max_jump:=0.0
		var last: Vector3=route.sample(0)
		for i in range(1,2001):
			var next: Vector3=route.sample(route.length*i/2000.0)
			max_jump=maxf(max_jump,last.distance_to(next))
			last=next
		check(max_jump<0.5 and last.distance_to(route.sample(0))<0.001,"continuous loop including seam")
		check(route.pose(route.length*0.2).basis.z.dot(route.pose(route.length*0.55).basis.z)<0.7,"route includes actual turns")
	var sample_car: Node3D=game.traffic.cars[0].node
	var other_car: Node3D=game.traffic.cars[1].node
	var old_pos: Vector3=sample_car.position
	sample_car.position=Vector3(120,0,120)
	sample_car.rotation.y=0
	other_car.position=Vector3(120,0,124.7)
	other_car.rotation.y=0
	check(not game.traffic._safe(sample_car,Vector3(120,0,121)),"vehicle proposal cannot overlap traffic")
	other_car.position=Vector3(122.35,0,120)
	check(game.traffic._safe(sample_car,Vector3(120,0,120.1)),"adjacent checkpoint lane does not block through traffic")
	sample_car.position=old_pos
	var route=game.traffic.routes[0]
	var isolated=Node3D.new()
	game.add_child(isolated)
	var state={"node":isolated,"route":route,"progress":route.length-1.5,"speed":4.0}
	isolated.transform=route.pose(state.progress)
	var before: Vector3=isolated.position
	# Route seam test with actual vehicle stepping; temporarily remove unrelated traffic.
	var saved_cars: Array=game.traffic.cars.duplicate()
	var saved_blockers: Array=game.traffic.blockers.duplicate()
	game.traffic.cars.clear()
	game.traffic.blockers.clear()
	game.traffic.tick_vehicle(state,0.5,6.0)
	check(state.progress<5.0 and isolated.position.distance_to(before)>0.5 and isolated.position.distance_to(before)<3.5,"vehicle crosses route seam without teleport")
	game.traffic.cars.assign(saved_cars)
	game.traffic.blockers.assign(saved_blockers)
	isolated.queue_free()
	var restored=preload("res://scripts/incidents.gd").new()
	restored.restore(game.calls.snapshot())
	check(restored.completed==3 and not restored.offer(),"incident progress persists")
	print("SMOKE RESULT: ",failures," failures")
	quit(0 if failures==0 else 1)
