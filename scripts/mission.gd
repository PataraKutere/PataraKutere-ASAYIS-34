extends RefCounted
## Fictional registry and game-only decision rules.
const CASES_PER_SHIFT := 3
const CASES := [
	{"plate":"34 OY 104","name":"Deniz A.","wanted":false,"vehicle_wanted":false,"reason":"","zone":-1,"item":"Alışveriş çantası","evidence":false},
	{"plate":"34 OY 218","name":"Ekin B.","wanted":true,"vehicle_wanted":false,"reason":"","zone":-1,"item":"Kapalı seyahat çantası","evidence":false},
	{"plate":"34 OY 362","name":"Mert C.","wanted":false,"vehicle_wanted":false,"reason":"Oyun ihbarı: torpidodaki eşyanın doğrulanması istendi.","zone":1,"item":"Kurgusal yasak madde kaydı doğrulandı","evidence":true},
	{"plate":"34 OY 407","name":"Seda D.","wanted":false,"vehicle_wanted":false,"reason":"Oyun ihbarı: bagajdaki eşya kontrolü.","zone":0,"item":"Ev eşyası. İhbar doğrulanmadı.","evidence":false},
	{"plate":"34 OY 512","name":"Arda E.","wanted":false,"vehicle_wanted":true,"reason":"","zone":-1,"item":"Normal kişisel eşya","evidence":false},
	{"plate":"34 OY 635","name":"Bora K.","wanted":false,"vehicle_wanted":false,"reason":"Oyun ihbarı: koltuktaki paket kaydı.","zone":2,"item":"Kurgusal yasak eşya kaydı doğrulandı","evidence":true},
	{"plate":"34 OY 719","name":"İpek T.","wanted":false,"vehicle_wanted":false,"reason":"","zone":-1,"item":"Normal eşya","evidence":false},
	{"plate":"34 OY 826","name":"Can Y.","wanted":true,"vehicle_wanted":false,"reason":"","zone":-1,"item":"Normal eşya","evidence":false},
	{"plate":"34 OY 901","name":"Duru S.","wanted":false,"vehicle_wanted":false,"reason":"Oyun ihbarı: bagajdaki kutu kaydı.","zone":0,"item":"Kurgusal yasak eşya kaydı doğrulandı","evidence":true},
	{"plate":"34 OY 942","name":"Yalın M.","wanted":false,"vehicle_wanted":false,"reason":"Oyun ihbarı: koltuktaki çanta kaydı.","zone":2,"item":"Normal spor malzemesi. İhbar doğrulanmadı.","evidence":false},
	{"plate":"34 OY 163","name":"Ada V.","wanted":false,"vehicle_wanted":true,"reason":"","zone":-1,"item":"Normal eşya","evidence":false},
	{"plate":"34 OY 293","name":"Onur G.","wanted":false,"vehicle_wanted":false,"reason":"","zone":-1,"item":"Normal eşya","evidence":false}
]
enum Phase { STATION, TRAVEL, INSPECT, RETURN, DONE }
var phase: int = Phase.STATION
var case_index := 0
var xp := 0
var shift_score := 0
var shifts := 0
var checked_id := false
var checked_plate := false
var checked_item := false
var correct_count := 0
var mistake_count := 0
var streak := 0
var shift_correct := 0
var shift_mistakes := 0

func start() -> bool:
	if phase != Phase.STATION and phase != Phase.DONE:
		return false
	phase = Phase.TRAVEL
	case_index = 0
	shift_score = 0
	shift_correct=0
	shift_mistakes=0
	_reset_checks()
	return true

func arrive() -> bool:
	if phase != Phase.TRAVEL:
		return false
	phase = Phase.INSPECT
	return true

func current_case() -> Dictionary:
	return CASES[(case_index+shifts*CASES_PER_SHIFT)%CASES.size()]

func _reset_checks() -> void:
	checked_id = false
	checked_plate = false
	checked_item = false

func has_match() -> bool:
	var c := current_case()
	return (checked_id and c.wanted) or (checked_plate and c.vehicle_wanted)

func search_needed() -> bool:
	return checked_id and checked_plate and not has_match() and not current_case().reason.is_empty()

func can_decide() -> bool:
	# A confirmed wanted person or vehicle is sufficient by itself.
	return has_match() or (checked_id and checked_plate and (not search_needed() or checked_item))

func accept_zone(zone: int) -> bool:
	if phase!=Phase.INSPECT or not search_needed() or checked_item or zone!=current_case().zone:
		return false
	checked_item=true
	return true

func record_result(correct: bool, reward: int) -> void:
	shift_score+=reward
	xp=maxi(0,xp+reward)
	if correct:
		correct_count+=1
		shift_correct+=1
		streak+=1
	else:
		mistake_count+=1
		shift_mistakes+=1
		streak=0

func assess(report: bool) -> Dictionary:
	if phase != Phase.INSPECT or not can_decide():
		return {"ok":false,"message":"Önce gerekli kaydı veya ihbar bölgesini kontrol et."}
	var c := current_case()
	var correct: bool = report == (c.wanted or c.vehicle_wanted or c.evidence)
	var reward := 100 if correct else -50
	record_result(correct,reward)
	case_index += 1
	_reset_checks()
	if case_index >= CASES_PER_SHIFT:
		phase = Phase.RETURN
	return {"ok":true,"correct":correct,"support":correct and report,"message":"Doğru karar. +100 XP" if correct else "Hatalı değerlendirme. -50 XP"}

func finish() -> bool:
	if phase != Phase.RETURN:
		return false
	phase = Phase.DONE
	shifts += 1
	xp += 100
	return true

func snapshot() -> Dictionary:
	return {"xp":xp,"shifts":shifts,"phase":phase,"case_index":case_index,"shift_score":shift_score,"correct_count":correct_count,"mistake_count":mistake_count,"streak":streak,"shift_correct":shift_correct,"shift_mistakes":shift_mistakes}
