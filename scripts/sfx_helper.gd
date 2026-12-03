class_name SfxHelper
extends RefCounted

const SAMPLE_RATE := 22050
const POOL_SIZE := 12
const DEBOUNCE_MS := 30

# 22종 신규/업그레이드 .ogg SFX + 기존 전투 .ogg SFX 우선 매핑 (없으면 아래 프로시저럴 신스 폴백)
const EXTERNAL_SFX_PATHS: Dictionary = {
	# Combat & Mechanics (11 core + legacy combat aliases)
	"hit_light": "res://assets/audio/sfx/hit_light.ogg",
	"hit_light_alt": "res://assets/audio/sfx/hit_light_alt.ogg",
	"hit_medium": "res://assets/audio/sfx/hit_medium.ogg",
	"hit_heavy": "res://assets/audio/sfx/hit_heavy.ogg",
	"hit_critical": "res://assets/audio/sfx/hit_heavy.ogg",
	"ground_bounce": "res://assets/audio/sfx/ground_bounce.ogg",
	"screw_spin": "res://assets/audio/sfx/screw_spin.ogg",
	"wall_bounce": "res://assets/audio/sfx/wall_bounce.ogg",
	"vv_escape": "res://assets/audio/sfx/vv_escape.ogg",
	"guard": "res://assets/audio/sfx/guard.ogg",
	"guard_counter": "res://assets/audio/sfx/guard_counter.ogg",
	"hit_counter": "res://assets/audio/sfx/guard_counter.ogg",
	"counter_break": "res://assets/audio/sfx/guard_counter.ogg",
	"guard_break": "res://assets/audio/sfx/guard_break.ogg",
	"slash": "res://assets/audio/sfx/slash.ogg",
	"dash": "res://assets/audio/sfx/slash.ogg",
	"awakening": "res://assets/audio/sfx/awakening.ogg",
	"awakening_stage2": "res://assets/audio/sfx/awakening.ogg",
	"special": "res://assets/audio/sfx/awakening.ogg",
	"ko": "res://assets/audio/sfx/ko.ogg",
	"ko_gong": "res://assets/audio/sfx/ko_gong.ogg",
	# Gacha & Legendary Emote Flex (9)
	"gacha_shake": "res://assets/audio/sfx/gacha_shake.ogg",
	"gacha_open_common": "res://assets/audio/sfx/gacha_open_common.ogg",
	"gacha_open_rare": "res://assets/audio/sfx/gacha_open_rare.ogg",
	"gacha_open_epic": "res://assets/audio/sfx/gacha_open_epic.ogg",
	"gacha_open_legendary": "res://assets/audio/sfx/gacha_open_legendary.ogg",
	"emote_taunt_spark": "res://assets/audio/sfx/emote_taunt_spark.ogg",
	"emote_legendary_crown": "res://assets/audio/sfx/emote_legendary_crown.ogg",
	"emote_legendary_thunder": "res://assets/audio/sfx/emote_legendary_thunder.ogg",
	"emote_legendary_dance": "res://assets/audio/sfx/emote_legendary_dance.ogg",
	# CEO Seed Meme Emotes (2 Original Copyright-Safe Loop Beats)
	"emote_take_the_l": "res://assets/audio/sfx/emote_take_the_l.ogg",
	"emote_cream_cheese_honey": "res://assets/audio/sfx/emote_cream_cheese_honey.ogg",
}

const REQUIRED_SFX_KEYS: Array[String] = [
	"hit_light", "hit_light_alt", "hit_medium", "hit_heavy",
	"ground_bounce", "screw_spin", "wall_bounce", "vv_escape",
	"guard", "guard_counter", "guard_break",
	"gacha_shake", "gacha_open_common", "gacha_open_rare", "gacha_open_epic", "gacha_open_legendary",
	"emote_taunt_spark", "emote_legendary_crown", "emote_legendary_thunder", "emote_legendary_dance",
	"emote_take_the_l", "emote_cream_cheese_honey",
]

static var master_volume_db_offset: float = 0.0
static var muted: bool = false

static var _cache: Dictionary = {}
static var _ext_cache: Dictionary = {}
static var _pool: Array[AudioStreamPlayer] = []
static var _pool_idx: int = 0
static var _last_play_ms: Dictionary = {}
static var _light_alt_toggle: bool = false

static func set_master_volume_linear(vol: float) -> void:
	var clamped := clampf(vol, 0.0, 1.0)
	if clamped <= 0.0005:
		master_volume_db_offset = -80.0
	else:
		master_volume_db_offset = clampf(linear_to_db(clamped), -60.0, 6.0)

static func get_master_volume_linear() -> float:
	if master_volume_db_offset <= -59.5:
		return 0.0
	return clampf(db_to_linear(master_volume_db_offset), 0.0, 1.0)

static func set_muted(is_muted_val: bool) -> void:
	muted = is_muted_val

static func is_muted() -> bool:
	return muted

static func get_required_sfx_keys() -> Array[String]:
	return REQUIRED_SFX_KEYS.duplicate()

static func get_sfx_stream(sfx_name: String) -> AudioStream:
	return _resolve_play_stream(sfx_name)

static func clear_cache() -> void:
	_cache.clear()
	_ext_cache.clear()

static func prewarm() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for sfx_key in REQUIRED_SFX_KEYS:
		_resolve_play_stream(sfx_key)
	for sfx_key in [
		"hit_critical", "hit_counter",
		"awakening", "awakening_stage2",
		"cancel_flash", "boss_enrage_warn", "boss_enrage_burst", "counter_break", "boss_telegraph_boom",
		"pve_victory", "rank_stamp",
		"slash", "dash", "jump", "special", "grab", "ukemi", "tag", "charge", "ko", "ko_gong"
	]:
		_resolve_play_stream(sfx_key)

static func is_using_external_sfx(sfx_name: String) -> bool:
	return _get_external_stream(sfx_name) != null

static func play(parent: Node, sfx_name: String, volume_db: float = -8.0, pitch_scale: float = 1.0) -> void:
	if muted or master_volume_db_offset <= -59.5:
		return
	if parent == null or not is_instance_valid(parent):
		return
	if DisplayServer.get_name() == "headless":
		return
	var now_ms := Time.get_ticks_msec()
	if _last_play_ms.has(sfx_name) and (now_ms - int(_last_play_ms[sfx_name])) < DEBOUNCE_MS:
		return
	_last_play_ms[sfx_name] = now_ms

	var resolved_key := sfx_name
	if sfx_name == "hit_light" and _get_external_stream("hit_light_alt") != null:
		_light_alt_toggle = not _light_alt_toggle
		if _light_alt_toggle:
			resolved_key = "hit_light_alt"

	var stream: AudioStream = _resolve_play_stream(resolved_key)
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
	player.volume_db = clampf(volume_db + master_volume_db_offset, -80.0, 6.0)
	player.pitch_scale = pitch_scale
	player.play()

static func _get_external_stream(sfx_name: String) -> AudioStream:
	if _ext_cache.has(sfx_name):
		var cached = _ext_cache[sfx_name]
		return cached as AudioStream if cached is AudioStream else null
	var candidates: Array[String] = []
	if EXTERNAL_SFX_PATHS.has(sfx_name):
		candidates.append(str(EXTERNAL_SFX_PATHS[sfx_name]))
	var direct := "res://assets/audio/sfx/%s.ogg" % sfx_name
	if not (direct in candidates):
		candidates.append(direct)

	var found: AudioStream = null
	for path in candidates:
		var stream: AudioStream = null
		if ResourceLoader.exists(path):
			var res := ResourceLoader.load(path)
			if res is AudioStream:
				stream = res as AudioStream
		elif not OS.has_feature("web") and path.ends_with(".ogg"):
			var abs_path := ProjectSettings.globalize_path(path)
			if FileAccess.file_exists(abs_path):
				stream = AudioStreamOggVorbis.load_from_file(abs_path)
		if stream != null:
			if stream is AudioStreamOggVorbis:
				(stream as AudioStreamOggVorbis).loop = false
			elif stream is AudioStreamWAV:
				(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
			elif "loop" in stream:
				stream.set("loop", false)
			found = stream
			break
	_ext_cache[sfx_name] = found
	return found

static func _resolve_play_stream(sfx_name: String) -> AudioStream:
	var ext := _get_external_stream(sfx_name)
	if ext != null:
		return ext
	return _get_stream(sfx_name)

static func _get_stream(sfx_name: String) -> AudioStreamWAV:
	if _cache.has(sfx_name):
		return _cache[sfx_name]
	var wav: AudioStreamWAV = null
	match sfx_name:
		"hit_light":
			wav = _synth_punch_impact(0.105, 340.0, 95.0, 1750.0, 0.42, 1.50, 0.005, 0.0)
		"hit_light_alt":
			wav = _synth_punch_impact(0.115, 380.0, 105.0, 1950.0, 0.44, 1.55, 0.006, 0.05)
		"hit_medium":
			wav = _synth_punch_impact(0.155, 240.0, 62.0, 1980.0, 0.48, 1.72, 0.008, 0.18)
		"hit_heavy":
			wav = _synth_punch_impact(0.21, 155.0, 38.0, 2350.0, 0.56, 1.95, 0.010, 0.30)
		"hit_critical":
			wav = _synth_critical_impact(0.30)
		"hit_counter", "guard_counter":
			wav = _synth_counter_break(0.32)
		"guard":
			wav = _synth_metallic_guard(0.14)
		"dash", "slash":
			wav = _synth_whoosh(0.14, 0.42)
		"jump":
			wav = _synth_tone_burst(0.11, 240.0, 560.0, 0.1)
		"special":
			wav = _synth_tone_burst(0.24, 320.0, 780.0, 0.35)
		"guard_break":
			wav = _synth_guard_shatter(0.34)
		"awakening":
			wav = _synth_awakening(0.52, false)
		"awakening_stage2":
			wav = _synth_awakening(0.62, true)
		"grab":
			wav = _synth_tone_burst(0.12, 180.0, 340.0, 0.25)
		"ground_bounce":
			wav = _synth_punch_impact(0.20, 130.0, 42.0, 920.0, 0.52, 1.75, 0.008, 0.25)
		"screw_spin":
			wav = _synth_tone_burst(0.28, 340.0, 1120.0, 0.38)
		"wall_bounce":
			wav = _synth_wall_slam(0.26)
		"vv_escape":
			wav = _synth_tone_burst(0.20, 520.0, 1360.0, 0.18)
		"cancel_flash":
			wav = _synth_tone_burst(0.09, 640.0, 1320.0, 0.22)
		"ukemi":
			wav = _synth_tone_burst(0.14, 420.0, 960.0, 0.12)
		"tag":
			wav = _synth_tone_burst(0.16, 360.0, 880.0, 0.15)
		"charge":
			wav = _synth_tone_burst(0.18, 220.0, 520.0, 0.18)
		"gacha_shake":
			wav = _synth_tone_burst(0.24, 320.0, 540.0, 0.35)
		"gacha_open_common":
			wav = _synth_tone_burst(0.28, 523.25, 783.99, 0.08)
		"gacha_open_rare":
			wav = _synth_pve_victory(0.45)
		"gacha_open_epic":
			wav = _synth_pve_victory(0.58)
		"gacha_open_legendary":
			wav = _synth_pve_victory(0.75)
		"emote_taunt_spark":
			wav = _synth_tone_burst(0.22, 660.0, 1480.0, 0.12)
		"emote_legendary_crown", "emote_legendary_dance", "emote_take_the_l", "emote_cream_cheese_honey":
			wav = _synth_pve_victory(0.60)
		"emote_legendary_thunder":
			wav = _synth_awakening(0.56, true)
		"boss_enrage_warn":
			wav = _synth_boss_enrage_warn(0.76)
		"boss_enrage_burst":
			wav = _synth_boss_enrage_burst(0.56)
		"counter_break":
			wav = _synth_counter_break(0.36)
		"boss_telegraph_boom":
			wav = _synth_punch_impact(0.30, 125.0, 30.0, 1950.0, 0.58, 2.05, 0.010, 0.34)
		"pve_victory":
			wav = _synth_pve_victory(0.54)
		"rank_stamp":
			wav = _synth_punch_impact(0.24, 165.0, 42.0, 2200.0, 0.45, 1.85, 0.008, 0.25)
		"ko", "ko_gong":
			wav = _synth_punch_impact(0.38, 145.0, 30.0, 2100.0, 0.62, 2.20, 0.012, 0.35)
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

static func _synth_punch_impact(
	duration: float,
	body_start_hz: float,
	body_end_hz: float,
	crack_hz: float,
	noise_mix: float,
	drive: float,
	crack_sec: float,
	mid_crunch: float
) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	var body_phase := 0.0
	var crack_phase := 0.0
	var mid_phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(body_start_hz * 37.0 + crack_hz * 13.0 + duration * 1000.0)
	var lp_noise := 0.0
	for i in n:
		var sec := float(i) / float(SAMPLE_RATE)
		var t := float(i) / float(n)
		var body_env := pow(1.0 - t, 1.85)
		var body_hz := lerpf(body_start_hz, body_end_hz, pow(t, 0.42))
		body_phase += TAU * body_hz / float(SAMPLE_RATE)
		var body := sin(body_phase) * 0.85 + sin(body_phase * 2.0) * 0.15

		var crack_env := exp(-sec / maxf(crack_sec, 0.002))
		var c_hz := lerpf(crack_hz, crack_hz * 0.28, clampf(sec / maxf(crack_sec * 3.0, 0.01), 0.0, 1.0))
		crack_phase += TAU * c_hz / float(SAMPLE_RATE)
		var crack := sin(crack_phase) * crack_env * 0.72

		var mid := 0.0
		if mid_crunch > 0.0:
			var m_hz := lerpf(480.0, 135.0, pow(t, 0.55))
			mid_phase += TAU * m_hz / float(SAMPLE_RATE)
			mid = (sin(mid_phase) + sin(mid_phase * 3.0) * 0.35) * pow(1.0 - t, 2.5) * mid_crunch

		var raw_n := rng.randf_range(-1.0, 1.0)
		lp_noise = lerpf(lp_noise, raw_n, 0.55 if sec < crack_sec * 2.5 else 0.20)
		var noise := lp_noise * (crack_env * 0.65 + pow(1.0 - t, 2.4) * 0.35)

		var mixed := body * body_env * (1.0 - noise_mix * 0.45) + noise * noise_mix + crack + mid
		var val := clampf(tanh(mixed * drive) * 0.96, -1.0, 1.0)
		var s := int(round(val * 32767.0))
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _make_wav(data)

static func _synth_critical_impact(duration: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	var sub_phase := 0.0
	var crack_phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	var lp := 0.0
	for i in n:
		var sec := float(i) / float(SAMPLE_RATE)
		var t := float(i) / float(n)
		var sub_hz := lerpf(135.0, 30.0, pow(t, 0.38))
		sub_phase += TAU * sub_hz / float(SAMPLE_RATE)
		var sub := sin(sub_phase) * pow(1.0 - t, 1.5) * 0.92

		# Double-punch shock transient (0ms + 18ms secondary slam)
		var hit1 := exp(-sec / 0.008)
		var hit2 := exp(-absf(sec - 0.018) / 0.010) * (1.0 if sec >= 0.016 else 0.0)
		var c_hz := lerpf(3200.0, 680.0, clampf(sec / 0.045, 0.0, 1.0))
		crack_phase += TAU * c_hz / float(SAMPLE_RATE)
		var crack := sin(crack_phase) * (hit1 * 0.78 + hit2 * 0.65)

		# Shimmering anime critical energy chime
		var chime_env := exp(-sec / 0.085) * (1.0 - t)
		var chime := (sin(TAU * 1120.0 * sec) * 0.55 + sin(TAU * 1680.0 * sec) * 0.45) * chime_env * 0.42

		var raw := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw, 0.65 if sec < 0.04 else 0.18)
		var noise := lp * (hit1 * 0.7 + hit2 * 0.5 + pow(1.0 - t, 2.2) * 0.35) * 0.58

		var val := clampf(tanh((sub + crack + chime + noise) * 2.35) * 0.97, -1.0, 1.0)
		var s := int(round(val * 32767.0))
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _make_wav(data)

static func _synth_metallic_guard(duration: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	var knock_phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7711
	for i in n:
		var sec := float(i) / float(SAMPLE_RATE)
		var t := float(i) / float(n)
		# Solid 5ms shield thud so guarding feels weighty
		var k_hz := lerpf(240.0, 90.0, clampf(sec / 0.035, 0.0, 1.0))
		knock_phase += TAU * k_hz / float(SAMPLE_RATE)
		var knock := sin(knock_phase) * exp(-sec / 0.018) * 0.62

		# 4 inharmonic metallic shield partials
		var ring_env := pow(1.0 - t, 2.3)
		var partials := (
			sin(TAU * 780.0 * sec) * 0.34
			+ sin(TAU * 1190.0 * sec) * 0.30
			+ sin(TAU * 1840.0 * sec) * 0.22
			+ sin(TAU * 2650.0 * sec) * 0.14
		) * ring_env * 0.82
		var spark := rng.randf_range(-1.0, 1.0) * exp(-sec / 0.006) * 0.32

		var val := clampf(tanh((knock + partials + spark) * 1.40) * 0.94, -1.0, 1.0)
		var s := int(round(val * 32767.0))
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _make_wav(data)

static func _synth_guard_shatter(duration: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	var sub_phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5533
	for i in n:
		var sec := float(i) / float(SAMPLE_RATE)
		var t := float(i) / float(n)
		var sub_hz := lerpf(165.0, 32.0, pow(t, 0.45))
		sub_phase += TAU * sub_hz / float(SAMPLE_RATE)
		var sub := sin(sub_phase) * pow(1.0 - t, 1.55) * 0.85

		# 3 staggered crystal-shatter bursts at 0ms, 35ms, 75ms
		var b0 := exp(-sec / 0.018)
		var b1 := exp(-maxf(sec - 0.035, 0.0) / 0.024) if sec >= 0.035 else 0.0
		var b2 := exp(-maxf(sec - 0.075, 0.0) / 0.032) if sec >= 0.075 else 0.0
		var shard_env := b0 * 0.75 + b1 * 0.58 + b2 * 0.42
		var shards := (
			sin(TAU * 1420.0 * sec) * 0.35
			+ sin(TAU * 2180.0 * sec) * 0.35
			+ sin(TAU * 3310.0 * sec) * 0.30
		) * shard_env * 0.65
		var noise := rng.randf_range(-1.0, 1.0) * (shard_env * 0.55 + pow(1.0 - t, 2.2) * 0.25)

		var val := clampf(tanh((sub + shards + noise) * 2.10) * 0.96, -1.0, 1.0)
		var s := int(round(val * 32767.0))
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _make_wav(data)

static func _synth_awakening(duration: float, stage2: bool) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	var sweep_phase := 0.0
	var boom_phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 8844 if stage2 else 8822
	var lp := 0.0
	var root_hz := 392.0 if stage2 else 330.0
	for i in n:
		var sec := float(i) / float(SAMPLE_RATE)
		var t := float(i) / float(n)
		var val_acc := 0.0

		# Stage A (0..95ms): Rising chakra / haki suction sweep
		if sec < 0.095:
			var st := sec / 0.095
			var s_hz := lerpf(180.0, 960.0 if stage2 else 880.0, st * st)
			sweep_phase += TAU * s_hz / float(SAMPLE_RATE)
			var raw := rng.randf_range(-1.0, 1.0)
			lp = lerpf(lp, raw, 0.35)
			val_acc += (sin(sweep_phase) * 0.55 + lp * 0.45) * sin(st * PI * 0.5) * 0.72

		# Stage B (90ms..end): Lightning sub-bass detonation + heroic power chord
		if sec >= 0.088:
			var bt := clampf((sec - 0.088) / maxf(duration - 0.088, 0.05), 0.0, 1.0)
			var b_sec := sec - 0.088
			var b_hz := lerpf(125.0 if stage2 else 115.0, 32.0, pow(bt, 0.35))
			boom_phase += TAU * b_hz / float(SAMPLE_RATE)
			var boom := sin(boom_phase) * pow(1.0 - bt, 1.55) * 0.88

			var raw2 := rng.randf_range(-1.0, 1.0)
			lp = lerpf(lp, raw2, 0.50 if b_sec < 0.04 else 0.14)
			var thunder := lp * exp(-b_sec / 0.055) * 0.60

			var vib := 1.0 + sin(TAU * 6.5 * b_sec) * 0.008
			var chord_env := sin(minf(b_sec / 0.025, 1.0) * PI * 0.5) * pow(1.0 - bt, 1.25)
			var chord := (
				sin(TAU * root_hz * vib * b_sec) * 0.34
				+ sin(TAU * root_hz * 1.5 * vib * b_sec) * 0.30
				+ sin(TAU * root_hz * 2.0 * vib * b_sec) * 0.22
				+ sin(TAU * root_hz * 3.0 * vib * b_sec) * 0.14
			) * chord_env * (0.78 if stage2 else 0.68)

			val_acc += boom + thunder + chord

		var val := clampf(tanh(val_acc * (2.05 if stage2 else 1.85)) * 0.96, -1.0, 1.0)
		var s := int(round(val * 32767.0))
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _make_wav(data)

static func _synth_wall_slam(duration: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	var sub_phase := 0.0
	var crack_phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 6161
	var lp := 0.0
	for i in n:
		var sec := float(i) / float(SAMPLE_RATE)
		var t := float(i) / float(n)
		var sub_hz := lerpf(125.0, 34.0, pow(t, 0.42))
		sub_phase += TAU * sub_hz / float(SAMPLE_RATE)
		var sub := sin(sub_phase) * pow(1.0 - t, 1.65) * 0.92

		var f_sec := maxf(sec - 0.022, 0.0)
		var frac_env := exp(-f_sec / 0.042) if sec >= 0.022 else 0.0
		var frac_hz := lerpf(640.0, 185.0, clampf(f_sec / 0.08, 0.0, 1.0))
		crack_phase += TAU * frac_hz / float(SAMPLE_RATE)
		var fracture := sin(crack_phase) * frac_env * 0.55

		var raw := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw, 0.45 if sec < 0.06 else 0.16)
		var rubble := lp * (exp(-sec / 0.015) * 0.65 + frac_env * 0.55)

		var val := clampf(tanh((sub + fracture + rubble) * 2.0) * 0.96, -1.0, 1.0)
		var s := int(round(val * 32767.0))
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _make_wav(data)

static func _synth_boss_enrage_warn(duration: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	var siren_phase := 0.0
	var growl_phase := 0.0
	for i in n:
		var sec := float(i) / float(SAMPLE_RATE)
		var t := float(i) / float(n)
		# Escalating warning siren + low boss roar growl
		var siren_hz := lerpf(320.0, 880.0, pow(t, 1.25)) * (1.0 + 0.06 * sin(TAU * 11.0 * sec))
		siren_phase += TAU * siren_hz / float(SAMPLE_RATE)
		var pulse := 0.55 + 0.45 * sin(TAU * lerpf(4.0, 10.0, t) * sec)
		var siren := (sin(siren_phase) * 0.65 + sin(siren_phase * 2.0) * 0.35) * pulse * 0.58

		var g_hz := lerpf(95.0, 145.0, t)
		growl_phase += TAU * g_hz / float(SAMPLE_RATE)
		var growl := tanh((sin(growl_phase) + sin(growl_phase * 1.5) * 0.55) * 1.8) * 0.52

		var env := sin(minf(t * 7.0, 1.0) * PI * 0.5) * (0.45 + 0.55 * t) * (1.0 - maxf(0.0, t - 0.90) / 0.10)
		var val := clampf((siren + growl) * env * 0.92, -1.0, 1.0)
		var s := int(round(val * 32767.0))
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _make_wav(data)

static func _synth_boss_enrage_burst(duration: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	var sub_phase := 0.0
	var roar_phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 4299
	var lp := 0.0
	for i in n:
		var sec := float(i) / float(SAMPLE_RATE)
		var t := float(i) / float(n)
		var sub_hz := lerpf(150.0, 28.0, pow(t, 0.36))
		sub_phase += TAU * sub_hz / float(SAMPLE_RATE)
		var sub := sin(sub_phase) * pow(1.0 - t, 1.45) * 0.95

		var r_hz := lerpf(240.0, 110.0, t)
		roar_phase += TAU * r_hz / float(SAMPLE_RATE)
		var roar := (sin(roar_phase) * 0.55 + sin(roar_phase * 1.5) * 0.45) * pow(1.0 - t, 1.3) * 0.65

		var raw := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw, 0.58 if sec < 0.06 else 0.16)
		var shock := lp * (exp(-sec / 0.035) * 0.85 + pow(1.0 - t, 2.0) * 0.35)

		var val := clampf(tanh((sub + roar + shock) * 2.15) * 0.97, -1.0, 1.0)
		var s := int(round(val * 32767.0))
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _make_wav(data)

static func _synth_counter_break(duration: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	var sub_phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 9876
	for i in n:
		var sec := float(i) / float(SAMPLE_RATE)
		var t := float(i) / float(n)
		var sub_hz := lerpf(185.0, 38.0, pow(t, 0.42))
		sub_phase += TAU * sub_hz / float(SAMPLE_RATE)
		var sub := sin(sub_phase) * pow(1.0 - t, 1.65) * 0.80

		# Bright golden counter chime + crisp shatter transient
		var chime_env := exp(-sec / 0.095) * (1.0 - t * 0.4)
		var chime := (
			sin(TAU * 987.77 * sec) * 0.40
			+ sin(TAU * 1480.0 * sec) * 0.35
			+ sin(TAU * 1975.5 * sec) * 0.25
		) * chime_env * 0.85
		var snap := rng.randf_range(-1.0, 1.0) * exp(-sec / 0.012) * 0.55

		var val := clampf(tanh((sub + chime + snap) * 1.95) * 0.96, -1.0, 1.0)
		var s := int(round(val * 32767.0))
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _make_wav(data)

static func _synth_pve_victory(duration: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	var notes: Array[float] = [523.25, 659.25, 783.99, 1046.50] # C5 - E5 - G5 - C6 heroic fanfare
	for i in n:
		var sec := float(i) / float(SAMPLE_RATE)
		var t := float(i) / float(n)
		var idx := clampi(int(t * 4.0), 0, 3)
		var note_t := fmod(t * 4.0, 1.0)
		var hz: float = notes[idx]
		var env := sin(minf(note_t * 6.0, 1.0) * PI * 0.5) * pow(1.0 - t * 0.65, 1.2)
		var chord := sin(TAU * hz * sec) * 0.62 + sin(TAU * hz * 2.0 * sec) * 0.24 + sin(TAU * hz * 0.5 * sec) * 0.22
		var val := clampf(chord * env * 0.85, -1.0, 1.0)
		var s := int(round(val * 32767.0))
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _make_wav(data)

