extends Node
## Original synthesized loops; no downloads or external sound assets.
var motor: AudioStreamPlayer
var siren: AudioStreamPlayer
var ambience: AudioStreamPlayer
var enabled := true

func _loop(kind: int) -> AudioStreamWAV:
	var hz := 16000
	var count := hz*2
	var bytes := PackedByteArray()
	bytes.resize(count*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 403
	for i in range(count):
		var t := float(i)/hz
		var wave := 0.0
		if kind==0:
			wave = sin(TAU*48*t)*0.58+sin(TAU*96*t)*0.24+sin(TAU*144*t)*0.13
		elif kind==1:
			wave = 0.6*sin(TAU*670*t+110*sin(TAU*0.5*t))
		else:
			wave = sin(TAU*52*t)*0.12+rng.randf_range(-0.09,0.09)
		bytes.encode_s16(i*2,int(clampf(wave,-1,1)*18000))
	var audio := AudioStreamWAV.new()
	audio.data=bytes
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate=hz
	audio.loop_mode=AudioStreamWAV.LOOP_FORWARD
	audio.loop_end=count
	return audio

func _make(kind: int,db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	add_child(p)
	p.stream = _loop(kind)
	p.volume_db = db
	return p

func _ready() -> void:
	motor = _make(0,-19)
	siren = _make(1,-22)
	ambience = _make(2,-26)

func update(riding: bool,speed: float,alarm: bool,paused: bool) -> void:
	var on := enabled and not paused
	_play(motor,on and riding)
	_play(siren,on and alarm)
	_play(ambience,on)
	motor.pitch_scale = 0.8+clampf(absf(speed)/24.0,0,1)*1.7
	motor.volume_db = -22+clampf(absf(speed)/24.0,0,1)*7

func _play(p: AudioStreamPlayer,on: bool) -> void:
	if on and not p.playing:
		p.play()
	elif not on and p.playing:
		p.stop()
