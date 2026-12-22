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
	m.checked_id=true
	check(not m.can_decide(),"clean ID alone insufficient")
	m.checked_plate=true
	check(m.can_decide() and not m.search_needed(),"clean vehicle can leave without search")
	check(not m.accept_zone(0),"unjustified search blocked")
	check(not m.assess(true).correct and m.xp==0,"unjustified report penalized")
	m.checked_id=true
	check(m.has_match() and m.can_decide() and not m.search_needed(),"wanted person can be reported without plate or search")
	check(m.assess(true).correct and m.xp==100,"wanted person reported directly")
	m.checked_id=true
	m.checked_plate=true
	check(m.search_needed() and not m.can_decide(),"only justified search gates decision")
	check(not m.accept_zone(0) and m.accept_zone(1),"wrong zone blocked, correct zone enough")
	check(m.assess(true).correct and m.xp==200,"evidence case completed")
	check(m.phase==M.Phase.RETURN and m.finish(),"return and finish")
	check(m.xp==300 and m.shifts==1 and not m.finish(),"score and no repeated reward")
	var plate_case=M.new()
	plate_case.start()
	plate_case.shifts=1
	plate_case.arrive()
	plate_case.case_index=1
	plate_case.checked_plate=true
	check(plate_case.has_match() and plate_case.can_decide() and not plate_case.search_needed(),"wanted plate independent of person")
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await _frames(8)
	game.test_mode = true
	game.mission = M.new()
	game._refresh_hud()
	check(game.player.is_inside_tree() and game.bike.is_inside_tree(),"3D actors spawned")
	game._interact()
	check(game.mission.phase==M.Phase.TRAVEL,"station interaction")
	check(game.incident_button.visible and game.pursuit_button.visible,"dispatch available at start of patrol")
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
	game.player.position=Vector3(3.2,1,-42)
	game._interact()
	check(not game.stop_requested,"live lane cannot start checkpoint")
	game.player.position=D.CHECKPOINT+Vector3(0,1,0)
	game.bike.position=Vector3(3.2,0,-35)
	game._interact()
	check(not game.stop_requested,"bike obstructing lane must be parked before check")
	game.bike.position=D.BIKE_PARK
	game.player.position = D.CHECKPOINT+Vector3(0,1,0)
	await _frames(5)
	var npc: Node3D = game.traffic.cars[0].node
	var npc_start: Vector3 = npc.position
	var ped: Node3D = game.traffic.pedestrians[0].node
	var ped_start: Vector3 = ped.position
	await _frames(45)
	check(npc.position.distance_to(npc_start)>0.1,"moving city traffic")
	check(ped.position.distance_to(ped_start)>0.1,"moving pedestrian")
	for i in range(M.CASES_PER_SHIFT):
		game._interact()
		check(game.stop_requested and not game.inspection.visible,"stop requested before opening %d"%i)
		game._tick_stop(4.0)
		check(game.car_ready,"car stopped %d"%i)
		game._interact()
		check(game.inspection.visible and game.mission.phase==M.Phase.INSPECT,"inspection opens after stop %d"%i)
		check(game.report_button.disabled,"inspection initially gated")
		if i==0:
			check(game.car.position.distance_to(D.CHECKPOINT_CAR)<0.05,"inspection car fully outside lane")
			check(game.car.get_node("FrontGrille").position.z< -1.9 and game.car.get_node("TrunkPivot").position.z>0.8,"distinct front and rear")
			check(game.car.get_node("Underbody").position.y>0.2 and game.car.get_node("TrunkFloor").position.y<0.6,"underbody clearance and separate trunk floor")
			var records_before: bool=game.mission.checked_item
			game._cycle_view()
			await _frames(24)
			check(game.hood_open and game.car.get_node("HoodPivot").rotation.x>0.9,"hood opens to actual engine bay")
			check(game.camera.unproject_position(game.car.get_node("EngineBay").global_position+Vector3(0,0.8,-1.45)).x>530,"engine viewport outside left report panel")
			game._cycle_view()
			game._cycle_view()
			await _frames(3)
			check(game.inspection_view==3 and game.camera.position.y<0.5 and not game.mission.checked_item and not records_before,"underside view is optional and low")
			game._cycle_view()
			var saved: Array=game.traffic.cars.duplicate()
			var entry: Dictionary=saved[0]
			var saved_pose: Transform3D=entry.node.transform
			var saved_progress: float=entry.progress
			var saved_speed: float=entry.speed
			var route=entry.route
			var initial: float=route.nearest_distance(Vector3(3.2,0,-54))
			entry.progress=initial
			entry.node.transform=route.pose(initial)
			entry.speed=6.0
			game.traffic.cars.clear()
			game.traffic.cars.append(entry)
			for step in range(100):
				game.traffic.tick_vehicle(entry,0.05,6.0)
			check(fposmod(entry.progress-initial,route.length)>23.0,"through traffic passes occupied inspection bay without stopping")
			entry.node.transform=saved_pose
			entry.progress=saved_progress
			entry.speed=saved_speed
			game.traffic.cars.assign(saved)
		var c: Dictionary=game.mission.current_case()
		game._query_record()
		if c.wanted:
			check(not game.report_button.disabled and game.trunk_button.disabled,"wanted person immediate report, no trunk")
		else:
			game._query_plate()
			if c.reason.is_empty():
				check(not game.release_button.disabled and game.trunk_button.disabled,"clean vehicle may leave without search")
			else:
				check(game.report_button.disabled and not game.cabin_button.disabled,"only justified zone accessible")
				game._query_item()
				check(not game.mission.checked_item,"closed cabin blocks inspection")
				game._toggle_cabin()
				check(game.cabin_open and game.cabin.dash.visible,"cabin actually opened")
				game._query_item()
				check(game.mission.checked_item and not game.report_button.disabled,"one relevant zone unlocks decision")
		game._decision(c.wanted or c.vehicle_wanted or c.evidence)
		check(game.handover_state!=0 and not game.inspection.visible,"handover or departure begins")
		for j in range(40):
			game._tick_handover(0.25)
		check(game.handover_state==0 and not game.support_car.visible,"handover finishes once")
	check(not game.inspection.visible and game.mission.phase==M.Phase.RETURN,"all vehicles assessed")
	check(game.pursuit_button.visible,"pursuit offer")
	game._start_pursuit()
	check(game.pursuit_state==1 and game.pursuit_car.visible,"pursuit started")
	game.riding = true
	game.bike.siren_on = true
	game.bike.position=game.pursuit_car.position+game.pursuit_car.basis.z*8.0
	game.bike.speed=0
	game._tick_pursuit(0.5)
	check(game.follow_time==0,"stationary bike cannot earn pursuit progress")
	game.bike.speed=8.0
	for i in range(18):
		game.bike.position = game.pursuit_car.position+game.pursuit_car.basis.z*8.0
		game._tick_pursuit(0.5)
	check(game.pursuit_state==2 and not game.pursuit_car.visible and game.mission.xp==500,"pursuit completed with reward")
	game.riding = false
	game.bike.siren_on = false
	game.player.position = D.STATION+Vector3(0,1,1)
	await _frames(4)
	game._interact()
	check(game.mission.phase==M.Phase.DONE and game.mission.xp==600,"complete real scene shift")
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
	game._tick_pursuit(90.0)
	check(game.pursuit_state==3 and game.mission.xp==600,"timeout has no reward")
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
		if game.calls.current().type=="delivery":
			var choice:=0
			game._incident_choose(choice)
			check(game.calls.checked_item,"lost property matched to description")
		elif game.calls.current().type=="operation":
			game._incident_search()
			check(not game.incident_panel.visible,"evidence requires walking in world")
			game.player.position=game.calls.current().position+Vector3(0,1,-4)
			game._world_incident_interact()
			check(game.calls.collected==0,"remote evidence pickup rejected")
			for e in game.incident_props.evidence:
				game.player.global_position=e.global_position+Vector3.UP*0.4
				game._world_incident_interact()
			check(game.calls.checked_item and game.incident_panel.visible,"three physical evidence points unlock report")
		else:
			check(not game.incident_report.disabled,"wanted person report needs no item search")
		check(not game.incident_report.disabled,"incident decision unlocked")
		game._incident_decide(game.calls.current().report)
		check(not game.calls.active and not game.incident_panel.visible,"incident completed")
	check(game.calls.completed==3 and game.mission.xp==1140 and not game.calls.offer(),"incident chain rewards once")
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
	game.mission.phase=M.Phase.TRAVEL
	game.stop_requested=false
	game._check_patrol_return()
	check(game.mission.phase==M.Phase.RETURN,"incident-only patrol can finish without checkpoint")
	var delivery=calls_script.new()
	delivery.reset(0)
	delivery.cursor=1
	delivery.accept()
	delivery.checked_id=true
	check(not delivery.choose_item(1) and not delivery.can_decide(),"wrong lost-item choice rejected")
	check(delivery.choose_item(0) and delivery.decide(false).reward==150,"correct lost item reduced reward after error")
	check(game.minimap.is_inside_tree(),"live minimap present")
	game.calls.reset(1)
	game.calls.cursor=2
	game.mission.phase=M.Phase.TRAVEL
	game._accept_incident()
	check(game.calls.current().type=="hazard" and game.hazard_props.site.visible,"roadside assistance dispatch spawns scene")
	game.player.position=game.calls.current().position+Vector3.UP
	game._open_incident()
	game._incident_query()
	game._incident_search()
	check(not game.incident_panel.visible,"hazard requires world interaction")
	for target in game.hazard_props.targets:
		game.player.global_position=target.global_position+Vector3.UP
		game._world_incident_interact()
	check(game.hazard_props.cones[0].visible and game.hazard_props.cones[1].visible and game.calls.checked_item,"two physical warning props placed")
	game._incident_decide(false)
	check(not game.calls.active and not game.hazard_props.site.visible,"roadside assistance resolved")
	print("SMOKE RESULT: ",failures," failures")
	quit(0 if failures==0 else 1)
