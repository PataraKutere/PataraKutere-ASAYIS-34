extends Node
## Game-only dispatch. No speech for local prompts or XP; optional installed Turkish voice.
var voice_id := ""
var enabled := true
var last_message := ""
var spoken_message := ""
var last_spoken_ms := -10000
var player: AudioStreamPlayer

func _ready() -> void:
	player = AudioStreamPlayer.new()
	add_child(player)
	var samples := PackedByteArray()
	samples.resize(1920*2)
	for i in range(1920):
		var t := float(i)/16000.0
		var envelope := minf(1.0,minf(i/180.0,(1920-i)/380.0))
		var wave := sin(TAU*580.0*t)*0.7+sin(TAU*760.0*t)*0.3
		samples.encode_s16(i*2,int(wave*2400.0*envelope))
	var wav := AudioStreamWAV.new()
	wav.data = samples
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 16000
	player.stream = wav
	player.volume_db = -16
	# Avoid headless TTS and never use a remote synthesis API.
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices := DisplayServer.tts_get_voices_for_language("tr")
		if not voices.is_empty():
			voice_id = voices[0]

func dispatch_text(message: String) -> String:
	if not message.begins_with("Merkez:"):
		return ""
	if message.contains("Devriyeye başla"):
		return "Devriye, göreve başla."
	if message.contains("kuzey") or message.contains("Kuzey"):
		return "Devriye, kontrol noktasına geç."
	if message.contains("Sıradaki") or message.contains("Araç durdu"):
		return ""
	if message.contains("Aranan araç"):
		return "Dikkat, aranan araç ihbarı."
	if message.contains("Takip tamamlandı"):
		return "Takip tamamlandı. Merkeze dön."
	if message.contains("Takip süresi"):
		return "Takip sona erdi."
	if message.contains("İhbar sonuçlandı"):
		return "İhbar kapandı."
	if message.contains("İşaretli bölgeye"):
		return message.trim_prefix("Merkez: ").get_slice(".",0)+"."
	return ""

func set_enabled(value: bool) -> void:
	enabled=value
	if not enabled:
		player.stop()
		if not voice_id.is_empty():
			DisplayServer.tts_stop()

func announce(message: String) -> void:
	last_message = message
	var short := dispatch_text(message)
	if not enabled or short.is_empty():
		return
	var now := Time.get_ticks_msec()
	if short==spoken_message and now-last_spoken_ms<9000:
		return
	if now-last_spoken_ms<1800:
		return
	spoken_message=short
	last_spoken_ms=now
	if voice_id.is_empty():
		player.play()
	else:
		DisplayServer.tts_speak(short,voice_id,68,0.96,0.94,0,true)
