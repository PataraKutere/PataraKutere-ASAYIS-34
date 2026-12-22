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
	game._interact()
	check(game.inspection.visible and game.mission.phase==M.Phase.INSPECT,"inspection opens at checkpoint")
	check(game.report_button.disabled,"inspection needs both checks")
	for i in range(M.CASES.size()):
		game._query_record()
		game._query_item()
		check(not game.report_button.disabled,"case %d action unlocked"%i)
		var c: Dictionary = game.mission.current_case()
		game._decision(c.wanted or c.evidence)
	check(not game.inspection.visible and game.mission.phase==M.Phase.RETURN,"all vehicles assessed")
	game.player.position = D.STATION+Vector3(0,1,1)
	await _frames(4)
	game._interact()
	check(game.mission.phase==M.Phase.DONE and game.mission.xp==600,"complete real scene shift")
	game._toggle_camera()
	check(game.first_person,"camera toggle")
	game._toggle_siren()
	check(game.bike.siren_on,"warning light toggle")
	print("SMOKE RESULT: ",failures," failures")
	quit(0 if failures==0 else 1)
