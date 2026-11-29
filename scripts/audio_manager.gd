extends Node
## Runtime-generated original sound effects and crowd ambience.
## No third-party recordings or copyrighted game audio are bundled.

const SAMPLE_RATE := 22050
const EFFECTS := ["delivery", "bat", "boundary", "wicket"]

var _crowd_player: AudioStreamPlayer
var _effect_players: Array[AudioStreamPlayer] = []
var _effect_index := 0
var _cache: Dictionary = {}

func _ready() -> void:
	_crowd_player = AudioStreamPlayer.new()
	_crowd_player.name = "CrowdAmbience"
	add_child(_crowd_player)
	_crowd_player.stream = _make_crowd_loop()
	_crowd_player.volume_db = -23.0
	_crowd_player.play()
	for i in range(4):
		var player := AudioStreamPlayer.new()
		player.name = "EffectPlayer%d" % i
		add_child(player)
		_effect_players.append(player)
	for effect in EFFECTS:
		_cache[effect] = _make_effect(effect)

func play_effect(effect_name: String) -> void:
	if not _cache.has(effect_name) or _effect_players.is_empty():
		return
	var player: AudioStreamPlayer = _effect_players[_effect_index]
	_effect_index = (_effect_index + 1) % _effect_players.size()
	player.stream = _cache[effect_name]
	player.play()

func set_crowd_enabled(enabled: bool) -> void:
	if enabled and not _crowd_player.playing:
		_crowd_player.play()
	elif not enabled and _crowd_player.playing:
		_crowd_player.stop()

func _make_effect(kind: String) -> AudioStreamWAV:
	var duration := 0.24
	var frequency := 180.0
	var amplitude := 0.34
	match kind:
		"delivery":
			duration = 0.16
			frequency = 105.0
			amplitude = 0.24
		"bat":
			duration = 0.22
			frequency = 720.0
			amplitude = 0.42
		"boundary":
			duration = 0.72
			frequency = 520.0
			amplitude = 0.30
		"wicket":
			duration = 0.48
			frequency = 155.0
			amplitude = 0.36
	return _build_wave(duration, frequency, amplitude, false, kind)

func _make_crowd_loop() -> AudioStreamWAV:
	return _build_wave(3.0, 92.0, 0.075, true, "crowd")

func _build_wave(duration: float, frequency: float, amplitude: float, looping: bool, kind: String) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var envelope := 1.0
		if not looping:
			envelope = minf(1.0, t * 35.0) * pow(maxf(0.0, 1.0 - t / duration), 1.35)
		var sample := sin(TAU * frequency * t) * 0.48
		sample += sin(TAU * frequency * 1.51 * t) * 0.20
		sample += sin(TAU * frequency * 2.03 * t) * 0.10
		if kind == "crowd":
			var swell := 0.65 + 0.35 * sin(TAU * 0.42 * t)
			var murmur := sin(TAU * 37.0 * t) * sin(TAU * 0.73 * t)
			sample = (sample * 0.28 + murmur * 0.34) * swell
		elif kind == "bat":
			sample += sin(TAU * 1850.0 * t) * 0.18
		elif kind == "boundary":
			sample *= 0.65 + 0.35 * sin(TAU * 7.0 * t)
		sample = clampf(sample * amplitude * envelope, -0.95, 0.95)
		bytes.encode_s16(i * 2, int(sample * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	if looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = count
	return stream
