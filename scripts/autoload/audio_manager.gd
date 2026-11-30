extends Node
## Sintetizador procedural de audio para terror y efectos tactiles de mesa.
## No utiliza archivos externos de audio: 100% libre de propiedad intelectual de terceros.

const SAMPLE_RATE := 22050.0

var _drone_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _drone_phase: float = 0.0
var _drone_lfo: float = 0.0


func _ready() -> void:
	_setup_drone()
	_setup_sfx()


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
