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
		game.bike.position = game.pursuit_car.position-Vector3(0,0,8)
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
	var restored=preload("res://scripts/incidents.gd").new()
	restored.restore(game.calls.snapshot())
	check(restored.completed==3 and not restored.offer(),"incident progress persists")
	print("SMOKE RESULT: ",failures," failures")
	quit(0 if failures==0 else 1)
