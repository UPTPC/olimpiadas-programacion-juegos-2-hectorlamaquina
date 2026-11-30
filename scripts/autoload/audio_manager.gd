extends Node
## Sintetizador procedural de audio para terror y efectos tactiles de mesa.
## No utiliza archivos externos de audio: 100% libre de propiedad intelectual de terceros.

const SAMPLE_RATE := 22050.0

var _drone_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _rain_bus_idx: int = -1
var _rain_lpf: AudioEffectLowPassFilter
var _drone_phase: float = 0.0
var _drone_lfo: float = 0.0


func _ready() -> void:
	_setup_rain_bus()
	_setup_drone()
	_setup_sfx()


func _setup_rain_bus() -> void:
	_rain_bus_idx = AudioServer.get_bus_index("Rain")
	if _rain_bus_idx == -1:
		AudioServer.add_bus()
		_rain_bus_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_rain_bus_idx, "Rain")
		AudioServer.set_bus_send(_rain_bus_idx, "Master")
	_rain_lpf = AudioEffectLowPassFilter.new()
	_rain_lpf.cutoff_hz = 1600.0
	_rain_lpf.resonance = 0.5
	AudioServer.add_bus_effect(_rain_bus_idx, _rain_lpf, 0)


func _process(_delta: float) -> void:
	_fill_drone_buffer()


func _setup_drone() -> void:
	_drone_player = AudioStreamPlayer.new()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = SAMPLE_RATE
	stream.buffer_length = 0.25
	_drone_player.stream = stream
	_drone_player.volume_db = -18.0
	add_child(_drone_player)
	_drone_player.play()


func _setup_sfx() -> void:
	_sfx_player = AudioStreamPlayer.new()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = SAMPLE_RATE
	stream.buffer_length = 0.35
	_sfx_player.stream = stream
	_sfx_player.volume_db = -8.0
	add_child(_sfx_player)


func _fill_drone_buffer() -> void:
	if _drone_player == null or not _drone_player.playing:
		return
	var playback := _drone_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	var frames_available: int = playback.get_frames_available()
	var base_freq: float = 54.0 if GameState.power_on else 38.0
	for i in range(frames_available):
		_drone_lfo += 0.35 / SAMPLE_RATE
		var mod: float = sin(_drone_lfo * TAU) * 3.5
		_drone_phase = fmod(_drone_phase + (base_freq + mod) / SAMPLE_RATE, 1.0)
		var sample: float = sin(_drone_phase * TAU) * 0.35 + sin(_drone_phase * TAU * 1.5) * 0.15
		playback.push_frame(Vector2(sample, sample))


func _play_burst(duration: float, freq_start: float, freq_end: float, noise_mix: float) -> void:
	if _sfx_player == null:
		return
	_sfx_player.play()
	var playback := _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	var total_frames: int = int(SAMPLE_RATE * duration)
	var phase: float = 0.0
	for i in range(total_frames):
		var t: float = float(i) / float(max(1, total_frames))
		var env: float = pow(1.0 - t, 2.0)
		var freq: float = lerp(freq_start, freq_end, t)
		phase = fmod(phase + freq / SAMPLE_RATE, 1.0)
		var tone: float = sin(phase * TAU)
		var noise: float = randf_range(-1.0, 1.0)
		var sample: float = lerp(tone, noise, noise_mix) * env * 0.65
		playback.push_frame(Vector2(sample, sample))


func play_dice_roll() -> void:
	_play_burst(0.18, 420.0, 160.0, 0.72)


func play_card_snap() -> void:
	_play_burst(0.10, 680.0, 220.0, 0.55)


func play_switch_click() -> void:
	_play_burst(0.07, 920.0, 310.0, 0.45)


func play_power_down() -> void:
	_play_burst(0.32, 240.0, 42.0, 0.25)


func play_door_knock() -> void:
	_play_burst(0.22, 115.0, 55.0, 0.40)


func play_entity_sting() -> void:
	_play_burst(0.34, 180.0, 68.0, 0.35)


func play_tape_static() -> void:
	_play_burst(0.28, 320.0, 140.0, 0.85)


func play_shadow_banish() -> void:
	_play_burst(0.26, 520.0, 95.0, 0.50)


func play_voice_blip(is_entity: bool) -> void:
	if is_entity:
		_play_burst(0.055, 88.0, 62.0, 0.25)
	else:
		_play_burst(0.04, 290.0, 240.0, 0.12)


func play_jumpscare_scream() -> void:
	if _sfx_player == null:
		return
	var prev_db: float = _sfx_player.volume_db
	_sfx_player.volume_db = 0.0
	_play_burst(0.85, 860.0, 145.0, 0.68)
	get_tree().create_timer(0.9).timeout.connect(func():
		if _sfx_player:
			_sfx_player.volume_db = prev_db
	)


func play_phone_ring() -> void:
	_play_burst(0.32, 940.0, 880.0, 0.05)


func play_phone_hangup() -> void:
	_play_burst(0.22, 440.0, 420.0, 0.02)


func play_door_creak(opening: bool) -> void:
	if opening:
		_play_burst(0.24, 150.0, 235.0, 0.42)
	else:
		_play_burst(0.18, 210.0, 75.0, 0.55)


func set_rain_occlusion(volume_db: float, cutoff_hz: float) -> void:
	if _rain_bus_idx >= 0:
		AudioServer.set_bus_volume_db(_rain_bus_idx, volume_db)
	if _rain_lpf:
		_rain_lpf.cutoff_hz = clampf(cutoff_hz, 320.0, 18500.0)


func create_rain_stream(duration_sec: float = 4.0) -> AudioStreamWAV:
	var rate: int = int(SAMPLE_RATE)
	var total: int = rate * int(duration_sec)
	var fade_frames: int = int(rate * 0.25)
	var raw: PackedFloat32Array = PackedFloat32Array()
	raw.resize(total + fade_frames)

	var brown: float = 0.0
	var b0: float = 0.0
	var b1: float = 0.0
	var b2: float = 0.0
	var drop_env: float = 0.0
	for i in range(total + fade_frames):
		var white: float = randf_range(-1.0, 1.0)
		brown = clampf(brown * 0.96 + white * 0.08, -1.0, 1.0)
		b0 = 0.997 * b0 + white * 0.029
		b1 = 0.985 * b1 + white * 0.032
		b2 = 0.950 * b2 + white * 0.048
		var pink: float = (b0 + b1 + b2 + white * 0.14) * 0.28
		if randf() < 0.0022:
			drop_env = randf_range(0.18, 0.42)
		drop_env *= 0.975
		var drop_pop: float = white * drop_env
		raw[i] = clampf(brown * 0.52 + pink * 0.65 + drop_pop * 0.45, -0.95, 0.95)

	var data := PackedByteArray()
	data.resize(total * 2)
	for i in range(total):
		var sample: float = raw[i]
		if i < fade_frames:
			var w: float = float(i) / float(fade_frames)
			sample = lerpf(raw[total + i], raw[i], w)
		data.encode_s16(i * 2, clampi(int(sample * 24000.0), -32768, 32767))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total
	wav.data = data
	return wav


func create_phone_ring_stream() -> AudioStreamWAV:
	var rate: int = int(SAMPLE_RATE)
	var duration: float = 1.05
	var total: int = int(rate * duration)
	var data := PackedByteArray()
	data.resize(total * 2)
	for i in range(total):
		var t: float = float(i) / float(rate)
		var active: bool = (t < 0.36) or (t >= 0.52 and t < 0.90)
		var sample: float = 0.0
		if active:
			var pulse_lfo: float = 0.5 + 0.5 * sin(t * TAU * 20.0)
			var carrier: float = sin(t * TAU * 440.0) * 0.5 + sin(t * TAU * 480.0) * 0.5
			var harmonic: float = sin(t * TAU * 1320.0) * 0.18
			sample = (carrier + harmonic) * (0.45 + 0.55 * pulse_lfo) * 0.65
		data.encode_s16(i * 2, clampi(int(sample * 26000.0), -32768, 32767))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = data
	return wav
