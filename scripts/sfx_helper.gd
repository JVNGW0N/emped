class_name SfxHelper
extends RefCounted

const SAMPLE_RATE := 22050
const POOL_SIZE := 12
const DEBOUNCE_MS := 30
static var _cache: Dictionary = {}
static var _pool: Array[AudioStreamPlayer] = []
static var _pool_idx: int = 0
static var _last_play_ms: Dictionary = {}

static func prewarm() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for sfx_key in [
		"hit_light", "hit_heavy", "guard", "parry", "dash", "jump",
		"special", "guard_break", "step", "ko", "ukemi", "heal",
		"pickup", "bomb"
	]:
		_get_stream(sfx_key)

static func play(parent: Node, sfx_name: String, volume_db: float = -8.0, pitch_scale: float = 1.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	if DisplayServer.get_name() == "headless":
		return
	var now_ms := Time.get_ticks_msec()
	if _last_play_ms.has(sfx_name) and (now_ms - int(_last_play_ms[sfx_name])) < DEBOUNCE_MS:
		return
	_last_play_ms[sfx_name] = now_ms
	var stream := _get_stream(sfx_name)
	if stream == null:
		return
	var tree := parent.get_tree()
	var host_root: Node = tree.root if (tree != null and tree.root != null) else parent
	var idx := _pool_idx % POOL_SIZE
	_pool_idx = (_pool_idx + 1) % POOL_SIZE
	while _pool.size() <= idx:
		_pool.append(null)
	var player: AudioStreamPlayer = _pool[idx]
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		player = AudioStreamPlayer.new()
		host_root.add_child(player)
		_pool[idx] = player
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()

static func _get_stream(sfx_name: String) -> AudioStreamWAV:
	if _cache.has(sfx_name):
		return _cache[sfx_name]
	var wav: AudioStreamWAV = null
	match sfx_name:
		"hit_light":
			wav = _synth_impact(0.09, 260.0, 90.0, 0.55)
		"hit_heavy":
			wav = _synth_impact(0.18, 175.0, 42.0, 0.75)
		"hit_counter":
			wav = _synth_tone_burst(0.22, 520.0, 1080.0, 0.45)
		"guard":
			wav = _synth_metallic(0.11, 820.0, 1240.0)
		"dash":
			wav = _synth_whoosh(0.14, 0.42)
		"jump":
			wav = _synth_tone_burst(0.11, 240.0, 560.0, 0.1)
		"special":
			wav = _synth_tone_burst(0.24, 320.0, 780.0, 0.35)
		"guard_break":
			wav = _synth_impact(0.30, 680.0, 75.0, 0.85)
		"grab":
			wav = _synth_tone_burst(0.12, 180.0, 340.0, 0.25)
		"wall_bounce":
			wav = _synth_impact(0.22, 140.0, 48.0, 0.72)
		"ukemi":
			wav = _synth_tone_burst(0.14, 420.0, 960.0, 0.12)
		"tag":
			wav = _synth_tone_burst(0.16, 360.0, 880.0, 0.15)
		"charge":
			wav = _synth_tone_burst(0.18, 220.0, 520.0, 0.18)
		"ko":
			wav = _synth_impact(0.38, 150.0, 32.0, 0.85)
		_:
			wav = _synth_impact(0.08, 220.0, 80.0, 0.4)
	_cache[sfx_name] = wav
	return wav

static func _make_wav(samples: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = samples
	return wav

static func _synth_impact(duration: float, start_hz: float, end_hz: float, noise_mix: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(start_hz * 100.0 + duration * 1000.0)
	for i in n:
		var t := float(i) / float(n)
		var env := pow(1.0 - t, 2.2)
		var hz := lerpf(start_hz, end_hz, pow(t, 0.65))
		phase += TAU * hz / float(SAMPLE_RATE)
		var tone := sin(phase)
		var noise := rng.randf_range(-1.0, 1.0)
		var val := clampf((tone * (1.0 - noise_mix) + noise * noise_mix) * env * 0.9, -1.0, 1.0)
		var s := int(round(val * 32767.0))
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _make_wav(data)

static func _synth_tone_burst(duration: float, start_hz: float, end_hz: float, noise_mix: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(end_hz * 17.0)
	for i in n:
		var t := float(i) / float(n)
		var env := sin(minf(t * 8.0, 1.0) * PI * 0.5) * pow(1.0 - t, 1.5)
		var hz := lerpf(start_hz, end_hz, t)
		phase += TAU * hz / float(SAMPLE_RATE)
		var tone := sin(phase) * 0.7 + sin(phase * 2.0) * 0.3
		var noise := rng.randf_range(-1.0, 1.0)
		var val := clampf((tone * (1.0 - noise_mix) + noise * noise_mix) * env * 0.85, -1.0, 1.0)
		var s := int(round(val * 32767.0))
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _make_wav(data)

static func _synth_metallic(duration: float, hz_a: float, hz_b: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / float(n)
		var env := pow(1.0 - t, 2.6)
		var sec := float(i) / float(SAMPLE_RATE)
		var val := clampf((sin(TAU * hz_a * sec) * 0.5 + sin(TAU * hz_b * sec) * 0.5) * env * 0.85, -1.0, 1.0)
		var s := int(round(val * 32767.0))
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _make_wav(data)

static func _synth_whoosh(duration: float, amp: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var lp := 0.0
	for i in n:
		var t := float(i) / float(n)
		var env := sin(t * PI) * pow(1.0 - t * 0.5, 1.2)
		var raw := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw, 0.25 + 0.35 * (1.0 - t))
		var val := clampf(lp * env * amp * 1.8, -1.0, 1.0)
		var s := int(round(val * 32767.0))
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _make_wav(data)

