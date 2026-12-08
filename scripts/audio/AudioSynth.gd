extends Node

const MIX_RATE := 22050
const POOL_SIZE := 14

var _clips: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _last_play_time: Dictionary = {}


func _ready() -> void:
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_build_all_clips()


func play(sfx_name: String, volume_db: float = -6.0, pitch_jitter: float = 0.06, min_interval: float = 0.05) -> void:
	if not GameState.audio_enabled:
		return
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	if not _clips.has(sfx_name):
		return
	var now: float = Time.get_ticks_msec() * 0.001
	var prev: float = float(_last_play_time.get(sfx_name, -999.0))
	if now - prev < min_interval:
		return
	_last_play_time[sfx_name] = now

	var player: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % POOL_SIZE
	player.stream = _clips[sfx_name]
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.play()


func _build_all_clips() -> void:
	_clips["slash"] = _make_sweep(0.14, 520.0, 180.0, 0.35, 0.35)
	_clips["heavy_hit"] = _make_sweep(0.18, 220.0, 65.0, 0.48, 0.45)
	_clips["spear"] = _make_sweep(0.16, 880.0, 340.0, 0.25, 0.30)
	_clips["magic"] = _make_chord(0.24, [523.25, 659.25, 783.99], 0.28, true)
	_clips["ult"] = _make_sweep(0.45, 360.0, 90.0, 0.40, 0.55)
	_clips["shield"] = _make_chord(0.28, [392.0, 523.25, 659.25], 0.30, false)
	_clips["coin"] = _make_two_tone(0.16, 1174.66, 1567.98, 0.28)
	_clips["level_up"] = _make_arpeggio(0.42, [523.25, 659.25, 783.99, 1046.5], 0.30)
	_clips["tower_shot"] = _make_sweep(0.20, 680.0, 210.0, 0.15, 0.36)
	_clips["kill"] = _make_arpeggio(0.55, [392.0, 523.25, 659.25, 783.99], 0.42)
	_clips["gong"] = _make_chord(0.75, [130.81, 196.0, 261.63, 311.13], 0.48, false)
	_clips["ui_click"] = _make_two_tone(0.07, 740.0, 920.0, 0.22)
	_clips["recall"] = _make_arpeggio(0.48, [440.0, 554.37, 659.25, 880.0], 0.25)
	_clips["ping"] = _make_two_tone(0.14, 987.77, 1318.51, 0.28)
	_clips["crit"] = _make_sweep(0.16, 760.0, 260.0, 0.42, 0.44)


func _samples_to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var clamped: float = clampf(samples[i], -1.0, 1.0)
		bytes.encode_s16(i * 2, int(clamped * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _make_sweep(dur: float, f0: float, f1: float, noise_mix: float, amp: float) -> AudioStreamWAV:
	var count := int(dur * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var env: float = sin(minf(t * 10.0, 1.0) * PI * 0.5) * pow(1.0 - t, 1.8)
		var freq: float = lerpf(f0, f1, t)
		phase += TAU * freq / float(MIX_RATE)
		var tone: float = sin(phase) * (1.0 - noise_mix)
		var noise: float = randf_range(-1.0, 1.0) * noise_mix
		samples[i] = (tone + noise) * env * amp
	return _samples_to_wav(samples)


func _make_two_tone(dur: float, f0: float, f1: float, amp: float) -> AudioStreamWAV:
	var count := int(dur * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var freq: float = f0 if t < 0.45 else f1
		var env: float = pow(1.0 - t, 1.4)
		phase += TAU * freq / float(MIX_RATE)
		samples[i] = sin(phase) * env * amp
	return _samples_to_wav(samples)


func _make_chord(dur: float, freqs: Array, amp: float, shimmer: bool) -> AudioStreamWAV:
	var count := int(dur * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var inv_n: float = 1.0 / maxf(1.0, float(freqs.size()))
	for i in count:
		var t: float = float(i) / float(count)
		var sec: float = float(i) / float(MIX_RATE)
		var env: float = minf(t * 14.0, 1.0) * pow(1.0 - t, 1.6)
		var v := 0.0
		for f in freqs:
			var mod: float = 1.0 + (0.015 * sin(sec * 24.0) if shimmer else 0.0)
			v += sin(TAU * float(f) * mod * sec)
		samples[i] = v * inv_n * env * amp
	return _samples_to_wav(samples)


func _make_arpeggio(dur: float, freqs: Array, amp: float) -> AudioStreamWAV:
	var count := int(dur * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var n: int = maxi(1, freqs.size())
	for i in count:
		var t: float = float(i) / float(count)
		var sec: float = float(i) / float(MIX_RATE)
		var idx: int = mini(n - 1, int(t * float(n)))
		var local_t: float = fmod(t * float(n), 1.0)
		var env: float = minf(local_t * 16.0, 1.0) * pow(1.0 - local_t, 1.2) * (1.0 - t * 0.3)
		var f: float = float(freqs[idx])
		samples[i] = (sin(TAU * f * sec) + 0.3 * sin(TAU * f * 2.0 * sec)) * 0.75 * env * amp
	return _samples_to_wav(samples)
