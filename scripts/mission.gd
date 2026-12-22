extends RefCounted
## Fictional records and simplified game rules, not a real police procedure guide.
const CASES := [
	{"plate":"34 OY 104", "name":"Deniz A.", "record":"Kayıt bulunamadı", "item":"Alışveriş çantası", "evidence":false, "wanted":false},
	{"plate":"34 OY 218", "name":"Ekin B.", "record":"Oyun içi yakalama kaydı", "item":"Kapalı seyahat çantası", "evidence":false, "wanted":true},
	{"plate":"34 OY 362", "name":"Mert C.", "record":"Kayıt bulunamadı", "item":"Doğrulanmamış yasak madde (kurgu)", "evidence":true, "wanted":false},
	{"plate":"34 OY 407", "name":"Seda D.", "record":"Kayıt bulunamadı", "item":"Mutfak bıçağı (ev eşyası)", "evidence":false, "wanted":false},
	{"plate":"34 OY 512", "name":"Arda E.", "record":"Oyun içi yakalama kaydı", "item":"Ruhsatsız kurgu silah (oyun kaydı)", "evidence":true, "wanted":true}
]
enum Phase { STATION, TRAVEL, INSPECT, RETURN, DONE }
var phase: int = Phase.STATION
var case_index: int = 0
var xp: int = 0
var shift_score: int = 0
var shifts: int = 0
var checked_id: bool = false
var checked_item: bool = false

func start() -> bool:
	if phase != Phase.STATION and phase != Phase.DONE:
		return false
	phase = Phase.TRAVEL
	case_index = 0
	shift_score = 0
	_reset_checks()
	return true

func arrive() -> bool:
	if phase != Phase.TRAVEL:
		return false
	phase = Phase.INSPECT
	return true

func current_case() -> Dictionary:
	return CASES[(case_index+shifts) % CASES.size()]

func _reset_checks() -> void:
	checked_id = false
	checked_item = false

func assess(report: bool) -> Dictionary:
	if phase != Phase.INSPECT or not checked_id or not checked_item:
		return {"ok":false, "message":"Önce kayıt ve eşya incelemesini tamamla."}
	var c := current_case()
	var correct: bool = report == (c["wanted"] or c["evidence"])
	var reward := 100 if correct else -50
	shift_score += reward
	xp = maxi(0, xp + reward)
	case_index += 1
	_reset_checks()
	if case_index >= CASES.size():
		phase = Phase.RETURN
	var message := "Doğru karar. +100 XP" if correct else "Hatalı değerlendirme. -50 XP"
	return {"ok":true, "correct":correct, "message":message}

func finish() -> bool:
	if phase != Phase.RETURN:
		return false
	phase = Phase.DONE
	shifts += 1
	xp += 100
	return true

func snapshot() -> Dictionary:
	return {"xp":xp, "shifts":shifts, "phase":phase, "case_index":case_index, "shift_score":shift_score}
