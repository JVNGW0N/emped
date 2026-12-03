extends SceneTree

# End-to-end headless verification of EMPED Multiplayer Relay, NetManager & RemotePlayerFighter.
# Expects relay_server/server.mjs running on ws://127.0.0.1:8765 (or EMPED_TEST_PORT env).

var _passed := 0
var _failed := 0

func _initialize() -> void:
	call_deferred("_run")

func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s%s" % [label, (": " + detail) if detail != "" else ""])

func _wait_until(cond_fn: Callable, timeout_ms: int = 3000) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < timeout_ms:
		if cond_fn.call():
			return true
		OS.delay_msec(10)
		await process_frame
	return cond_fn.call()

func _find_peer(peers: Array, pid: int) -> Dictionary:
	for entry in peers:
		if entry is Dictionary and int(entry.get("peer_id", 0)) == pid:
			return entry
	return {}

func _run() -> void:
	var port := OS.get_environment("EMPED_TEST_PORT")
	if port == "":
		port = "8765"
	var ws_url := "ws://127.0.0.1:%s" % port
	var http_rooms_url := "http://127.0.0.1:%s/rooms" % port

	# 0) Official URL check
	_assert(
		NetManager.WEB_GAME_URL == "https://emped-team.github.io/emped/",
		"web_game_url_official",
		"got=%s" % NetManager.WEB_GAME_URL
	)
	var share := NetManager.build_share_url("abcd", NetManager.PUBLIC_RELAY_URL)
	_assert(
		share == "https://emped-team.github.io/emped/?room=ABCD",
		"share_url_format",
		"got=%s" % share
	)

	var p1 := NetManager.new()
	var p2 := NetManager.new()
	var p3 := NetManager.new()
	var p4 := NetManager.new()
	var browser := NetManager.new()
	var extra := NetManager.new()
	for n in [p1, p2, p3, p4, browser, extra]:
		root.add_child(n)

	var st := {
		"code": "",
		"ws_rooms": [],
		"http_rooms_ok": false,
		"http_rooms": [],
		"joined_ids": {},
		"extra_err": "",
		"chats_seen": 0,
		"p2_ready_seen": false,
		"p2_team_seen": false,
		"p2_loadout_seen": false,
		"p1_ping": -1,
		"p2_ping": -1,
		"host_got_in": false,
		"snaps_seen": 0,
		"p2_migrated_host": false,
		"p3_saw_migration": false,
		"closed_on_migration": false,
		"new_host_got_in": false,
		"ws_rooms_after_mig": [],
	}

	p1.room_created.connect(func(code: String, _peers: Array) -> void:
		st["code"] = code
	)
	browser.room_list_updated.connect(func(rooms: Array) -> void:
		if st["ws_rooms"].is_empty():
			st["ws_rooms"] = rooms.duplicate(true)
		else:
			st["ws_rooms_after_mig"] = rooms.duplicate(true)
	)
	for pair in [[p2, "p2"], [p3, "p3"], [p4, "p4"]]:
		var nm: NetManager = pair[0]
		var tag: String = pair[1]
		nm.room_joined.connect(func(code: String, pid: int, _peers: Array) -> void:
			if code == st["code"]:
				st["joined_ids"][tag] = pid
		)
	extra.status_changed.connect(func(msg: String) -> void:
		if msg.begins_with("오류:"):
			st["extra_err"] = msg
	)

	for nm in [p1, p2, p3, p4]:
		nm.chat_received.connect(func(pid: int, _sender: String, txt: String, _ts: int) -> void:
			if pid == 2 and txt == "안녕하세요 EMPED!":
				st["chats_seen"] = int(st["chats_seen"]) + 1
		)
	p1.peer_state_updated.connect(func(pid: int, change: String, peers: Array) -> void:
		var info := _find_peer(peers, pid)
		if pid == 2 and change == "ready" and bool(info.get("ready", false)):
			st["p2_ready_seen"] = true
		elif pid == 2 and change == "team" and str(info.get("team", "")) == "RED" and int(info.get("team_id", -1)) == 1:
			st["p2_team_seen"] = true
		elif pid == 2 and change == "loadout" and int(info.get("style", -1)) == 4 and int(info.get("acc", -1)) == 18:
			st["p2_loadout_seen"] = true
	)
	p1.ping_updated.connect(func(ms: int) -> void: st["p1_ping"] = ms)
	p2.ping_updated.connect(func(ms: int) -> void: st["p2_ping"] = ms)

	p1.game_packet.connect(func(from_peer: int, data: Dictionary) -> void:
		if from_peer == 2 and data.get("k", "") == "in":
			st["host_got_in"] = true
	)
	for nm in [p2, p3, p4]:
		nm.game_packet.connect(func(from_peer: int, data: Dictionary) -> void:
			if from_peer == 1 and data.get("k", "") == "snap":
				st["snaps_seen"] = int(st["snaps_seen"]) + 1
		)
	p2.game_packet.connect(func(from_peer: int, data: Dictionary) -> void:
		if from_peer == 3 and data.get("k", "") == "in_after_mig":
			st["new_host_got_in"] = true
	)

	p2.host_migrated.connect(func(new_id: int, _name: String, am_i_host: bool) -> void:
		if new_id == 2 and am_i_host:
			st["p2_migrated_host"] = true
	)
	p3.host_migrated.connect(func(new_id: int, _name: String, am_i_host: bool) -> void:
		if new_id == 2 and not am_i_host:
			st["p3_saw_migration"] = true
	)
	for nm in [p2, p3, p4]:
		nm.room_closed.connect(func(_r: String) -> void:
			st["closed_on_migration"] = true
		)

	# 1) Create room with metadata
	p1.create_room(ws_url, "임정혁", "천공 콜로세움 2:2", "2v2", 4, true)
	await _wait_until(func() -> bool: return st["code"] != "", 3000)
	_assert(
		String(st["code"]).length() == 4 and p1.is_host() and str(p1.current_room_info.get("mode", "")) == "2v2",
		"host_created_public_room",
		"code=%s info=%s" % [st["code"], str(p1.current_room_info)]
	)

	# 2) Public room list via WS list_rooms AND HTTP GET /rooms
	browser.request_room_list(ws_url)
	var http := HTTPRequest.new()
	root.add_child(http)
	http.request_completed.connect(func(res: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		if res == HTTPRequest.RESULT_SUCCESS and code == 200:
			var parsed = JSON.parse_string(body.get_string_from_utf8())
			if parsed is Dictionary and parsed.get("rooms", []) is Array:
				st["http_rooms"] = parsed["rooms"]
				st["http_rooms_ok"] = true
	)
	http.request(http_rooms_url)
	await _wait_until(func() -> bool: return not st["ws_rooms"].is_empty() and st["http_rooms_ok"], 3000)

	var ws_found := false
	for r in st["ws_rooms"]:
		if r is Dictionary and str(r.get("code", "")) == st["code"] and str(r.get("title", "")) == "천공 콜로세움 2:2" and str(r.get("count_text", "")) == "1/4" and str(r.get("host_name", "")) == "임정혁":
			ws_found = true
	_assert(ws_found, "ws_list_rooms_returns_metadata", "rooms=%s" % str(st["ws_rooms"]))

	var http_found := false
	for r in st["http_rooms"]:
		if r is Dictionary and str(r.get("code", "")) == st["code"] and str(r.get("mode", "")) == "2v2":
			http_found = true
	_assert(http_found, "http_get_rooms_returns_json", "rooms=%s" % str(st["http_rooms"]))

	# 3) Join up to 4 players (2~4인 입장) + verify 5th rejected cleanly
	p2.join_room(ws_url, st["code"], "정원")
	p3.join_room(ws_url, st["code"], "루피")
	p4.join_room(ws_url, st["code"], "야스오")
	await _wait_until(func() -> bool: return st["joined_ids"].size() == 3 and p1.peers.size() == 4, 3500)
	_assert(
		st["joined_ids"].size() == 3 and p1.peers.size() == 4 and p2.is_online() and p4.is_online(),
		"four_players_joined_room",
		"joined=%s host_peers=%d" % [str(st["joined_ids"]), p1.peers.size()]
	)

	extra.join_room(ws_url, st["code"], "관전자")
	await _wait_until(func() -> bool: return st["extra_err"] != "", 2500)
	_assert(st["extra_err"].contains("가득"), "full_room_rejects_5th_peer", "err=%s" % st["extra_err"])

	# 4) Waiting-room chat / READY / Team / Loadout broadcast
	p2.send_chat("안녕하세요 EMPED!")
	p2.toggle_ready()
	p2.set_team("RED")
	p2.set_loadout(4, 18)
	await _wait_until(func() -> bool:
		return int(st["chats_seen"]) >= 4 and st["p2_ready_seen"] and st["p2_team_seen"] and st["p2_loadout_seen"]
	, 3000)
	_assert(int(st["chats_seen"]) == 4, "lobby_chat_broadcast_to_all_4", "seen=%d" % int(st["chats_seen"]))
	_assert(st["p2_ready_seen"], "lobby_ready_toggle_broadcast")
	_assert(st["p2_team_seen"], "lobby_team_red_broadcast")
	_assert(st["p2_loadout_seen"], "lobby_loadout_style_acc_broadcast")

	# 5) Real-time RTT Ping / Pong
	p1.send_ping()
	p2.send_ping()
	await _wait_until(func() -> bool: return int(st["p1_ping"]) >= 0 and int(st["p2_ping"]) >= 0, 2500)
	_assert(
		int(st["p1_ping"]) >= 0 and int(st["p2_ping"]) >= 0 and p1.current_ping_ms >= 0,
		"realtime_rtt_ping_pong",
		"p1=%dms p2=%dms" % [p1.current_ping_ms, p2.current_ping_ms]
	)

	# 6) Game packet relay (Client -> Host input & Host -> All snapshot)
	p2.send_to_host({"k": "in", "mx": 1.0, "mz": 0.0, "acts": ["dash", "c", "awaken"]})
	p1.send_to_all({"k": "snap", "f": [{"p": [1.0, 0.0, 0.0], "hp": 100.0}]})
	await _wait_until(func() -> bool: return st["host_got_in"] and int(st["snaps_seen"]) >= 3, 2500)
	_assert(st["host_got_in"], "host_received_client_input_over_relay")
	_assert(int(st["snaps_seen"]) == 3, "all_3_clients_received_host_snapshot", "snaps=%d" % int(st["snaps_seen"]))

	# 7) Host Migration when p1 leaves
	p1.disconnect_room(false)
	await _wait_until(func() -> bool: return st["p2_migrated_host"] and st["p3_saw_migration"], 3000)
	_assert(
		st["p2_migrated_host"] and p2.is_host() and not p3.is_host() and not st["closed_on_migration"],
		"host_migration_promoted_p2_without_closing_room",
		"p2_host=%s p3_host=%s closed=%s" % [str(p2.is_host()), str(p3.is_host()), str(st["closed_on_migration"])]
	)

	# Post-migration relay to new host (p3 -> p2 via send_to_host)
	p3.send_to_host({"k": "in_after_mig", "acts": ["awaken_2"]})
	await _wait_until(func() -> bool: return st["new_host_got_in"], 2500)
	_assert(st["new_host_got_in"], "post_migration_send_to_host_reaches_new_host")

	# Verify public room list reflects new host name & 3/4 count
	browser.request_room_list(ws_url)
	await _wait_until(func() -> bool: return not st["ws_rooms_after_mig"].is_empty(), 2500)
	var mig_list_ok := false
	for r in st["ws_rooms_after_mig"]:
		if r is Dictionary and str(r.get("code", "")) == st["code"] and str(r.get("host_name", "")) == "정원" and str(r.get("count_text", "")) == "3/4":
			mig_list_ok = true
	_assert(mig_list_ok, "room_list_updated_after_host_migration", "rooms=%s" % str(st["ws_rooms_after_mig"]))

	# 8) RemotePlayerFighter input / Awakening Stage 1 & 2 / Puppet smoothing checks
	await _verify_remote_player_fighter()

	# 9) Render 65s cold-start wakeup budget & friendly share link UX checks
	_assert(
		NetManager.PUBLIC_COLD_START_BUDGET_SEC >= 65.0 and p1.get_cold_start_budget_sec() >= 65.0,
		"render_cold_start_budget_65s",
		"budget=%.1f retries=%d timeout=%.1f" % [NetManager.PUBLIC_COLD_START_BUDGET_SEC, NetManager.PUBLIC_MAX_RETRIES, NetManager.PUBLIC_CONNECT_TIMEOUT_SEC]
	)
	_assert(
		NetManager.can_retry_cold_start(30.0, 2) and not NetManager.can_retry_cold_start(70.0, 2),
		"cold_start_retry_window_respects_budget"
	)
	_assert(
		NetManager.build_share_url("W7UX", NetManager.DEFAULT_RELAY_URL).find("?room=W7UX") >= 0,
		"share_url_contains_room_query",
		"url=%s" % NetManager.build_share_url("W7UX", NetManager.DEFAULT_RELAY_URL)
	)
	_assert(_passed == 26, "all_26_multiplayer_gates_executed", "passed=%d" % _passed)

	for nm in [p1, p2, p3, p4, browser, extra]:
		nm.disconnect_room(false)
	print("=== MULTIPLAYER VERIFY: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

func _verify_remote_player_fighter() -> void:
	var arena := Node3D.new()
	root.add_child(arena)
	var floor_body := StaticBody3D.new()
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(30.0, 1.0, 30.0)
	floor_col.shape = floor_box
	floor_body.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(floor_col)
	arena.add_child(floor_body)

	var vfx_node := Node3D.new()
	var proj_node := Node3D.new()
	arena.add_child(vfx_node)
	arena.add_child(proj_node)

	# Host-side authoritative RemotePlayerFighter
	var rf := RemotePlayerFighter.new()
	rf.style_id = CharacterStyleData.StyleId.BRAWLER
	rf.accessory_id = CharacterStyleData.AccessoryId.OP_KAIDO
	rf.vfx_parent = vfx_node
	rf.projectiles_parent = proj_node
	arena.add_child(rf)
	rf.global_position = Vector3(0.0, 0.25, 0.0)

	# Let gravity seat fighter on floor
	for _i in 12:
		await physics_frame

	# Dash + Guard + Combo inputs
	rf.apply_remote_input({"seq": 1, "mx": 1.0, "mz": 0.0, "dash": true, "guard": false, "aim": false, "acts": ["dash"]})
	_assert(rf.state == FighterBase.State.DASH, "remote_dash_input_triggers_dash", "state=%d" % int(rf.state))

	rf.apply_remote_input({"seq": 2, "mx": 0.0, "mz": 0.0, "dash": false, "guard": true, "aim": false, "acts": ["guard_on"]})
	_assert(rf.state == FighterBase.State.GUARD, "remote_guard_on_triggers_guard", "state=%d" % int(rf.state))

	rf.apply_remote_input({"seq": 3, "mx": 0.0, "mz": 0.0, "dash": false, "guard": false, "aim": false, "acts": ["guard_off", "c"]})
	_assert(rf.state == FighterBase.State.ATTACK, "remote_combo_c_triggers_attack", "state=%d" % int(rf.state))

	# Awakening Stage 1 -> Stage 2 buffered across stage lock (Q 1·2단계)
	rf.awakening_gauge = 100.0
	rf.apply_remote_input({"seq": 4, "mx": 0.0, "mz": 0.0, "dash": false, "guard": false, "aim": false, "acts": ["awaken"]})
	# Wait for attack recovery so buffered Stage 1 triggers automatically
	for _i in 65:
		await physics_frame
		if rf.is_awakened and rf.awakening_stage == 1:
			break
	_assert(
		rf.is_awakened and rf.awakening_stage == 1,
		"remote_awaken_stage1_buffered_through_attack",
		"awakened=%s stage=%d" % [str(rf.is_awakened), rf.awakening_stage]
	)

	# Immediately press Q Stage 2 while _awakening_stage_lock is still active -> should buffer and fire!
	rf.apply_remote_input({"seq": 5, "mx": 0.0, "mz": 0.0, "dash": false, "guard": false, "aim": false, "acts": ["awaken_2"]})
	for _i in 40:
		await physics_frame
		if rf.awakening_stage == 2:
			break
	_assert(
		rf.is_awakened and rf.awakening_stage == 2,
		"remote_awaken_stage2_buffered_across_lock",
		"awakened=%s stage=%d" % [str(rf.is_awakened), rf.awakening_stage]
	)

	# Client-side puppet smoothing test
	var puppet := RemotePlayerFighter.new()
	puppet.net_client_puppet = true
	puppet.vfx_parent = vfx_node
	puppet.projectiles_parent = proj_node
	arena.add_child(puppet)
	puppet.apply_net_snapshot({"p": [0.0, 0.25, 0.0], "f": [1.0, 0.0], "st": int(FighterBase.State.MOVE), "hp": 100.0, "mhp": 100.0, "mp": 50.0, "mmp": 100.0, "gd": 100.0, "sk": 3, "sy": 0, "ac": 0, "aw": 0, "ag": 0})
	OS.delay_msec(35)
	puppet.apply_net_snapshot({"p": [0.5, 0.25, 0.0], "f": [1.0, 0.0], "st": int(FighterBase.State.MOVE), "hp": 100.0, "mhp": 100.0, "mp": 50.0, "mmp": 100.0, "gd": 100.0, "sk": 3, "sy": 0, "ac": 0, "aw": 0, "ag": 0})
	for _i in 6:
		await physics_frame
	_assert(
		puppet.global_position.x > 0.25 and puppet.global_position.x < 1.5 and not is_nan(puppet.global_position.x),
		"client_puppet_smooth_interpolation",
		"pos=%s" % str(puppet.global_position)
	)

	arena.queue_free()
