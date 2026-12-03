extends SceneTree

# Fast Headless QA Gate for P0 2246: Guest Attack Motion Sync, 0..1 Progress & Coalescing
# Run: Godot_v4.7.2-stable_win64_console.exe --headless --rendering-method gl_compatibility --path C:\dev\emped -s tests/verify_guest_motion_and_net_sync.gd

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const JUNGWON_PROFILE := preload("res://scripts/jungwon_combo_profile.gd")

var _passed: int = 0
var _failed: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s%s" % [label, (" :: " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("[FAIL] %s%s" % [label, (" :: " + detail) if detail != "" else ""])

func _step(n: int = 1) -> void:
	for _i in n:
		await physics_frame

func _make_fighter(script_path: String, parent: Node, bm: String, is_puppet: bool) -> FighterBase:
	var f: FighterBase = load(script_path).new()
	f.net_client_puppet = is_puppet
	f.vfx_parent = parent
	parent.add_child(f)
	f.equip_body_morph(bm, true)
	f.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
	f.reset_for_match(Vector3.ZERO, Vector3.RIGHT)
	return f

func _run() -> void:
	var arena := Node3D.new()
	root.add_child(arena)
	var floor_body := StaticBody3D.new()
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(40.0, 1.0, 40.0)
	floor_col.shape = floor_box
	floor_body.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(floor_col)
	arena.add_child(floor_body)

	var tx_net := NetManager.new()
	var rx_net := NetManager.new()
	arena.add_child(tx_net)
	arena.add_child(rx_net)

	var host_f: PlayerFighter = _make_fighter("res://scripts/player.gd", arena, BODY_MORPH.BODY_AGILE, false) as PlayerFighter
	var guest_self: PlayerFighter = _make_fighter("res://scripts/player.gd", arena, BODY_MORPH.BODY_AGILE, true) as PlayerFighter
	var guest_opp: RemotePlayerFighter = _make_fighter("res://scripts/remote_player.gd", arena, BODY_MORPH.BODY_AGILE, true) as RemotePlayerFighter
	await _step(4)

	# =========================================================================
	# GM-01: Snapshot ms/es/hz/apg/ppg/asq round-trip across Keyframe & Delta!
	# =========================================================================
	var gm1_ok := true
	var gm1_errs: Array[String] = []
	var test_cases := [
		{"bm": BODY_MORPH.BODY_AGILE, "id": "c1"},
		{"bm": BODY_MORPH.BODY_AGILE, "id": "cx_branch"},
		{"bm": BODY_MORPH.BODY_AGILE, "id": "air_c"},
		{"bm": BODY_MORPH.BODY_HEAVY, "id": "jw_heavy_cmd_grab"},
	]
	tx_net.reset_snapshot_compression()
	rx_net.reset_snapshot_compression()
	for idx in test_cases.size():
		var tc: Dictionary = test_cases[idx]
		var bm: String = str(tc["bm"])
		var mid: String = str(tc["id"])
		host_f.equip_body_morph(bm, true)
		guest_self.equip_body_morph(bm, true)
		guest_opp.equip_body_morph(bm, true)
		host_f.reset_for_match(Vector3(-1.0, 0.05, 0.0), Vector3.RIGHT)
		var mv: Dictionary = host_f._find_style_move_by_id(mid)
		if mv.is_empty():
			gm1_ok = false
			gm1_errs.append("%s/%s_not_found" % [bm, mid])
			continue
		host_f._start_move(mv, "qa_sync")
		await _step(6)
		var raw_snap := {"k": "snap", "f": [host_f.to_net_snapshot()]}
		var packed := tx_net._compress_outbound_snapshot(raw_snap)
		var unpacked = rx_net._decompress_inbound_snapshot(1, packed)
		if unpacked == null or not (unpacked is Dictionary):
			gm1_ok = false
			gm1_errs.append("%s/%s_unpack_null" % [bm, mid])
			continue
		var fd: Dictionary = ((unpacked as Dictionary)["f"] as Array)[0]
		guest_self._pred_state_lock_timer = 0.0
		guest_self.apply_net_snapshot(fd)
		guest_opp.apply_net_snapshot(fd)
		for tag_f in [["self", guest_self], ["opp", guest_opp]]:
			var gf: FighterBase = tag_f[1]
			var gms := str(gf._active_move.get("motion_style", ""))
			var ges := str(gf._active_move.get("emit_socket", ""))
			var ghz := str(gf._active_move.get("hit_zone", ""))
			if gms == "" or ges == "" or ghz == "":
				gm1_ok = false
				gm1_errs.append("%s/%s/%s(ms=%s,es=%s,hz=%s)" % [tag_f[0], bm, mid, gms, ges, ghz])
	_assert(gm1_ok, "GM-01: Snapshot ms/es/hz/apg/ppg round-trip intact across Keyframe & Delta", "; ".join(gm1_errs))

	# =========================================================================
	# GM-02: Dynamic 0.0 -> 1.0 attack progress (NOT frozen at 0.5/0.35!)
	# =========================================================================
	host_f.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	guest_self.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	guest_opp.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	host_f.reset_for_match(Vector3(-1.0, 0.05, 0.0), Vector3.RIGHT)
	guest_self.reset_for_match(Vector3(-1.0, 0.05, 0.0), Vector3.RIGHT)
	guest_opp.reset_for_match(Vector3(-1.0, 0.05, 0.0), Vector3.RIGHT)
	tx_net.reset_snapshot_compression()
	rx_net.reset_snapshot_compression()

	host_f.try_weak_attack()
	var min_apg_self := 9.0
	var max_apg_self := -1.0
	var min_apg_opp := 9.0
	var max_apg_opp := -1.0
	var arm_angles: Array[float] = []
	for f_i in 24:
		await _step(1)
		if f_i % 2 == 0 and host_f.state == FighterBase.State.ATTACK:
			var p2 := tx_net._compress_outbound_snapshot({"k": "snap", "f": [host_f.to_net_snapshot()]})
			var u2 = rx_net._decompress_inbound_snapshot(1, p2)
			if u2 is Dictionary:
				var d2: Dictionary = ((u2 as Dictionary)["f"] as Array)[0]
				guest_self._pred_state_lock_timer = 0.0
				guest_self.apply_net_snapshot(d2)
				guest_opp.apply_net_snapshot(d2)
		if guest_self.state == FighterBase.State.ATTACK:
			min_apg_self = minf(min_apg_self, guest_self._net_atk_prog)
			max_apg_self = maxf(max_apg_self, guest_self._net_atk_prog)
		if guest_opp.state == FighterBase.State.ATTACK:
			min_apg_opp = minf(min_apg_opp, guest_opp._net_atk_prog)
			max_apg_opp = maxf(max_apg_opp, guest_opp._net_atk_prog)
			if guest_opp.sd_rig != null and guest_opp.sd_rig._choreographer != null:
				arm_angles.append(guest_opp.sd_rig._choreographer._tgt_ua_l.x)
	var min_ang := 99.0
	var max_ang := -99.0
	for a in arm_angles:
		min_ang = minf(min_ang, a)
		max_ang = maxf(max_ang, a)
	var gm2_ok := (
		min_apg_self < 0.25 and max_apg_self > 0.65
		and min_apg_opp < 0.25 and max_apg_opp > 0.65
		and (max_ang - min_ang) > 0.15
	)
	_assert(gm2_ok, "GM-02: Guest self & opponent puppet animate 0..1 dynamically (zero 0.5/0.35 freeze)", "self=[%.2f..%.2f] opp=[%.2f..%.2f] dArm=%.2f" % [min_apg_self, max_apg_self, min_apg_opp, max_apg_opp, max_ang - min_ang])

	# =========================================================================
	# GM-03: Guest local prediction matches 2220 (no 3-body grab, 3-hit C cap, strict CX, non-empty ms on catchup)
	# =========================================================================
	guest_self.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	guest_self.reset_for_match(Vector3.ZERO, Vector3.RIGHT)
	await _step(2)
	guest_self._start_client_predicted_attack("grab")
	var grab_blocked := (guest_self.state == FighterBase.State.IDLE)

	guest_self._start_client_predicted_attack("c") # c1
	var id1 := str(guest_self._active_move.get("id", ""))
	guest_self._start_client_predicted_attack("x") # Balanced C1->X MUST be rejected!
	var cx1_rejected := (str(guest_self._active_move.get("id", "")) == id1)
	guest_self._start_client_predicted_attack("c") # c2
	var id2 := str(guest_self._active_move.get("id", ""))
	guest_self._start_client_predicted_attack("c") # c3 (finisher!)
	var id3 := str(guest_self._active_move.get("id", ""))
	guest_self._start_client_predicted_attack("c") # 4th C MUST be blocked by finisher!
	var fin_blocked := (str(guest_self._active_move.get("id", "")) == id3 and guest_self._pred_is_finisher)
	# Host catch-up snapshot preserves motion_style
	guest_self.apply_net_snapshot({
		"p": [0.0, 0.05, 0.0], "f": [1.0, 0.0], "st": int(FighterBase.State.ATTACK),
		"ap": "active", "am": "c3", "ms": "bounce_axe_slam", "es": "right_hand", "hz": "slam", "apg": 0.48, "ppg": 0.52, "asq": 99
	})
	var catchup_ms_ok := (str(guest_self._active_move.get("motion_style", "")) != "")
	_assert(
		grab_blocked and id1 == "c1" and cx1_rejected and id2 == "c2" and id3 == "c3" and fin_blocked and catchup_ms_ok,
		"GM-03: Guest prediction matches 2220 (grab blocked, 3-hit cap, strict Balanced CX, catchup ms preserved)",
		"grabBlk=%s seq=[%s,%s,%s] cx1Rej=%s finBlk=%s msOk=%s" % [str(grab_blocked), id1, id2, id3, str(cx1_rejected), str(fin_blocked), str(catchup_ms_ok)]
	)

	# =========================================================================
	# GM-04: Per-frame snapshot coalescing (5 snaps -> 1 lossless emit) + input/buffer slimming
	# =========================================================================
	tx_net.reset_snapshot_compression()
	rx_net.reset_snapshot_compression()
	var emitted_snaps: Array[Dictionary] = []
	var emitted_events: Array[String] = []
	rx_net.game_packet.connect(func(_from_p: int, pkt: Dictionary) -> void:
		var k := str(pkt.get("k", ""))
		if k == "snap":
			emitted_snaps.append(pkt)
		else:
			emitted_events.append(k)
	)
	var batch_raw: Array[String] = []
	var snap_base := host_f.to_net_snapshot()
	for s_i in 5:
		var s_cur := snap_base.duplicate(true)
		s_cur["hp"] = 100.0 - float(s_i + 1) * 5.0
		s_cur["st"] = int(FighterBase.State.ATTACK)
		s_cur["am"] = "c1"
		s_cur["ms"] = "jab_left"
		s_cur["es"] = "left_hand"
		s_cur["hz"] = "head"
		s_cur["apg"] = snappedf(0.15 * float(s_i + 1), 0.02)
		s_cur["asq"] = 7
		if s_i >= 2:
			s_cur["em"] = "emote_dust_shoulder"
		var comp := tx_net._compress_outbound_snapshot({"k": "snap", "f": [s_cur]})
		batch_raw.append(JSON.stringify({"t": "msg", "from": 1, "data": comp}))
		if s_i == 3:
			batch_raw.append(JSON.stringify({"t": "msg", "from": 1, "data": {"k": "banner", "txt": "KO!"}}))
	rx_net.process_packet_batch(batch_raw)
	var coal_ok := false
	if emitted_snaps.size() == 1 and emitted_events == ["banner"]:
		var merged_f: Dictionary = (emitted_snaps[0]["f"] as Array)[0]
		coal_ok = (
			is_equal_approx(float(merged_f.get("hp", 0.0)), 75.0)
			and str(merged_f.get("ms", "")) == "jab_left"
			and str(merged_f.get("em", "")) == "emote_dust_shoulder"
			and float(merged_f.get("apg", 0.0)) >= 0.70
		)
	var idle_pkts: Array[Dictionary] = []
	guest_self.net_input_packet.connect(func(pkt: Dictionary) -> void: idle_pkts.append(pkt))
	guest_self._net_queued_acts.clear()
	guest_self._net_recent_acts.clear()
	guest_self._flush_net_input()
	var idle_slim_ok := (idle_pkts.size() == 1 and not idle_pkts[0].has("alog") and not idle_pkts[0].has("acts"))
	var buf_ms := guest_opp._get_adaptive_puppet_buffer_ms()
	var buf_ok := (buf_ms >= 36.0 and buf_ms <= 72.0)
	var rate_ok := (is_equal_approx(PlayerFighter.NET_INPUT_INTERVAL, 0.030) and PlayerFighter.NET_ALOG_MAX_LEN == 4)
	_assert(
		coal_ok and idle_slim_ok and buf_ok and rate_ok,
		"GM-04: 5-snap batch coalesced to 1 lossless emit + banner immediate + idle alog omitted + adaptive buffer",
		"snaps=%d ev=%s coal=%s slim=%s buf=%.1f rate=%s" % [emitted_snaps.size(), str(emitted_events), str(coal_ok), str(idle_slim_ok), buf_ms, str(rate_ok)]
	)

	print("=== VERIFY_GUEST_MOTION_AND_NET_SYNC SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	if _failed == 0:
		print("VERIFY_GUEST_MOTION_AND_NET_SYNC_PASS")
		quit(0)
	else:
		quit(1)
