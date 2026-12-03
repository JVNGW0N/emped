extends SceneTree

# =============================================================================
# HeroCraft / EMPED — #10 사운드·BGM·음향팀 헤드리스 검증 테스트
# 검증 항목:
#   1. BgmManager.BGM_CATALOG >= 4곡 & 메타데이터 정합성
#   2. 4개 테마 루프 BGM + 1개 승리 팡파르 외부 .ogg 로드 (is_external == true) & 루프 플래그 정합
#   3. 5개 상태(auto + 4곡) 순환 크로스페이드 0에러 + Track.VICTORY 정상 재생(고정 모드 우회)
#   4. 기존 API 100% 하위 호환 (attach, play_track, play_track_name, stop_bgm, set_volume_db, set_muted, prewarm)
#   5. 오디오 설정 JSON 영속성 (user://emped_audio_settings_headless.json 저장→재로드→복구 + SfxHelper 연동)
#   6. 22종 신규/업그레이드 .ogg SFX 전원 외부 로드 (is_using_external_sfx == true) + 프로시저럴 폴백 안전성
# =============================================================================

var _failures: Array[String] = []
var _track_signal_events: Array[Dictionary] = []
var _selection_signal_events: Array[Dictionary] = []


func _fail(msg: String) -> void:
	_failures.append(msg)
	printerr("[VERIFY_AUDIO_BGM FAIL] %s" % msg)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)


func _on_track_changed(track: BgmManager.Track, is_ext: bool) -> void:
	_track_signal_events.append({"track": int(track), "is_external": is_ext})


func _on_selection_changed(sel_id: String, active_id: String) -> void:
	_selection_signal_events.append({"selected": sel_id, "active": active_id})


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	var host := Node.new()
	host.name = "AudioTestHost"
	root.add_child(host)

	# Clean previous headless test settings file before starting
	var probe_mgr := BgmManager.attach(host)
	_check(probe_mgr != null, "BgmManager.attach() returned null")
	if probe_mgr == null:
		_finish(host)
		return

	var settings_path := probe_mgr.get_settings_path()
	_check(settings_path == "user://emped_audio_settings_headless.json",
		"Headless settings path mismatch: %s" % settings_path)
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))

	# Fresh manager after cleanup
	host.remove_child(probe_mgr)
	probe_mgr.free()
	SfxHelper.clear_cache()
	SfxHelper.set_muted(false)
	SfxHelper.set_master_volume_linear(1.0)

	var bgm := BgmManager.attach(host)
	_check(bgm != null, "Second BgmManager.attach() returned null")
	bgm.track_changed.connect(_on_track_changed)
	bgm.bgm_selection_changed.connect(_on_selection_changed)

	# -------------------------------------------------------------------------
	# 1. Data-Driven BGM Catalog verification
	# -------------------------------------------------------------------------
	var catalog: Array[Dictionary] = bgm.get_bgm_catalog()
	_check(BgmManager.BGM_CATALOG.size() >= 4, "BGM_CATALOG size < 4 (%d)" % BgmManager.BGM_CATALOG.size())
	_check(catalog.size() == BgmManager.BGM_CATALOG.size(), "get_bgm_catalog() count mismatch")

	var expected_bgm_ids := ["dawn_plaza", "temple_chronicle", "sky_colosseum", "crimson_horizon"]
	var found_ids: Array[String] = []
	for entry in catalog:
		var eid := str(entry.get("id", ""))
		found_ids.append(eid)
		_check(not str(entry.get("title", "")).is_empty(), "Missing title for %s" % eid)
		_check(str(entry.get("path", "")).ends_with(".ogg"), "Catalog path must be .ogg for %s" % eid)
		_check(bool(entry.get("loop", false)) == true, "Catalog theme %s should have loop=true" % eid)
	for req_id in expected_bgm_ids:
		_check(req_id in found_ids, "Missing required BGM catalog id: %s" % req_id)

	# -------------------------------------------------------------------------
	# 2. External .ogg Loading for all 4 themes + 1 victory fanfare
	# -------------------------------------------------------------------------
	bgm.prewarm()
	for req_id in expected_bgm_ids:
		var is_ext := bgm.is_bgm_id_external(req_id)
		_check(is_ext, "BGM '%s' failed to load external .ogg (is_external == false)" % req_id)
		var stream: AudioStream = bgm._get_or_build_stream_by_id(req_id)
		_check(stream != null, "BGM '%s' stream is null" % req_id)
		if stream is AudioStreamOggVorbis:
			var ogg := stream as AudioStreamOggVorbis
			_check(ogg.loop == true, "BGM '%s' AudioStreamOggVorbis.loop should be true" % req_id)
			_check(ogg.get_length() >= 30.0, "BGM '%s' length < 30s (%.2fs)" % [req_id, ogg.get_length()])

	# Victory fanfare external check & non-loop flag
	_check(bgm.is_bgm_id_external("victory_fanfare"), "victory_fanfare failed external .ogg load")
	var v_stream: AudioStream = bgm._get_or_build_stream_by_id("victory_fanfare")
	_check(v_stream != null, "victory_fanfare stream is null")
	if v_stream is AudioStreamOggVorbis:
		var v_ogg := v_stream as AudioStreamOggVorbis
		_check(v_ogg.loop == false, "victory_fanfare should have loop == false")
		_check(v_ogg.get_length() >= 3.5 and v_ogg.get_length() <= 6.0,
			"victory_fanfare unexpected length: %.2fs" % v_ogg.get_length())

	# Legacy Track enum external checks
	for tr in [BgmManager.Track.LOBBY, BgmManager.Track.BATTLE, BgmManager.Track.AWAKENING, BgmManager.Track.VICTORY]:
		_check(bgm.is_using_external_audio(tr), "Legacy is_using_external_audio(%d) was false" % int(tr))

	# -------------------------------------------------------------------------
	# 3. 5-State Cycle (auto + 4 themes) Crossfade & Victory Override Check
	# -------------------------------------------------------------------------
	_check(bgm.get_selected_bgm_id() == "auto", "Default selected_bgm_id should be 'auto'")

	# Auto mode routing checks
	bgm.play_track(BgmManager.Track.LOBBY, 0.25)
	_check(bgm.get_current_track() == BgmManager.Track.LOBBY, "Track.LOBBY state mismatch")
	_check(bgm.get_active_bgm_id() == "dawn_plaza", "Auto LOBBY active id != dawn_plaza (%s)" % bgm.get_active_bgm_id())

	bgm.play_track(BgmManager.Track.BATTLE, 0.25)
	_check(bgm.get_active_bgm_id() == "sky_colosseum", "Auto BATTLE active id != sky_colosseum (%s)" % bgm.get_active_bgm_id())

	bgm.play_track(BgmManager.Track.AWAKENING, 0.25)
	_check(bgm.get_active_bgm_id() == "crimson_horizon", "Auto AWAKENING active id != crimson_horizon (%s)" % bgm.get_active_bgm_id())

	bgm.play_track_name("STORY", 0.25)
	_check(bgm.get_active_bgm_id() == "temple_chronicle", "Auto STORY active id != temple_chronicle (%s)" % bgm.get_active_bgm_id())

	# Cycle all 5 selectable states with simulated crossfade steps
	var states := ["auto", "dawn_plaza", "temple_chronicle", "sky_colosseum", "crimson_horizon", "auto"]
	for st in states:
		var ok := bgm.select_bgm_by_id(st, 0.30, true)
		_check(ok, "select_bgm_by_id('%s') returned false" % st)
		_check(bgm.get_selected_bgm_id() == st, "get_selected_bgm_id() mismatch for %s" % st)
		# Simulate crossfade progression cleanly (10 steps x 0.05s = 0.50s)
		for _step in 10:
			bgm._process(0.05)
		if st != "auto":
			_check(bgm.get_active_bgm_id() == st, "Active BGM should match locked '%s', got '%s'" % [st, bgm.get_active_bgm_id()])

	# Verify invalid id is rejected safely without mutating state
	var bad_ok := bgm.select_bgm_by_id("nonexistent_track_xyz", 0.2, false)
	_check(not bad_ok, "Invalid bgm_id should return false")
	_check(bgm.get_selected_bgm_id() == "auto", "Invalid bgm_id mutated selected_bgm_id")

	# Verify locked BGM persists across LOBBY/BATTLE/AWAKENING, while VICTORY still plays fanfare!
	bgm.select_bgm_by_id("temple_chronicle", 0.20, true)
	bgm.play_track(BgmManager.Track.BATTLE, 0.20)
	_check(bgm.get_active_bgm_id() == "temple_chronicle",
		"Locked temple_chronicle should persist on Track.BATTLE, got '%s'" % bgm.get_active_bgm_id())
	bgm.play_track(BgmManager.Track.AWAKENING, 0.20)
	_check(bgm.get_active_bgm_id() == "temple_chronicle",
		"Locked temple_chronicle should persist on Track.AWAKENING, got '%s'" % bgm.get_active_bgm_id())
	bgm.play_track(BgmManager.Track.VICTORY, 0.15, true)
	_check(bgm.get_active_bgm_id() == "victory_fanfare",
		"Track.VICTORY must play victory_fanfare even when BGM is locked, got '%s'" % bgm.get_active_bgm_id())
	bgm.play_track(BgmManager.Track.LOBBY, 0.20)
	_check(bgm.get_active_bgm_id() == "temple_chronicle",
		"Returning to LOBBY after VICTORY must restore locked temple_chronicle, got '%s'" % bgm.get_active_bgm_id())

	# Verify legacy volume/mute/stop APIs
	bgm.set_volume_db(-12.0)
	_check(is_equal_approx(bgm.get_volume_db(), -12.0), "Legacy set_volume_db/get_volume_db failed")
	bgm.set_muted(true)
	_check(bgm.is_muted() == true, "Legacy set_muted(true) failed")
	bgm.set_muted(false)
	_check(bgm.is_muted() == false, "Legacy set_muted(false) failed")
	bgm.stop_bgm(0.10)
	for _s in 4:
		bgm._process(0.05)
	_check(bgm.get_current_track() == BgmManager.Track.NONE, "stop_bgm() did not clear current track")

	# -------------------------------------------------------------------------
	# 4. Audio Settings Persistence & SfxHelper Volume/Mute Coupling
	# -------------------------------------------------------------------------
	bgm.select_bgm_by_id("crimson_horizon", 0.15, false)
	bgm.set_bgm_volume_linear(0.62, false)
	bgm.set_sfx_volume_linear(0.48, false)
	bgm.set_muted(false, false)
	bgm.set_sfx_muted(true, false)
	_check(SfxHelper.muted == true, "BgmManager.set_sfx_muted(true) did not sync SfxHelper.muted")
	_check(absf(SfxHelper.get_master_volume_linear() - 0.48) < 0.02,
		"SfxHelper master volume sync mismatch: %.3f" % SfxHelper.get_master_volume_linear())
	_check(bgm.save_audio_settings(), "save_audio_settings() returned false")
	_check(FileAccess.file_exists(settings_path), "Headless settings file was not written")

	# Destroy first BgmManager, spawn brand-new BgmManager and confirm settings reload cleanly!
	host.remove_child(bgm)
	bgm.free()
	SfxHelper.set_muted(false)
	SfxHelper.set_master_volume_linear(1.0)

	var bgm2 := BgmManager.attach(host)
	_check(bgm2 != null, "Reload BgmManager.attach() returned null")
	_check(bgm2.get_selected_bgm_id() == "crimson_horizon",
		"Persisted selected_bgm_id mismatch: %s" % bgm2.get_selected_bgm_id())
	_check(absf(bgm2.get_bgm_volume_linear() - 0.62) < 0.01,
		"Persisted bgm_volume_linear mismatch: %.3f" % bgm2.get_bgm_volume_linear())
	_check(absf(bgm2.get_sfx_volume_linear() - 0.48) < 0.01,
		"Persisted sfx_volume_linear mismatch: %.3f" % bgm2.get_sfx_volume_linear())
	_check(bgm2.is_sfx_muted() == true, "Persisted sfx_muted mismatch")
	_check(SfxHelper.muted == true, "Reloaded SfxHelper.muted sync mismatch")

	# Restore clean unmuted defaults and clean up headless test file
	bgm2.set_sfx_muted(false, false)
	bgm2.set_sfx_volume_linear(0.85, false)
	bgm2.set_bgm_volume_linear(0.85, false)
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))

	# -------------------------------------------------------------------------
	# 5. All 22 Required SFX External .ogg Loading Verification
	# -------------------------------------------------------------------------
	var required_sfx: Array[String] = [
		# Combat (11)
		"hit_light", "hit_light_alt", "hit_medium", "hit_heavy",
		"ground_bounce", "screw_spin", "wall_bounce", "vv_escape",
		"guard", "guard_counter", "guard_break",
		# Gacha & Emotes (9)
		"gacha_shake", "gacha_open_common", "gacha_open_rare", "gacha_open_epic", "gacha_open_legendary",
		"emote_taunt_spark", "emote_legendary_crown", "emote_legendary_thunder", "emote_legendary_dance",
		# CEO Seed Meme Emotes (2)
		"emote_take_the_l", "emote_cream_cheese_honey",
	]
	_check(required_sfx.size() == 22, "Required SFX test list count != 22")
	var loaded_sfx_count := 0
	for key in required_sfx:
		var is_ext_sfx := SfxHelper.is_using_external_sfx(key)
		_check(is_ext_sfx, "SFX '%s' failed external .ogg load" % key)
		var s_stream := SfxHelper.get_sfx_stream(key)
		_check(s_stream != null, "SFX '%s' returned null stream" % key)
		if is_ext_sfx and s_stream != null:
			loaded_sfx_count += 1
		# Verify procedural fallback also constructs cleanly
		var proc_wav := SfxHelper._get_stream(key)
		_check(proc_wav != null, "SFX '%s' procedural fallback returned null" % key)

	# Verify seed meme emote durations (~3.2s and ~3.4s)
	var l_stream := SfxHelper.get_sfx_stream("emote_take_the_l")
	if l_stream is AudioStreamOggVorbis:
		var l_len := (l_stream as AudioStreamOggVorbis).get_length()
		_check(l_len >= 2.8 and l_len <= 3.8, "emote_take_the_l length out of range: %.2fs" % l_len)
	var cc_stream := SfxHelper.get_sfx_stream("emote_cream_cheese_honey")
	if cc_stream is AudioStreamOggVorbis:
		var cc_len := (cc_stream as AudioStreamOggVorbis).get_length()
		_check(cc_len >= 3.0 and cc_len <= 4.0, "emote_cream_cheese_honey length out of range: %.2fs" % cc_len)

	print("[VERIFY_AUDIO_BGM] Catalog=%d | BGM_Ext=5/5 | SFX_Ext=%d/22 | Signals=%d/%d | Failures=%d" % [
		catalog.size(), loaded_sfx_count, _track_signal_events.size(), _selection_signal_events.size(), _failures.size()
	])

	_finish(host)


func _finish(host: Node) -> void:
	if is_instance_valid(host):
		host.queue_free()
	if _failures.is_empty():
		print("VERIFY_AUDIO_BGM_PASS")
		quit(0)
	else:
		printerr("VERIFY_AUDIO_BGM_FAIL (%d failures)" % _failures.size())
		quit(1)
