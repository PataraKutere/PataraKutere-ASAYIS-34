extends RefCounted
## Abstract fictional incidents; no real police procedures are simulated.
const CALLS := [
	{"title":"Şahıs kontrolü","type":"person","record":"Oyun kaydı: aranan kişi","item":"Normal kişisel eşya","report":true,"position":Vector3(-8.7,0,-25)},
	{"title":"Kayıp eşya ihbarı","type":"person","record":"Kayıt temiz","item":"Sahibi doğrulanmış çanta","report":false,"position":Vector3(8.7,0,22)},
	{"title":"Depo operasyonu","type":"operation","record":"Kurgusal denetim görevi","item":"Üç delil etiketi doğrulandı","report":true,"position":Vector3(12,0,45)}
]
var cursor := 0
var completed := 0
var active := false
var checked_id := false
var checked_item := false
var collected := 0
var shift_seed := 0

func reset(seed: int) -> void:
	cursor = 0
	completed = 0
	active = false
	shift_seed = seed
	_clear_checks()

func _clear_checks() -> void:
	checked_id = false
	checked_item = false
	collected = 0

func current() -> Dictionary:
	return CALLS[(cursor+shift_seed)%CALLS.size()]

func offer() -> bool:
	return not active and cursor<CALLS.size()

func accept() -> bool:
	if not offer():
		return false
	active = true
	_clear_checks()
	return true

func collect(index: int) -> bool:
	if not active or current().type != "operation" or index<0 or index>2:
		return false
	var bit := 1<<index
	if collected&bit:
		return false
	collected |= bit
	checked_item = collected==7
	return true

func decide(report: bool) -> Dictionary:
	if not active or not checked_id or not checked_item:
		return {"ok":false,"reward":0}
	var correct: bool = report==current().report
	var reward := 180 if correct else -60
	active = false
	cursor += 1
	completed += 1
	_clear_checks()
	return {"ok":true,"correct":correct,"reward":reward}

func snapshot() -> Dictionary:
	return {"cursor":cursor,"completed":completed,"shift_seed":shift_seed}

func restore(data: Dictionary) -> void:
	cursor = clampi(int(data.get("cursor",0)),0,CALLS.size())
	completed = clampi(int(data.get("completed",0)),0,cursor)
	shift_seed = maxi(0,int(data.get("shift_seed",0)))
	active = false
	_clear_checks()
