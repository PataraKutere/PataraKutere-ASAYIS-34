extends Node
## Offline device TTS when Turkish voice is installed; subtitle and generated tone always available.
var voice_id := ""
var enabled := true
var last_message := ""
var player: AudioStreamPlayer

func _ready() -> void:
	player = AudioStreamPlayer.new()
	add_child(player)
	var samples := PackedByteArray()
	samples.resize(3200*2)
	for i in range(3200):
		var envelope := minf(1.0,minf(i/160.0,(3200-i)/160.0))
		samples.encode_s16(i*2,int(sin(TAU*880.0*i/16000.0)*4500*envelope))
	var wav := AudioStreamWAV.new()
	wav.data = samples
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 16000
	player.stream = wav
	player.volume_db = -8
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices := DisplayServer.tts_get_voices_for_language("tr")
		if not voices.is_empty():
			voice_id = voices[0]

func announce(message: String) -> void:
	last_message = message
	if not enabled:
		return
	player.play()
	if not voice_id.is_empty():
		DisplayServer.tts_speak(message,voice_id,75,0.95,1.0,0,true)
