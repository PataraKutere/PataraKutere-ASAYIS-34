extends RefCounted
## Abstract fictional incidents; no real police procedures are simulated.
const SHIFT_CALLS := 3
const CALLS := [
	{"title":"Şahıs kontrolü","type":"person","record":"Oyun kaydı: aranan kişi","item":"Normal kişisel eşya","report":true,"position":Vector3(-8.7,0,-25)},
	{"title":"Kayıp eşya ihbarı","type":"delivery","record":"Kayıt temiz. Aranan eşya: çanta.","item":"Çanta","report":false,"position":Vector3(8.7,0,22)},
	{"title":"Depo operasyonu","type":"operation","record":"Kurgusal denetim görevi","item":"Üç delil etiketi doğrulandı","report":true,"position":Vector3(11,0,45)},
	{"title":"Pazar yeri ihbarı","type":"delivery","record":"Kayıt temiz. Aranan eşya: cüzdan.","item":"Cüzdan","report":false,"position":Vector3(-8.7,0,52)},
	{"title":"Otobüs durağı kontrolü","type":"person","record":"Oyun kaydı: aranan kişi","item":"Normal kişisel eşya","report":true,"position":Vector3(8.7,0,-52)},
	{"title":"Yol kenarı arıza bildirimi","type":"hazard","record":"Arızalı araç. Oyun güvenlik işaretlerini yerleştir.","item":"İki uyarı işareti yerleştirildi","report":false,"position":Vector3(90,0,52)},
	{"title":"Parkta bulunan çanta","type":"person","record":"Sahibi doğrulandı","item":"Spor malzemesi","report":false,"position":Vector3(-89,0,26)},
	{"title":"Apartman ihbarı","type":"person","record":"Kayıt temiz","item":"Komşuya ait anahtar","report":false,"position":Vector3(89,0,-26)},
	{"title":"Kayıp evrak","type":"person","record":"Kayıt temiz","item":"Sahibi doğrulanmış evrak","report":false,"position":Vector3(-8.7,0,104)},
	{"title":"İş merkezi kontrolü","type":"person","record":"Oyun kaydı: aranan kişi","item":"Kimlik kaydı eşleşti","report":true,"position":Vector3(8.7,0,-104)},
	{"title":"Atölye incelemesi","type":"operation","record":"Kurgusal denetim dosyası","item":"Üç rapor etiketi doğrulandı","report":true,"position":Vector3(-90,0,-45)},
	{"title":"Park alanı güvenliği","type":"hazard","record":"Geçici oyun alanı kapalı. İki uyarı işaretini yerleştir.","item":"Alan işaretlendi","report":false,"position":Vector3(89,0,106)},
	{"title":"Sahil yolu ihbarı","type":"person","record":"Oyun kaydı: aranan kişi","item":"Normal kişisel eşya","report":true,"position":Vector3(-89,0,-108)},
	{"title":"Arşiv odası incelemesi","type":"operation","record":"Kurgusal kayıt uyuşmazlığı","item":"Üç belge etiketi doğrulandı","report":true,"position":Vector3(11,0,115)},
	{"title":"Spor alanı bildirimi","type":"person","record":"Kayıt temiz","item":"Spor çantası","report":false,"position":Vector3(-8.7,0,-134)},
	{"title":"Kapalı dükkân denetimi","type":"operation","record":"Kurgusal eşya dosyası","item":"Üç delil etiketi doğrulandı","report":true,"position":Vector3(-11,0,115)},
	{"title":"Mahalle kontrolü","type":"person","record":"Oyun kaydı: aranan kişi","item":"Normal kişisel eşya","report":true,"position":Vector3(88,0,135)},
	{"title":"Kayıp telefon","type":"delivery","record":"Sahibi doğrulandı. Aranan eşya: telefon.","item":"Telefon","report":false,"position":Vector3(-88,0,135)},
	{"title":"Terminal teslimatı","type":"operation","record":"Kurgusal teslimat dosyası","item":"Üç kayıt etiketi doğrulandı","report":true,"position":Vector3(11,0,-115)},
	{"title":"Yol kenarı yardım","type":"hazard","record":"Kurgusal arıza bildirimi. İki işaret yerleştir.","item":"Yardım alanı işaretlendi","report":false,"position":Vector3(-88,0,-135)}
]
var cursor := 0
var completed := 0
var active := false
var checked_id := false
var checked_item := false
var collected := 0
var wrong_choices := 0
const OPTIONS := ["Çanta","Telefon","Cüzdan"]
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
	wrong_choices=0

func current() -> Dictionary:
	return CALLS[(cursor+shift_seed*SHIFT_CALLS)%CALLS.size()]

func offer() -> bool:
	return not active and cursor<SHIFT_CALLS

func accept() -> bool:
	if not offer():
		return false
	active = true
	_clear_checks()
	return true

func collect(index: int) -> bool:
	var kind: String=current().type
	var count:=2 if kind=="hazard" else 3
	if not active or not checked_id or kind not in ["operation","hazard"] or index<0 or index>=count:
		return false
	var bit := 1<<index
	if collected&bit:
		return false
	collected |= bit
	checked_item = collected==((1<<count)-1)
	return true

func choose_item(index: int) -> bool:
	if not active or not checked_id or checked_item or current().type!="delivery" or index<0 or index>=OPTIONS.size():
		return false
	if OPTIONS[index]!=current().item:
		wrong_choices+=1
		return false
	checked_item=true
	return true

func can_decide() -> bool:
	return active and checked_id and (checked_item or (current().type=="person" and current().report))

func decide(report: bool) -> Dictionary:
	if not can_decide():
		return {"ok":false,"reward":0}
	var correct: bool = report==current().report
	var reward := maxi(60,180-wrong_choices*30) if correct else -60
	active = false
	cursor += 1
	completed += 1
	_clear_checks()
	return {"ok":true,"correct":correct,"reward":reward}

func snapshot() -> Dictionary:
	return {"cursor":cursor,"completed":completed,"shift_seed":shift_seed}

func restore(data: Dictionary) -> void:
	cursor = clampi(int(data.get("cursor",0)),0,SHIFT_CALLS)
	completed = clampi(int(data.get("completed",0)),0,cursor)
	shift_seed = maxi(0,int(data.get("shift_seed",0)))
	active = false
	_clear_checks()
